//! Running the builds of `pkg` and `world` (SPEC.md 10): up to `parallel`
//! at once, each starting as soon as everything its build root needs is built.
//!
//! main.zig makes the list, in dependency order, and settles what it can
//! upfront: a package never built, built as another version, or edited
//! (`certain`). The rest are decided here, once everything their build root
//! needs is done: rebuilt only if the outputs of those packages differ from
//! what the package was last built with (inputs.buildRootHash; early cutoff).
//! A build only waits for builds earlier in the list, so it never waits in a
//! circle, and with `parallel` = 1 it runs exactly as the list says.
//!
//! - A build waits for the in-tree packages it unpacks from repo/
//!   (`tree.needs`). When one of them fails, it is skipped.
//! - A heavy build (`build.isHeavy`: a recipe with `jobs:N`, such as LLVM) runs
//!   alone: it waits until the others end, and nothing starts beside it.
//! - Every other build gets the full `-j`. Small builds spend much of their
//!   time in single-threaded configure scripts, so they share the machine well.
//! - With more than one build at a time, each build's console output is held
//!   and printed whole when it ends; with one, it streams as before.

const term = @import("term.zig");
const std = @import("std");
const recipe = @import("recipe.zig");
const tree = @import("tree.zig");
const build = @import("build.zig");
const inputs = @import("inputs.zig");
const queue = @import("queue.zig");
const status = @import("status.zig");
const Allocator = std.mem.Allocator;
const Io = std.Io;

pub const Job = struct {
    /// Index into the tree's recipes.
    idx: usize,
    /// `name-version-rN`.
    id: []const u8,
    /// Where the rebuild record goes once the build succeeds.
    rec_path: []const u8,
    /// `<version>-r<release>` and the recipe's own inputs, for that record.
    version: []const u8,
    own: inputs.Hex,
    /// Build it whatever its build root holds (new, new version, --force).
    certain: bool,
    /// The build-root hash it was last built with (from its record).
    old_root: ?inputs.Hex = null,
    /// Its build script now (build.scriptHash), and whether that differs from
    /// the record's: a changed macro rebuilds it like a changed build root.
    script: inputs.Hex,
    script_changed: bool = false,
};

pub const Result = struct {
    failed: []const []const u8,
    skipped: []const []const u8,
    /// Packages were queued (`dkbuild enqueue`): nothing new was started after that, the running builds ended, and
    /// the jobs not started are left for the plan main makes next.
    interrupted: bool = false,
};

const State = enum { pending, running, ok, failed, skipped };

const Shared = struct {
    mutex: Io.Mutex = .init,
    cond: Io.Condition = .init,
    /// Jobs whose thread has finished its build; capacity for every job.
    done: std.ArrayList(usize) = .empty,
    /// The queue watcher saw an entry.
    queue_seen: bool = false,
};

/// Put in `done` by the queue watcher to wake the scheduler; not a job.
const wake = std.math.maxInt(usize);

/// Looks in the queue directory every two seconds while builds run (a build can take hours), and wakes the scheduler when something is there.
const Watch = struct {
    shared: *Shared,
    io: Io,
    dir: []const u8,
    quit: std.atomic.Value(bool) = .init(false),
    thread: std.Thread = undefined,
};

fn watchMain(w: *Watch) void {
    while (!w.quit.load(.acquire)) {
        w.io.sleep(Io.Duration.fromSeconds(2), .awake) catch return;
        if (w.quit.load(.acquire)) return;
        if (queue.pending(w.io, w.dir)) {
            w.shared.mutex.lockUncancelable(w.io);
            defer w.shared.mutex.unlock(w.io);
            w.shared.queue_seen = true;
            if (w.shared.done.items.len < w.shared.done.capacity) w.shared.done.appendAssumeCapacity(wake);
            w.shared.cond.signal(w.io);
            return;
        }
    }
}

const Worker = struct {
    shared: *Shared,
    io: Io,
    job: usize,
    r: recipe.Recipe,
    opts: build.Options,
    buffered: bool,
    console: std.ArrayList(u8) = .empty,
    err: ?anyerror = null,
    result: build.Built = undefined,
    /// Set for a rebuild only because the build root changed.
    rebuild: ?build.Rebuild = null,
    bump: Bump = undefined,
    thread: std.Thread = undefined,
};

/// What `build.Rebuild.bump` needs: the recipe to bump, in the tree and on disk.
const Bump = struct {
    t: tree.Tree,
    idx: usize,
    root: []const u8,
    io: Io,
    arch: []const u8,
    own_before: inputs.Hex,
    own_after: inputs.Hex = undefined,

    fn call(ctx: *anyopaque) anyerror!u32 {
        const b: *Bump = @ptrCast(@alignCast(ctx));
        return bumpRelease(b.io, b.t, b.idx, b.root, b.arch, b.own_before, &b.own_after);
    }
};

fn workerMain(w: *Worker) void {
    var arena_state = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena_state.deinit();
    if (w.buffered) build.console = &w.console;
    defer build.console = null;
    if (build.buildOne(arena_state.allocator(), w.io, w.r, w.opts, w.rebuild)) |res| {
        w.result = res;
    } else |err| {
        w.err = err;
    }
    w.shared.mutex.lockUncancelable(w.io);
    defer w.shared.mutex.unlock(w.io);
    w.shared.done.appendAssumeCapacity(w.job);
    w.shared.cond.signal(w.io);
}

/// The jobs (by position in `jobs`) that job `j` waits for: the ones earlier
/// in the list whose packages its build root needs.
fn waitLists(arena: Allocator, t: tree.Tree, jobs: []const Job) Allocator.Error![]const []const usize {
    const job_of = try arena.alloc(?usize, t.recipes.len);
    @memset(job_of, null);
    for (jobs, 0..) |jb, j| job_of[jb.idx] = j;
    const lists = try arena.alloc(std.ArrayList(usize), jobs.len);
    const later = try arena.alloc(std.ArrayList(usize), jobs.len);
    for (lists, later) |*l, *x| {
        l.* = .empty;
        x.* = .empty;
    }
    for (jobs, 0..) |jb, j| {
        var needed: std.ArrayList(usize) = .empty;
        try needed.appendSlice(arena, try t.needs(arena, jb.idx));
        // a selfhost recipe with no earlier package is built with its stage0deps, and with an earlier one runs
        // with its own rundeps: both go into its root
        const own = t.recipes[jb.idx];
        if (own.stage0deps.len > 0) try needed.appendSlice(arena, try t.needsOf(arena, jb.idx, &.{ own.stage0deps, own.rundeps }));
        for (needed.items) |p| if (job_of[p]) |pj| {
            if (pj < j) try lists[j].append(arena, pj) else if (pj != j) try later[j].append(arena, pj);
        };
    }
    // A package's build root also gets what its dependencies need at run time
    // (python-meson-python's patchelf). The build order follows build
    // dependencies only, so such a package can come later; wait for it too,
    // unless it waits (through any chain) for this job: that would deadlock.
    const seen = try arena.alloc(bool, jobs.len);
    for (later, 0..) |l, j| for (l.items) |pj| {
        @memset(seen, false);
        if (!reaches(lists, pj, j, seen)) try lists[j].append(arena, pj);
    };
    const waits = try arena.alloc([]const usize, jobs.len);
    for (lists, waits) |l, *w| w.* = l.items;
    return waits;
}

/// Does job `from` wait, directly or through others, for job `to`?
fn reaches(lists: []const std.ArrayList(usize), from: usize, to: usize, seen: []bool) bool {
    if (from == to) return true;
    if (seen[from]) return false;
    seen[from] = true;
    for (lists[from].items) |n| if (reaches(lists, n, to, seen)) return true;
    return false;
}

/// `outputs` holds, per recipe, the hash of what it last produced (from the
/// records); builds that succeed here update it.
/// A package rebuilt because what it builds against changed is published as
/// the next release, written into its recipe, if it comes out different (apk
/// upgrades only when the version goes up); if it comes out identical, its
/// package stays as it is (SPEC.md 7.2). The tree's copy of the recipe is
/// updated with any bump, so what builds against it looks for the new files;
/// nothing that needs it is running yet (it waits for this build).
/// What the status file says of this run now (status.zig): its running, planned and queued builds, written whole.
fn writeStatus(io: Io, opts: build.Options, st: *status.Status, jobs: []const Job, state: []const State, since: []const i64, announced: []const bool, qdir: []const u8) void {
    var tmp = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer tmp.deinit();
    const a = tmp.allocator();
    var running: std.ArrayList(status.Running) = .empty;
    var planned: std.ArrayList([]const u8) = .empty;
    var total: usize = 0;
    var undecided: usize = 0;
    for (jobs, state, 0..) |j, s, i| switch (s) {
        .running => running.append(a, .{ .id = j.id, .since = since[i] }) catch {},
        .pending => if (j.certain or announced[i]) {
            total += 1;
            if (planned.items.len < status.planned_max) planned.append(a, j.id) catch {};
        } else {
            undecided += 1;
        },
        else => {},
    };
    st.updated = status.now(io);
    st.running = running.items;
    st.planned = planned.items;
    st.planned_total = total;
    st.undecided = undecided;
    st.queued = status.queued(a, io, qdir);
    status.write(io, opts.root, st.*);
    // the slices above die with `tmp`: the caller's copy must not keep them
    st.running = &.{};
    st.planned = &.{};
    st.queued = &.{};
}

/// A result for the status file; a failed build's log tail is read here.
fn recordResult(arena: Allocator, io: Io, opts: build.Options, st: *status.Status, id: []const u8, result: []const u8, reason: ?[]const u8) void {
    var r: status.Result = .{ .id = id, .result = result, .time = status.now(io), .reason = reason };
    if (std.mem.eql(u8, result, "failed")) {
        if (std.fmt.allocPrint(arena, "{s}/logs/{s}/{s}.log", .{ opts.root, opts.arch, id })) |log| {
            r.log_tail = status.tail(arena, io, log, status.tail_lines);
        } else |_| {}
    }
    st.recent = status.prepend(arena, st.recent, r);
}

/// `world`: a world run that ends sets the status file's baseline of missing dependencies (a `pkg` builds only part of the tree).
pub fn run(arena: Allocator, io: Io, t: tree.Tree, jobs: []Job, outputs: []?inputs.Produced, opts: build.Options, parallel: usize, keep_going: bool, world: bool) !Result {
    const n = jobs.len;
    const waits = try waitLists(arena, t, jobs);
    const state = try arena.alloc(State, n);
    @memset(state, .pending);
    const workers = try arena.alloc(Worker, n);
    // The build-root hash each job starts with, for its record.
    const roots = try arena.alloc(inputs.Hex, n);
    const announced = try arena.alloc(bool, n);
    @memset(announced, false);
    var shared: Shared = .{};
    try shared.done.ensureTotalCapacity(arena, n + 1);
    const qdir = try queue.dirPath(arena, opts.root);
    var watch: Watch = .{ .shared = &shared, .io = io, .dir = qdir };
    const watching = if (std.Thread.spawn(.{}, watchMain, .{&watch})) |th| blk: {
        watch.thread = th;
        break :blk true;
    } else |_| false;
    defer if (watching) {
        watch.quit.store(true, .release);
        watch.thread.join();
    };
    var interrupted = false;
    const buffered = parallel > 1;
    // the status file for the website (status.zig): results carry over from earlier runs
    var st = status.load(arena, io, opts.root);
    st.arch = opts.arch;
    st.run_started = status.now(io);
    const since = try arena.alloc(i64, n);
    @memset(since, 0);
    var repo_checked: i64 = st.run_started;
    if (status.checkRepo(arena, io, opts.root, opts.arch, st.known_missing)) |c| st.repo = c.repo;
    writeStatus(io, opts, &st, jobs, state, since, announced, qdir);

    var failed: std.ArrayList([]const u8) = .empty;
    var skipped: std.ArrayList([]const u8) = .empty;
    var running: usize = 0;
    var heavy_running = false;
    var stop = false;

    while (true) {
        if (!stop and queue.pending(io, qdir)) {
            stop = true;
            interrupted = true;
            term.print("==> a package was queued: nothing new is started; {d} running build(s) end first\n", .{running});
        }
        // Set when a job is settled inline in the pass below (up to date, skipped): one that
        // an earlier index was waiting for may now be ready, so another pass is needed even
        // when nothing is running (a package named on `pkg` waits for its run-time
        // dependencies, which come after it in the order).
        var settled = false;
        if (!stop) {
            // Nothing starts beside a heavy build, nor past one waiting for the others to end.
            var hold = heavy_running;
            for (0..n) |j| {
                if (state[j] != .pending) continue;
                var ready = true;
                var blocked: ?usize = null;
                for (waits[j]) |w| switch (state[w]) {
                    // The first one that failed names the cause; else one that was skipped.
                    .failed => {
                        if (blocked == null or state[blocked.?] != .failed) blocked = w;
                    },
                    .skipped => {
                        if (blocked == null) blocked = w;
                    },
                    .pending, .running => ready = false,
                    .ok => {},
                };
                const r = t.recipes[jobs[j].idx];
                if (blocked) |b| {
                    state[j] = .skipped;
                    settled = true;
                    try skipped.append(arena, r.name);
                    const why = if (state[b] == .failed) "failed" else "was skipped";
                    term.print("==> {s}: skipped, it needs {s}, which {s}\n", .{ r.name, t.recipes[jobs[b].idx].name, why });
                    recordResult(arena, io, opts, &st, jobs[j].id, "skipped", jobs[b].id);
                    continue;
                }
                if (!ready) continue;
                // Everything in its build root is settled: compare.
                roots[j] = try inputs.buildRootHash(arena, t, outputs, jobs[j].idx);
                if (!jobs[j].certain) {
                    if (jobs[j].old_root) |old| if (!jobs[j].script_changed and std.mem.eql(u8, &old, &roots[j])) {
                        state[j] = .ok;
                        settled = true;
                        term.print("==> {s}: up to date\n", .{jobs[j].id});
                        continue;
                    };
                    if (!announced[j]) {
                        announced[j] = true;
                        term.print("==> {s}: {s}; rebuilding\n", .{ jobs[j].id, if (jobs[j].script_changed) "dkbuild's macros changed its build script" else "packages it builds against changed" });
                    }
                }
                if (hold or running >= parallel) continue;
                const heavy = build.isHeavy(r);
                if (heavy and running > 0) {
                    hold = true;
                    continue;
                }
                workers[j] = .{ .shared = &shared, .io = io, .job = j, .r = t.recipes[jobs[j].idx], .opts = opts, .buffered = buffered };
                if (!jobs[j].certain) if (outputs[jobs[j].idx]) |prev| {
                    workers[j].bump = .{ .t = t, .idx = jobs[j].idx, .root = opts.root, .io = io, .arch = opts.arch, .own_before = jobs[j].own };
                    workers[j].rebuild = .{ .previous = prev, .bump = Bump.call, .ctx = &workers[j].bump };
                };
                workers[j].thread = std.Thread.spawn(.{}, workerMain, .{&workers[j]}) catch |err| {
                    term.print("error: cannot start a thread for {s}: {s}\n", .{ r.name, @errorName(err) });
                    std.process.exit(1);
                };
                state[j] = .running;
                since[j] = status.now(io);
                running += 1;
                if (buffered) term.print("--> {s}: started{s} ({d} running)\n", .{ jobs[j].id, if (heavy) ", alone" else "", running });
                if (heavy) {
                    heavy_running = true;
                    hold = true;
                }
            }
        }
        writeStatus(io, opts, &st, jobs, state, since, announced, qdir);
        if (running == 0) {
            if (settled and !stop) continue;
            break;
        }

        shared.mutex.lockUncancelable(io);
        while (shared.done.items.len == 0) shared.cond.waitUncancelable(io, &shared.mutex);
        const finished = try arena.dupe(usize, shared.done.items);
        shared.done.clearRetainingCapacity();
        shared.mutex.unlock(io);

        for (finished) |j| {
            if (j == wake) continue;
            const w = &workers[j];
            w.thread.join();
            running -= 1;
            if (build.isHeavy(w.r)) heavy_running = false;
            if (w.console.items.len > 0) term.emit(w.console.items);
            w.console.deinit(std.heap.smp_allocator);
            if (w.err) |err| {
                if (err == error.MissingDependency) {
                    // already explained ("skipped, it needs ..."); its dependents skip too
                    state[j] = .skipped;
                    try skipped.append(arena, w.r.name);
                    recordResult(arena, io, opts, &st, jobs[j].id, "skipped", null);
                    continue;
                }
                term.print("{s}: {s}\n", .{ w.r.name, @errorName(err) });
                state[j] = .failed;
                recordResult(arena, io, opts, &st, jobs[j].id, "failed", null);
                try failed.append(arena, w.r.name);
                if (!keep_going and !stop) {
                    stop = true;
                    if (running > 0) term.print("stopping: waiting for {d} running build(s) to end\n", .{running});
                }
                continue;
            }
            state[j] = .ok;
            outputs[jobs[j].idx] = w.result.produced;
            const r_now = t.recipes[jobs[j].idx];
            if (w.result.release != w.r.release) {
                // Bumped: the record is for the new release and the edited recipe.
                jobs[j].version = try std.fmt.allocPrint(arena, "{s}-r{d}", .{ r_now.version, w.result.release });
                jobs[j].id = try std.fmt.allocPrint(arena, "{s}-{s}", .{ r_now.name, jobs[j].version });
                jobs[j].own = w.bump.own_after;
                // The script exports `release`, so its hash changes with the bump
                // too: recorded for the old release, every later run would see
                // "macros changed" and rebuild (and bump) again.
                jobs[j].script = build.scriptHash(arena, io, r_now, opts) catch jobs[j].script;
            }
            const record = try inputs.format(arena, .{ .version = jobs[j].version, .inputs = jobs[j].own, .deps = roots[j], .output = w.result.produced.output, .interface = w.result.produced.interface, .script = jobs[j].script });
            replaceFile(arena, io, jobs[j].rec_path, record) catch |err| {
                term.print("warning: cannot write {s}: {s}\n", .{ jobs[j].rec_path, @errorName(err) });
            };
            recordResult(arena, io, opts, &st, jobs[j].id, "built", null);
            // the index changed: is the repository still consistent? (at most every two minutes)
            if (status.now(io) - repo_checked >= 120) {
                repo_checked = status.now(io);
                if (status.checkRepo(arena, io, opts.root, opts.arch, st.known_missing)) |checked| st.repo = checked.repo;
            }
        }
        writeStatus(io, opts, &st, jobs, state, since, announced, qdir);
    }
    // a world has ended: what is missing now is the baseline the next checks call new against (status.zig)
    if (world and !interrupted) if (status.checkRepo(arena, io, opts.root, opts.arch, st.known_missing)) |c| {
        st.known_missing = c.names;
        if (status.checkRepo(arena, io, opts.root, opts.arch, st.known_missing)) |again| st.repo = again.repo;
        writeStatus(io, opts, &st, jobs, state, since, announced, qdir);
    };
    return .{ .failed = failed.items, .skipped = skipped.items, .interrupted = interrupted };
}

/// `release = N` becomes `N + 1` in the recipe's package.toml and in the
/// tree's copy of the recipe. Runs in the worker that built it.
fn bumpRelease(io: Io, t: tree.Tree, idx: usize, root: []const u8, arch: []const u8, own_before: inputs.Hex, own_after: *inputs.Hex) !u32 {
    var st = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer st.deinit();
    const arena = st.allocator();
    const recipes = @constCast(t.recipes);
    const r = &recipes[idx];
    const path = try std.fs.path.join(arena, &.{ try recipe.dirPath(arena, root, r.name), "package.toml" });
    // The record for the new release says these inputs are built. If the recipe, a patch or a file was edited
    // while this build ran, they are not: refuse, rather than record the edit as built.
    const now = try inputs.ownHash(arena, io, root, r.name, arch);
    if (!std.mem.eql(u8, &now, &own_before)) return error.RecipeChangedDuringBuild;
    const next = r.release + 1;
    // the file's top-level number is the release less this architecture's release_extra
    try setRelease(arena, io, path, r.release - r.release_extra, next - r.release_extra);
    // taken at once, from what was just written
    own_after.* = try inputs.ownHash(arena, io, root, r.name, arch);
    r.release = next;
    return next;
}

/// Where the number of the top-level `release = N` line is: [start, end).
fn releaseValue(text: []const u8) ?[2]usize {
    var start: usize = 0;
    var open: ?[]const u8 = null; // inside a multi-line string, closed by these quotes
    while (start < text.len) {
        const end = std.mem.indexOfScalarPos(u8, text, start, '\n') orelse text.len;
        const line = text[start..end];
        const inside = open != null;
        open = inputs.scanQuotes(line, open);
        if (inside) {
            start = end + 1;
            continue;
        }
        // Subpackage tables come after every top-level key (SPEC.md 5.1).
        if (line.len > 0 and line[0] == '[') return null;
        if (std.mem.startsWith(u8, line, "release")) {
            var i: usize = "release".len;
            while (i < line.len and line[i] == ' ') i += 1;
            if (i < line.len and line[i] == '=') {
                i += 1;
                while (i < line.len and line[i] == ' ') i += 1;
                const d0 = i;
                while (i < line.len and std.ascii.isDigit(line[i])) i += 1;
                if (i > d0) return .{ start + d0, start + i };
            }
        }
        start = end + 1;
    }
    return null;
}

/// Changes a recipe's release from `from` to `to`: that number alone, only if the file still says `from`, and
/// through a new file, so that a full disk or an interrupted run cannot leave package.toml cut short.
pub fn setRelease(arena: std.mem.Allocator, io: Io, path: []const u8, from: u32, to: u32) !void {
    const text = try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .limited(1 << 22));
    const span = releaseValue(text) orelse return error.NoReleaseLine;
    if ((std.fmt.parseInt(u32, text[span[0]..span[1]], 10) catch 0) != from) return error.ReleaseChanged;
    try replaceFile(arena, io, path, try std.fmt.allocPrint(arena, "{s}{d}{s}", .{ text[0..span[0]], to, text[span[1]..] }));
}

/// Writes `path` whole or not at all.
pub fn replaceFile(arena: std.mem.Allocator, io: Io, path: []const u8, data: []const u8) !void {
    const part = try std.fmt.allocPrint(arena, "{s}.part", .{path});
    errdefer std.Io.Dir.cwd().deleteFile(io, part) catch {};
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = part, .data = data });
    try std.Io.Dir.cwd().rename(part, std.Io.Dir.cwd(), path, io);
}

test "the release line is found past build scripts, and only it is changed (SS-23, BC-23)" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const io = std.testing.io;
    // before the real key: a multi-line string holding what looks like it, and a line starting with '['
    const text = "name = \"a\"\ndescription = \"\"\"\nrelease = 3\n[not a table]\n\"\"\"\nrelease = 3\ninstall = '''\ncat <<E\nrelease = 3\nE\n'''\n";
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.writeFile(io, .{ .sub_path = "package.toml", .data = text });
    const path = try std.fs.path.join(a, &.{ try tmp.dir.realPathFileAlloc(io, ".", a), "package.toml" });
    try setRelease(a, io, path, 3, 4);
    const got = try tmp.dir.readFileAlloc(io, "package.toml", a, .limited(4096));
    try std.testing.expectEqualStrings("name = \"a\"\ndescription = \"\"\"\nrelease = 3\n[not a table]\n\"\"\"\nrelease = 4\ninstall = '''\ncat <<E\nrelease = 3\nE\n'''\n", got);
    // changed by hand meanwhile: not overwritten
    try std.testing.expectError(error.ReleaseChanged, setRelease(a, io, path, 3, 4));
    try std.testing.expectError(error.FileNotFound, tmp.dir.access(io, "package.toml.part", .{}));
}

test "an automatic bump of a recipe with release_extra raises the file's release by one, and the extra stays" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.createDirPath(io, "profiles");
    try tmp.dir.createDirPath(io, "packages/x/x");
    try tmp.dir.writeFile(io, .{ .sub_path = "profiles/aarch64.toml", .data = "q" });
    const text = "name = \"x\"\nversion = \"1\"\nrelease = 3\nsummary = \"s\"\nlicense = \"MIT\"\nsource = [{ url = \"u\", sha256 = \"0000000000000000000000000000000000000000000000000000000000000000\" }]\ninstall = \"true\"\n\n[arch.aarch64]\nrelease_extra = 2\n";
    try tmp.dir.writeFile(io, .{ .sub_path = "packages/x/x/package.toml", .data = text });
    const root = try tmp.dir.realPathFileAlloc(io, ".", a);
    var diag: recipe.Diagnostic = .{};
    var recipes = [_]recipe.Recipe{try recipe.parseFor(a, text, "aarch64", &diag)};
    try std.testing.expectEqual(@as(u32, 5), recipes[0].release);
    const before = try inputs.ownHash(a, io, root, "x", "aarch64");
    var after = before;
    try std.testing.expectEqual(@as(u32, 6), try bumpRelease(io, .{ .recipes = &recipes }, 0, root, "aarch64", before, &after));
    const got = try tmp.dir.readFileAlloc(io, "packages/x/x/package.toml", a, .limited(4096));
    try std.testing.expectEqualStrings(try std.mem.replaceOwned(u8, a, text, "release = 3\n", "release = 4\n"), got);
    try std.testing.expectEqual(@as(u32, 6), (try recipe.parseFor(a, got, "aarch64", &diag)).release);
    try std.testing.expectEqual(@as(u32, 6), recipes[0].release);
}

test "releaseValue finds the top-level release, however it is spaced" {
    const t1 = "name = \"a\"\nrelease = 12\nsummary = \"s\"\n";
    const s1 = releaseValue(t1).?;
    try std.testing.expectEqualStrings("12", t1[s1[0]..s1[1]]);
    const t2 = "name      = \"a\"\nrelease   = 3\n";
    const s2 = releaseValue(t2).?;
    try std.testing.expectEqualStrings("3", t2[s2[0]..s2[1]]);
    try std.testing.expect(releaseValue("name = \"a\"\n[subpackages.x]\nrelease = 1\n") == null);
    try std.testing.expect(releaseValue("# release = 4\nreleases = 2\n") == null);
}

fn rc(name: []const u8, build_deps: []const []const u8) recipe.Recipe {
    return rcr(name, build_deps, &.{});
}

fn rcr(name: []const u8, build_deps: []const []const u8, run_deps: []const []const u8) recipe.Recipe {
    return .{
        .name = name, .version = "1", .release = 1, .summary = "s", .license = "MIT",
        .source = &.{}, .install = "x", .builddeps = build_deps, .rundeps = run_deps,
    };
}

test "a job waits for a later job its dependencies need at run time, unless that would deadlock" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const t: tree.Tree = .{ .recipes = &.{
        rc("app", &.{"tool"}),
        rcr("tool", &.{}, &.{"helper"}),
        rc("helper", &.{}),
        rcr("loop", &.{}, &.{"loopuser"}),
        rc("loopuser", &.{"loop"}),
    } };
    // order: tool, app, helper (helper after app: a run-time need only);
    // loop, loopuser (loopuser builds against loop, which needs it at run time)
    const jobs = [_]Job{
        .{ .idx = 1, .id = "tool", .rec_path = "", .version = "1-r1", .own = undefined, .certain = true, .script = undefined },
        .{ .idx = 0, .id = "app", .rec_path = "", .version = "1-r1", .own = undefined, .certain = true, .script = undefined },
        .{ .idx = 2, .id = "helper", .rec_path = "", .version = "1-r1", .own = undefined, .certain = true, .script = undefined },
        .{ .idx = 3, .id = "loop", .rec_path = "", .version = "1-r1", .own = undefined, .certain = true, .script = undefined },
        .{ .idx = 4, .id = "loopuser", .rec_path = "", .version = "1-r1", .own = undefined, .certain = true, .script = undefined },
    };
    const w = try waitLists(a, t, &jobs);
    // app waits for tool and for helper, which tool runs with
    try std.testing.expectEqualSlices(usize, &.{ 0, 2 }, w[1]);
    // loopuser waits for loop; loop's run-time need of loopuser adds nothing
    try std.testing.expectEqualSlices(usize, &.{3}, w[4]);
    try std.testing.expectEqual(@as(usize, 0), w[3].len);
}

test "a job waits only for earlier jobs it needs; up-to-date packages are not waited for" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const t: tree.Tree = .{ .recipes = &.{
        rc("app", &.{ "lib-devel", "zlib-devel" }),
        rc("lib", &.{"zlib-devel"}),
        rc("other", &.{}),
        rc("zlib", &.{}),
    } };
    // zlib is up to date (not in the list); lib, other, app are built in that order.
    const jobs = [_]Job{
        .{ .idx = 1, .id = "lib", .rec_path = "", .version = "1-r1", .own = undefined, .certain = true, .script = undefined },
        .{ .idx = 2, .id = "other", .rec_path = "", .version = "1-r1", .own = undefined, .certain = true, .script = undefined },
        .{ .idx = 0, .id = "app", .rec_path = "", .version = "1-r1", .own = undefined, .certain = true, .script = undefined },
    };
    const w = try waitLists(a, t, &jobs);
    try std.testing.expectEqual(@as(usize, 0), w[0].len);
    try std.testing.expectEqual(@as(usize, 0), w[1].len);
    try std.testing.expectEqualSlices(usize, &.{0}, w[2]);
}
