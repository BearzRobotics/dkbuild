//! The build server's status for the website: `work/status/status.json`, rewritten (whole, by rename) whenever a
//! build of `pkg` or `world` starts or ends. Caddy serves that folder read-only at repo.fenriros.dev/status/, and
//! fenriros.dev/status/ shows it, so that people can tell whether this is a good time to update.
//!
//! It holds what is building now, what is planned and queued, the last results (a failed build with the end of its
//! log), and whether the repository is consistent: packages whose dependencies no package in it provides (a library
//! moved to a new soname while what links it has not been rebuilt yet). That last part reads Packages.adb with the
//! apk of rootfs/dkrescue, as contrib/web-data.dksh does, so it needs no apk on the host.
//!
//! Not every missing dependency means "wait": some were never packaged (a package that needs electron, which is not
//! built yet), and they stay missing for months. So a world run that ends records what is missing then (`known_missing`),
//! and the next checks call new only what is not on that list, or a library whose soname moved (`so:libicuuc.so.78`
//! missing while `so:libicuuc.so.79` is there: its users are not rebuilt yet). The website warns on new ones only.
//!
//! Only the tail of a failed build's log is published, not whole logs.
const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;

/// Results kept across runs.
pub const recent_max = 100;
/// Lines of a failed build's log that are published.
pub const tail_lines = 40;
/// Planned builds listed by name (the count is always given).
pub const planned_max = 300;
/// Dependents named for each missing dependency.
pub const examples_max = 12;
/// Missing dependencies listed (most dependents first).
pub const missing_max = 60;

pub const Running = struct { id: []const u8, since: i64 };
pub const Result = struct {
    id: []const u8,
    /// "built", "failed" or "skipped"
    result: []const u8,
    time: i64,
    /// skipped: what it needed that failed
    reason: ?[]const u8 = null,
    /// failed: the end of its log
    log_tail: ?[]const u8 = null,
};
pub const Missing = struct {
    dependency: []const u8,
    dependents: usize,
    examples: []const []const u8,
    /// not missing when the last run ended, or a library whose soname moved
    new: bool = false,
};
pub const Repo = struct {
    checked: i64,
    packages: usize,
    /// packages with at least one dependency nothing provides
    broken: usize,
    /// packages with at least one new missing dependency: the reason to wait before updating
    new_broken: usize = 0,
    /// new ones first, then most dependents first
    missing: []const Missing,
};
/// A repository check, and every missing dependency's name (for `known_missing`; `Repo.missing` is cut short).
pub const Check = struct { repo: Repo, names: []const []const u8 };
pub const Status = struct {
    format: u32 = 1,
    updated: i64 = 0,
    arch: []const u8 = "",
    run_started: i64 = 0,
    running: []const Running = &.{},
    /// builds the run will make (never built, changed, or what they build against changed)
    planned: []const []const u8 = &.{},
    planned_total: usize = 0,
    /// not decided yet: rebuilt only if what they build against comes out different
    undecided: usize = 0,
    /// `dkbuild enqueue` entries not taken yet
    queued: []const []const u8 = &.{},
    /// newest first
    recent: []const Result = &.{},
    repo: ?Repo = null,
    /// what was missing when the last world run ended; null before one has
    known_missing: ?[]const []const u8 = null,
};

pub fn dirPath(arena: Allocator, root: []const u8) Allocator.Error![]const u8 {
    return std.fs.path.join(arena, &.{ root, "work", "status" });
}

pub fn now(io: Io) i64 {
    return Io.Clock.real.now(io).toSeconds();
}

/// The status a previous run left (for its results and its last repository check); empty when there is none.
pub fn load(arena: Allocator, io: Io, root: []const u8) Status {
    const path = std.fs.path.join(arena, &.{ root, "work", "status", "status.json" }) catch return .{};
    const text = Io.Dir.cwd().readFileAlloc(io, path, arena, .limited(16 << 20)) catch return .{};
    return std.json.parseFromSliceLeaky(Status, arena, text, .{ .ignore_unknown_fields = true, .allocate = .alloc_always }) catch .{};
}

/// Writes status.json (atomically: a reader never sees half a file). Errors are not fatal to a build.
pub fn write(io: Io, root: []const u8, s: Status) void {
    // its own arena: a world writes this thousands of times, and the caller's arena lives for the whole run
    var tmp = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer tmp.deinit();
    const arena = tmp.allocator();
    const dir = dirPath(arena, root) catch return;
    Io.Dir.cwd().createDirPath(io, dir) catch return;
    const text = std.json.Stringify.valueAlloc(arena, s, .{ .whitespace = .indent_1, .emit_null_optional_fields = false }) catch return;
    const path = std.fs.path.join(arena, &.{ dir, "status.json" }) catch return;
    const part = std.fmt.allocPrint(arena, "{s}.part", .{path}) catch return;
    Io.Dir.cwd().writeFile(io, .{ .sub_path = part, .data = text }) catch return;
    Io.Dir.cwd().rename(part, Io.Dir.cwd(), path, io) catch {};
}

/// The names in the enqueue directory that are waiting (dot files are the queue's own).
pub fn queued(arena: Allocator, io: Io, qdir: []const u8) []const []const u8 {
    var out: std.ArrayList([]const u8) = .empty;
    var d = Io.Dir.cwd().openDir(io, qdir, .{ .iterate = true }) catch return &.{};
    defer d.close(io);
    var it = d.iterate();
    while (it.next(io) catch null) |e| {
        if (e.name.len == 0 or e.name[0] == '.') continue;
        out.append(arena, arena.dupe(u8, e.name) catch continue) catch {};
    }
    std.mem.sort([]const u8, out.items, {}, lessThan);
    return out.items;
}

fn lessThan(_: void, a: []const u8, b: []const u8) bool {
    return std.mem.lessThan(u8, a, b);
}

/// The last `n` lines of a file (a failed build's log), or null.
pub fn tail(arena: Allocator, io: Io, path: []const u8, n: usize) ?[]const u8 {
    // a log can be hundreds of MiB: read it in an arena of its own and keep only the tail
    var tmp = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer tmp.deinit();
    const text = Io.Dir.cwd().readFileAlloc(io, path, tmp.allocator(), .limited(1 << 30)) catch return null;
    return arena.dupe(u8, lastLines(text, n)) catch null;
}

fn lastLines(text: []const u8, n: usize) []const u8 {
    var end = text.len;
    while (end > 0 and text[end - 1] == '\n') end -= 1;
    var i = end;
    var seen: usize = 0;
    while (i > 0) : (i -= 1) {
        if (text[i - 1] == '\n') {
            seen += 1;
            if (seen == n) break;
        }
    }
    return text[i..end];
}

/// A result at the front of `old`, keeping at most recent_max.
pub fn prepend(arena: Allocator, old: []const Result, r: Result) []const Result {
    const keep = @min(old.len, recent_max - 1);
    const out = arena.alloc(Result, keep + 1) catch return old;
    out[0] = r;
    @memcpy(out[1..], old[0..keep]);
    return out;
}

/// The repository check: `apk adbdump` of repo/<arch>/Packages.adb (rootfs/dkrescue's apk, through its own loader),
/// then every dependency that no package or `provides` entry names, new or in `known`. Null when it cannot be read.
pub fn checkRepo(gpa_arena: Allocator, io: Io, root: []const u8, arch: []const u8, known: ?[]const []const u8) ?Check {
    // the dump and its maps in an arena of their own (megabytes, after every build); only the result is kept
    var tmp = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer tmp.deinit();
    const arena = tmp.allocator();
    const r = std.fs.path.join(arena, &.{ root, "rootfs", "dkrescue" }) catch return null;
    const loader = std.fmt.allocPrint(arena, "{s}/usr/lib/libc.so", .{r}) catch return null;
    const libs = std.fmt.allocPrint(arena, "{s}/usr/lib", .{r}) catch return null;
    const apk = std.fmt.allocPrint(arena, "{s}/usr/bin/apk", .{r}) catch return null;
    const adb = std.fmt.allocPrint(arena, "{s}/repo/{s}/Packages.adb", .{ root, arch }) catch return null;
    const res = std.process.run(arena, io, .{ .argv = &.{ loader, "--library-path", libs, apk, "adbdump", adb }, .stdout_limit = .limited(512 << 20) }) catch return null;
    switch (res.term) {
        .exited => |c| if (c != 0) return null,
        else => return null,
    }
    const found = parseDump(arena, now(io), res.stdout, known) catch return null;
    return copyCheck(gpa_arena, found) catch null;
}

fn copyCheck(a: Allocator, c: Check) Allocator.Error!Check {
    const r = c.repo;
    const missing = try a.alloc(Missing, r.missing.len);
    for (r.missing, missing) |m, *out| {
        const ex = try a.alloc([]const u8, m.examples.len);
        for (m.examples, ex) |e, *o| o.* = try a.dupe(u8, e);
        out.* = .{ .dependency = try a.dupe(u8, m.dependency), .dependents = m.dependents, .examples = ex, .new = m.new };
    }
    const names = try a.alloc([]const u8, c.names.len);
    for (c.names, names) |n, *o| o.* = try a.dupe(u8, n);
    return .{ .repo = .{ .checked = r.checked, .packages = r.packages, .broken = r.broken, .new_broken = r.new_broken, .missing = missing }, .names = names };
}

/// `so:libicuuc.so.78` -> `so:libicuuc.so.`: what every soname of that library starts with. Null for others.
fn sonameStem(dep: []const u8) ?[]const u8 {
    if (!std.mem.startsWith(u8, dep, "so:")) return null;
    const i = std.mem.lastIndexOf(u8, dep, ".so.") orelse return null;
    return dep[0 .. i + ".so.".len];
}

/// The name a dependency or provides entry stands for: `so:libz.so.1`, `foo` of `foo>=1.2`, `cmd:x` of `cmd:x=1`.
fn depName(s: []const u8) []const u8 {
    const i = std.mem.indexOfAny(u8, s, "=<>~") orelse s.len;
    return s[0..i];
}

/// `apk adbdump` of an index: `  - name: X` starts a package; `    depends:` and `    provides:` open lists of
/// `      - item` lines.
pub fn parseDump(arena: Allocator, checked: i64, dump: []const u8, known: ?[]const []const u8) !Check {
    const Sec = enum { none, depends, provides };
    var provided: std.StringHashMapUnmanaged(void) = .empty;
    const Dep = struct { pkg: []const u8, dep: []const u8 };
    var deps: std.ArrayList(Dep) = .empty;
    var pkg: ?[]const u8 = null;
    var sec: Sec = .none;
    var packages: usize = 0;
    var it = std.mem.splitScalar(u8, dump, '\n');
    while (it.next()) |line| {
        if (std.mem.startsWith(u8, line, "  - name: ")) {
            const n = std.mem.trim(u8, line["  - name: ".len..], " ");
            pkg = n;
            packages += 1;
            try provided.put(arena, n, {});
            sec = .none;
            continue;
        }
        if (std.mem.startsWith(u8, line, "    ") and line.len > 4 and line[4] != ' ') {
            sec = if (std.mem.startsWith(u8, line[4..], "depends:")) .depends else if (std.mem.startsWith(u8, line[4..], "provides:")) .provides else .none;
            continue;
        }
        if (!std.mem.startsWith(u8, line, "      - ")) continue;
        // adbdump writes YAML: a value that starts with '!' is quoted ('!postfix')
        const item = std.mem.trim(u8, std.mem.trim(u8, line["      - ".len..], " "), "'");
        if (item.len == 0) continue;
        switch (sec) {
            .provides => try provided.put(arena, depName(item), {}),
            .depends => if (item[0] != '!') if (pkg) |p| try deps.append(arena, .{ .pkg = p, .dep = depName(item) }),
            .none => {},
        }
    }
    // libraries some soname of which is there: one of theirs missing is a soname that moved
    var stems: std.StringHashMapUnmanaged(void) = .empty;
    var pit = provided.keyIterator();
    while (pit.next()) |k| if (sonameStem(k.*)) |stem| try stems.put(arena, stem, {});
    var old: std.StringHashMapUnmanaged(void) = .empty;
    if (known) |list| for (list) |k| try old.put(arena, k, {});
    // missing dependency -> its dependents
    var by: std.StringArrayHashMapUnmanaged(std.ArrayList([]const u8)) = .empty;
    var broken: std.StringHashMapUnmanaged(void) = .empty;
    var new_broken: std.StringHashMapUnmanaged(void) = .empty;
    for (deps.items) |d| {
        if (provided.contains(d.dep)) continue;
        try broken.put(arena, d.pkg, {});
        if (isNew(d.dep, known != null, &old, &stems)) try new_broken.put(arena, d.pkg, {});
        const g = try by.getOrPut(arena, d.dep);
        if (!g.found_existing) g.value_ptr.* = .empty;
        // a package lists a dependency once; the same one twice is harmless to count once
        if (g.value_ptr.items.len == 0 or !std.mem.eql(u8, g.value_ptr.items[g.value_ptr.items.len - 1], d.pkg)) try g.value_ptr.append(arena, d.pkg);
    }
    var missing: std.ArrayList(Missing) = .empty;
    for (by.keys(), by.values()) |dep, list| {
        const ex = list.items[0..@min(list.items.len, examples_max)];
        try missing.append(arena, .{ .dependency = dep, .dependents = list.items.len, .examples = ex, .new = isNew(dep, known != null, &old, &stems) });
    }
    std.mem.sort(Missing, missing.items, {}, struct {
        fn lt(_: void, a: Missing, b: Missing) bool {
            if (a.new != b.new) return a.new;
            if (a.dependents != b.dependents) return a.dependents > b.dependents;
            return std.mem.lessThan(u8, a.dependency, b.dependency);
        }
    }.lt);
    return .{
        .repo = .{ .checked = checked, .packages = packages, .broken = broken.count(), .new_broken = new_broken.count(), .missing = missing.items[0..@min(missing.items.len, missing_max)] },
        .names = by.keys(),
    };
}

/// New: a soname that moved, or (once a run has ended) not missing when it ended.
fn isNew(dep: []const u8, have_known: bool, old: *const std.StringHashMapUnmanaged(void), stems: *const std.StringHashMapUnmanaged(void)) bool {
    if (sonameStem(dep)) |stem| if (stems.contains(stem)) return true;
    return have_known and !old.contains(dep);
}

test "parseDump: a dependency nothing provides is missing; provides, versions and conflicts are understood" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const dump =
        \\packages: # 4 items
        \\  - name: app
        \\    version: 1-r1
        \\    depends: # 5 items
        \\      - so:libicuuc.so.78
        \\      - lib>=2
        \\      - !old
        \\      - '!quoted'
        \\      - cmd:sh
        \\  - name: lib
        \\    version: 2-r1
        \\    provides: # 2 items
        \\      - so:libicuuc.so.79=79.1
        \\      - cmd:sh=1
        \\  - name: other
        \\    depends: # 1 items
        \\      - so:libicuuc.so.78
        \\  - name: fine
        \\    depends: # 1 items
        \\      - so:libicuuc.so.79
    ;
    const c = try parseDump(a, 7, dump, null);
    const r = c.repo;
    try std.testing.expectEqual(@as(usize, 4), r.packages);
    try std.testing.expectEqual(@as(usize, 2), r.broken);
    try std.testing.expectEqual(@as(usize, 1), r.missing.len);
    try std.testing.expectEqualStrings("so:libicuuc.so.78", r.missing[0].dependency);
    try std.testing.expectEqual(@as(usize, 2), r.missing[0].dependents);
    try std.testing.expectEqualStrings("app", r.missing[0].examples[0]);
    // so.79 is there: so.78 is a soname that moved, new with or without a list of known gaps
    try std.testing.expect(r.missing[0].new);
    try std.testing.expectEqual(@as(usize, 2), r.new_broken);
    try std.testing.expectEqual(@as(usize, 1), c.names.len);
}

test "parseDump: a gap missing when the last run ended is not new; one that appeared since is" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const dump =
        \\packages: # 2 items
        \\  - name: chat
        \\    depends: # 1 items
        \\      - electron
        \\  - name: viewer
        \\    depends: # 1 items
        \\      - libgone
    ;
    const first = (try parseDump(a, 1, dump, null)).repo;
    try std.testing.expectEqual(@as(usize, 2), first.broken);
    try std.testing.expectEqual(@as(usize, 0), first.new_broken);
    const r = (try parseDump(a, 2, dump, &.{"electron"})).repo;
    try std.testing.expectEqual(@as(usize, 2), r.broken);
    try std.testing.expectEqual(@as(usize, 1), r.new_broken);
    try std.testing.expectEqualStrings("libgone", r.missing[0].dependency);
    try std.testing.expect(r.missing[0].new);
    try std.testing.expect(!r.missing[1].new);
}

test "lastLines and prepend" {
    try std.testing.expectEqualStrings("c\nd", lastLines("a\nb\nc\nd\n\n", 2));
    try std.testing.expectEqualStrings("a\nb", lastLines("a\nb", 5));
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    var list: []const Result = &.{};
    for (0..recent_max + 5) |i| list = prepend(a, list, .{ .id = "x", .result = "built", .time = @intCast(i) });
    try std.testing.expectEqual(@as(usize, recent_max), list.len);
    try std.testing.expectEqual(@as(i64, recent_max + 4), list[0].time);
}

test "a status survives a write and a load" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const root = try tmp.dir.realPathFileAlloc(io, ".", a);
    write(io, root, .{ .updated = 5, .arch = "x86_64", .recent = &.{.{ .id = "a-1-r1", .result = "failed", .time = 4, .log_tail = "error: x" }} });
    const s = load(a, io, root);
    try std.testing.expectEqual(@as(i64, 5), s.updated);
    try std.testing.expectEqualStrings("error: x", s.recent[0].log_tail.?);
    try std.testing.expect(s.repo == null);
}
