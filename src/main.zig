const std = @import("std");
const recipe = @import("recipe.zig");
const tree = @import("tree.zig");
const fetch = @import("fetch.zig");
const npmdeps = @import("npmdeps.zig");
const gemdeps = @import("gemdeps.zig");
const pubdeps = @import("pubdeps.zig");
const hackagedeps = @import("hackagedeps.zig");
const pydeps = @import("pydeps.zig");
const build = @import("build.zig");
const inputs = @import("inputs.zig");
const term = @import("term.zig");
const bootstrap = @import("bootstrap.zig");
const sandbox = @import("sandbox.zig");
const doctor = @import("doctor.zig");
const cbuild = @import("cbuild.zig");
const sched = @import("sched.zig");
const queue = @import("queue.zig");
const imagefile = @import("image.zig");
const repocheck = @import("repocheck.zig");
const discs = @import("discs.zig");

const help = @import("help.zig");
/// What a wrong command line prints (on standard error, exit 2): the command's own help once the command is known (`cur_cmd`), else the overview.
const usage = help.top;
var cur_cmd: []const u8 = "";

/// One build or prune per tree at a time: a second would delete the first's build directories and share its
/// half-written packages, and prune would delete what a build is using. The lock goes when the process does.
/// Runs a command with this process's standard streams and returns its exit status (128 + the signal when it was killed).
fn runChild(io: std.Io, argv: []const []const u8) u8 {
    var child = std.process.spawn(io, .{ .argv = argv }) catch |err| {
        std.debug.print("error: cannot start {s}: {s}\n", .{ argv[0], @errorName(err) });
        return 1;
    };
    const term_ = child.wait(io) catch return 1;
    return switch (term_) {
        .exited => |code| code,
        .signal => |sig| @intCast(128 + @backingInt(sig)),
        else => 1,
    };
}

fn lockTree(arena: std.mem.Allocator, io: std.Io, root: []const u8) !std.Io.File {
    const dir = try std.fs.path.join(arena, &.{ root, "work" });
    std.Io.Dir.cwd().createDirPath(io, dir) catch {};
    return try fetch.tryExclusive(io, try std.fs.path.join(arena, &.{ dir, "dkbuild.lock" })) orelse {
        std.debug.print("error: another dkbuild (pkg, world or prune) is working in this tree; wait for it, or stop it\n", .{});
        std.process.exit(1);
    };
}

/// `pkg` and `world` with --dry-run: what would be built, in build order, and why; what is only rebuilt if a dependency's output changes; which sources are not
/// fetched; which recipes were edited without a release bump. Builds, fetches and writes nothing (the lock is held, so no run is going on).
fn dryRunPlan(arena: std.mem.Allocator, io: std.Io, root: []const u8, arch: []const u8, t: tree.Tree, jobs: []const sched.Job, unbumped: []const []const u8, what: []const u8) !u8 {
    const cache = try std.fs.path.join(arena, &.{ root, "cache" });
    var certain: usize = 0;
    var unfetched: usize = 0;
    std.debug.print("dkbuild {s} --dry-run ({s}): {d} recipe(s) considered, in build order\n", .{ what, arch, jobs.len });
    for (jobs) |j| {
        if (!j.certain) continue;
        certain += 1;
        const r = t.recipes[j.idx];
        const rec_path = j.rec_path;
        const why: []const u8 = if (std.Io.Dir.cwd().access(io, rec_path, .{})) |_| "new release or version, or --force" else |_| "never built";
        var missing: std.ArrayList(u8) = .empty;
        for (r.source) |src| {
            if (src != .tarball) continue;
            const f = try fetch.cachePath(arena, cache, src.tarball.sha256);
            std.Io.Dir.cwd().access(io, f, .{}) catch {
                try missing.appendSlice(arena, " ");
                try missing.appendSlice(arena, std.fs.path.basename(src.tarball.url));
            };
        }
        if (missing.items.len > 0) unfetched += 1;
        std.debug.print("  build    {s}-{s}  ({s}){s}{s}\n", .{ r.name, j.version, why, if (missing.items.len > 0) "  NOT FETCHED:" else "", missing.items });
    }
    const maybe = jobs.len - certain;
    std.debug.print("{d} to build; {d} up to date (rebuilt only if something they build against changes in this run); {d} edited without a release bump", .{ certain, maybe, unbumped.len });
    if (unfetched > 0) std.debug.print("; {d} with sources not fetched (run `dkbuild fetch`)", .{unfetched});
    std.debug.print("\n", .{});
    for (unbumped) |n| std.debug.print("  needs a release bump: {s}\n", .{n});
    return if (unbumped.len > 0 or unfetched > 0) 1 else 0;
}

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);

    // Used by the cargo vendoring script (fetch.zig): the store key of one vendored crate.
    if (args.len == 3 and std.mem.eql(u8, args[1], "crate-key")) {
        const key = try fetch.crateKey(arena, init.io, args[2]);
        try std.Io.File.stdout().writeStreamingAll(init.io, try std.fmt.allocPrint(arena, "{s}\n", .{key}));
        return;
    }

    // The caller's umask would decide the modes of what is unpacked, installed and so packaged: with 077,
    // /usr ships readable by root alone. This covers the sandbox too, which is this program run again.
    _ = std.os.linux.syscall1(.umask, 0o022);

    // The sandbox runs in a copy of this program (sandbox.zig).
    if (args.len > 1 and std.mem.eql(u8, args[1], sandbox.subcommand)) sandbox.childMain(args[2..]);

    var root: []const u8 = ".";
    var i: usize = 1;
    if (i + 1 < args.len and std.mem.eql(u8, args[i], "--tree")) {
        root = args[i + 1];
        i += 2;
    }
    if (i >= args.len) return die(usage);
    const cmd = args[i];
    const rest = args[i + 1 ..];

    // Explicit help: standard output, exit 0, before anything is read or locked.
    if (std.mem.eql(u8, cmd, "-h") or std.mem.eql(u8, cmd, "--help") or std.mem.eql(u8, cmd, "help")) {
        var text: []const u8 = help.top;
        if (std.mem.eql(u8, cmd, "help") and rest.len > 0) text = help.forCommand(rest[0]) orelse {
            std.debug.print("dkbuild: no command named '{s}'\n\n{s}", .{ rest[0], help.top });
            std.process.exit(2);
        };
        try std.Io.File.stdout().writeStreamingAll(init.io, text);
        return;
    }
    if (help.forCommand(cmd)) |text| {
        for (rest) |a| {
            if (std.mem.eql(u8, a, "--")) break;
            if (std.mem.eql(u8, a, "-h") or std.mem.eql(u8, a, "--help")) {
                try std.Io.File.stdout().writeStreamingAll(init.io, text);
                return;
            }
        }
        cur_cmd = cmd;
    }

    var problems: std.ArrayList(tree.Problem) = .empty;

    if (std.mem.eql(u8, cmd, "check")) {
        // --repo: the built packages rather than the recipes (src/repocheck.zig)
        if (rest.len == 1 and std.mem.eql(u8, rest[0], "--repo")) {
            const clean = repocheck.run(arena, init.io, root, build.native_arch) catch std.process.exit(2);
            if (!clean) std.process.exit(1);
            return;
        }
        var checked: usize = 0;
        // Files named directly are checked on their own.
        var names: std.ArrayList([]const u8) = .empty;
        for (rest) |a| {
            if (std.mem.endsWith(u8, a, ".toml")) {
                checked += 1;
                const text = std.Io.Dir.cwd().readFileAlloc(init.io, a, arena, .limited(1 << 20)) catch |err| {
                    try problems.append(arena, .{ .where = a, .message = @errorName(err) });
                    continue;
                };
                var diag: recipe.Diagnostic = .{};
                // A file in an images directory is an image description, not a recipe.
                if (inImagesDir(a) and hasKindKey(text)) {
                    _ = discs.parse(arena, text, &diag) catch |err| switch (err) {
                        error.InvalidSet => try problems.append(arena, .{ .where = a, .message = diag.message }),
                        error.OutOfMemory => return err,
                    };
                    continue;
                }
                if (inImagesDir(a)) {
                    _ = imagefile.parse(arena, text, &diag) catch |err| switch (err) {
                        error.InvalidImage => try problems.append(arena, .{ .where = a, .message = diag.message }),
                        error.OutOfMemory => return err,
                    };
                    continue;
                }
                _ = recipe.parse(arena, text, &diag) catch |err| switch (err) {
                    error.InvalidRecipe => try problems.append(arena, .{ .where = a, .message = diag.message }),
                    error.OutOfMemory => return err,
                };
            } else try names.append(arena, a);
        }
        if (rest.len == 0 or names.items.len > 0) {
            var t = try tree.load(arena, init.io, root, &problems);
            // Until the tree builds its own toolchain (SPEC.md 9), dependencies
            // it doesn't provide are assumed to be in the base image (SPEC.md 7.3).
            t.allow_external = true;
            if (rest.len == 0) try t.collisions(arena, &problems);
            checked += if (rest.len == 0) t.recipes.len else names.items.len;
            for (names.items) |n| {
                if (t.find(n) == null and !hasProblem(problems.items, n))
                    try problems.append(arena, .{ .where = n, .message = "not in the tree" });
            }
            // Dependencies must resolve, and must not form a cycle.
            var all: std.ArrayList([]const u8) = .empty;
            for (t.recipes) |r| if (rest.len == 0 or contains(names.items, r.name)) try all.append(arena, r.name);
            _ = try t.order(arena, all.items, &problems);
            // A source's file name that still carries an older version than its URL (a version bump that missed it).
            for (t.recipes) |r| {
                if (rest.len > 0 and !contains(names.items, r.name)) continue;
                for (r.source) |src| if (recipe.staleNameVersion(src)) |v| try problems.append(arena, .{
                    .where = r.name,
                    .message = try std.fmt.allocPrint(arena, "source name '{s}' has version {s}, which its url ({s}) does not: left from an older version?", .{ src.tarball.name.?, v, src.tarball.url }),
                });
            }
        }
        if (problems.items.len == 0) {
            std.debug.print("{d} recipe(s) ok\n", .{checked});
            return;
        }
        report(problems.items);
        std.process.exit(1);
    } else if (std.mem.eql(u8, cmd, "fetch")) {
        const t = try tree.load(arena, init.io, root, &problems);
        const cache = try std.fs.path.join(arena, &.{ root, "cache" });
        var failed = false;
        for (t.recipes) |r| {
            if (rest.len > 0 and !contains(rest, r.name)) continue;
            // Dependencies are vendored for the first tarball only, as the build
            // lays them in (ollama's second tarball is llama.cpp, no Go modules).
            var first_tb = true;
            var npm_found = false;
            var gem_found = false;
            var pub_found = false;
            for (r.source) |src| {
                var msg: []const u8 = "";
                if (fetch.fetchOne(arena, init.io, cache, src, &msg)) |st| {
                    std.debug.print("{s}: {s}\n", .{ r.name, @tagName(st) });
                    const is_first = src == .tarball and first_tb;
                    if (src == .tarball) first_tb = false;
                    if (is_first and contains(r.options, "zigdeps")) {
                        if (fetch.fetchZigDeps(arena, init.io, cache, src.tarball.sha256, &msg)) |zst| {
                            std.debug.print("{s}: zig dependencies {s}\n", .{ r.name, @tagName(zst) });
                        } else |zerr| {
                            failed = true;
                            std.debug.print("{s}: {s}\n", .{ r.name, if (msg.len > 0) msg else @errorName(zerr) });
                        }
                    }
                    // further sources with a Cargo project at their top (crubit beside Chromium)
                    if (!is_first and src.tarball.unpack and contains(r.options, "cargodeps") and
                        fetch.hasTopCargoLock(arena, init.io, try fetch.cachePath(arena, cache, src.tarball.sha256)))
                    {
                        if (fetch.fetchCargoDeps(arena, init.io, cache, src.tarball.sha256, "", &.{}, null, &.{}, &msg)) |cst| {
                            std.debug.print("{s}: Rust crates of a further source {s}\n", .{ r.name, @tagName(cst) });
                        } else |cerr| {
                            failed = true;
                            std.debug.print("{s}: {s}\n", .{ r.name, if (msg.len > 0) msg else @errorName(cerr) });
                        }
                    }
                    if (is_first and contains(r.options, "cargodeps")) {
                        if (fetch.fetchCargoDeps(arena, init.io, cache, src.tarball.sha256, try std.fs.path.join(arena, &.{ try recipe.dirPath(arena, root, r.name), "patches" }), r.patches, try fetch.recipeCargoLock(arena, r.options, try recipe.dirPath(arena, root, r.name)), try fetch.recipeCargoPaths(arena, r.options), &msg)) |cst| {
                            std.debug.print("{s}: Rust crates {s}\n", .{ r.name, @tagName(cst) });
                        } else |cerr| {
                            failed = true;
                            std.debug.print("{s}: {s}\n", .{ r.name, if (msg.len > 0) msg else @errorName(cerr) });
                        }
                    }
                    if (src == .tarball and src.tarball.unpack and contains(r.options, "gemdeps")) {
                        if (gemdeps.fetchGemDeps(arena, init.io, cache, src.tarball.sha256, &msg)) |gst| {
                            gem_found = true;
                            std.debug.print("{s}: Ruby gems {s}\n", .{ r.name, @tagName(gst) });
                        } else |gerr2| {
                            if (!std.mem.eql(u8, msg, gemdeps.no_lockfile)) {
                                failed = true;
                                std.debug.print("{s}: {s}\n", .{ r.name, if (msg.len > 0) msg else @errorName(gerr2) });
                            }
                        }
                    }
                    if (src == .tarball and src.tarball.unpack and contains(r.options, "pubdeps")) {
                        if (pubdeps.fetchPubDeps(arena, init.io, cache, src.tarball.sha256, &msg)) |pst| {
                            pub_found = true;
                            std.debug.print("{s}: Dart packages {s}\n", .{ r.name, @tagName(pst) });
                        } else |perr| {
                            if (!std.mem.eql(u8, msg, pubdeps.no_lockfile)) {
                                failed = true;
                                std.debug.print("{s}: {s}\n", .{ r.name, if (msg.len > 0) msg else @errorName(perr) });
                            }
                        }
                    }
                    // every unpacked tarball may carry lockfiles (a web client as a second source)
                    if (src == .tarball and src.tarball.unpack and contains(r.options, "npmdeps")) {
                        if (npmdeps.fetchNpmDeps(arena, init.io, cache, src.tarball.sha256, try npmdeps.recipeSkips(arena, r.options), &msg)) |nst| {
                            npm_found = true;
                            std.debug.print("{s}: npm packages {s}\n", .{ r.name, @tagName(nst) });
                        } else |nerr| {
                            if (!std.mem.eql(u8, msg, npmdeps.no_lockfile)) {
                                failed = true;
                                std.debug.print("{s}: {s}\n", .{ r.name, if (msg.len > 0) msg else @errorName(nerr) });
                            }
                        }
                    }
                    if (is_first and contains(r.options, "godeps")) {
                        if (fetch.fetchGoDeps(arena, init.io, cache, src.tarball.sha256, try std.fs.path.join(arena, &.{ try recipe.dirPath(arena, root, r.name), "patches" }), r.patches, &msg)) |gst| {
                            std.debug.print("{s}: Go modules {s}\n", .{ r.name, @tagName(gst) });
                        } else |gerr| {
                            failed = true;
                            std.debug.print("{s}: {s}\n", .{ r.name, if (msg.len > 0) msg else @errorName(gerr) });
                        }
                    }
                } else |err| {
                    failed = true;
                    std.debug.print("{s}: {s}\n", .{ r.name, if (msg.len > 0) msg else @errorName(err) });
                }
            }
            // a pubspec.lock the recipe keeps in its files/
            if (contains(r.options, "pubdeps")) {
                const pl = try std.fs.path.join(arena, &.{ try recipe.dirPath(arena, root, r.name), "files", "pubspec.lock" });
                if (std.Io.Dir.cwd().access(init.io, pl, .{})) |_| {
                    var pmsg: []const u8 = "";
                    if (pubdeps.fetchPubLockFile(arena, init.io, cache, pl, &pmsg)) |pst| {
                        pub_found = true;
                        std.debug.print("{s}: Dart packages (files/pubspec.lock) {s}\n", .{ r.name, @tagName(pst) });
                    } else |perr| {
                        failed = true;
                        std.debug.print("{s}: {s}\n", .{ r.name, if (pmsg.len > 0) pmsg else @errorName(perr) });
                    }
                } else |_| {}
            }
            // Haskell: the recipe's files/hackage.lock
            if (contains(r.options, "hackagedeps")) {
                const hl = try std.fs.path.join(arena, &.{ try recipe.dirPath(arena, root, r.name), "files", hackagedeps.lock_name });
                var hmsg: []const u8 = "";
                if (hackagedeps.fetchLock(arena, init.io, cache, hl, &hmsg)) |hst| {
                    std.debug.print("{s}: Haskell packages {s}\n", .{ r.name, @tagName(hst) });
                } else |herr| {
                    failed = true;
                    std.debug.print("{s}: {s}\n", .{ r.name, if (hmsg.len > 0) hmsg else @errorName(herr) });
                }
            }
            // Python: the recipe's files/python.lock
            if (contains(r.options, "pydeps")) {
                const pl = try std.fs.path.join(arena, &.{ try recipe.dirPath(arena, root, r.name), "files", pydeps.lock_name });
                var ymsg: []const u8 = "";
                if (pydeps.fetchLock(arena, init.io, cache, pl, &ymsg)) |yst| {
                    std.debug.print("{s}: Python packages {s}\n", .{ r.name, @tagName(yst) });
                } else |yerr| {
                    failed = true;
                    std.debug.print("{s}: {s}\n", .{ r.name, if (ymsg.len > 0) ymsg else @errorName(yerr) });
                }
            }
            if (contains(r.options, "pubdeps") and !pub_found and !failed) {
                failed = true;
                std.debug.print("{s}: {s} (in none of its sources)\n", .{ r.name, pubdeps.no_lockfile });
            }
            if (contains(r.options, "gemdeps") and !gem_found and !failed) {
                failed = true;
                std.debug.print("{s}: {s} (in none of its sources)\n", .{ r.name, gemdeps.no_lockfile });
            }
            // lockfiles the recipe keeps in its files/
            if (contains(r.options, "npmdeps")) {
                const fdir = try std.fs.path.join(arena, &.{ try recipe.dirPath(arena, root, r.name), "files" });
                for (try npmdeps.recipeLocks(arena, init.io, fdir)) |lp| {
                    var msg: []const u8 = "";
                    if (npmdeps.fetchNpmLockFile(arena, init.io, cache, lp, &msg)) |nst| {
                        npm_found = true;
                        std.debug.print("{s}: npm packages ({s}) {s}\n", .{ r.name, std.fs.path.basename(lp), @tagName(nst) });
                    } else |nerr| {
                        failed = true;
                        std.debug.print("{s}: {s}\n", .{ r.name, if (msg.len > 0) msg else @errorName(nerr) });
                    }
                }
            }
            if (contains(r.options, "npmdeps") and !npm_found and !failed) {
                failed = true;
                std.debug.print("{s}: {s} (in none of its sources)\n", .{ r.name, npmdeps.no_lockfile });
            }
        }
        for (rest) |n| if (t.find(n) == null) {
            failed = true;
            std.debug.print("{s}: not in the tree\n", .{n});
        };
        report(problems.items);
        if (failed or problems.items.len > 0) std.process.exit(1);
    } else if (std.mem.eql(u8, cmd, "enqueue")) {
        // Only a running pkg or world reads the queue: with none running, a queued name would be applied to some later, unrelated run.
        {
            const lock_dir = try std.fs.path.join(arena, &.{ root, "work" });
            std.Io.Dir.cwd().createDirPath(init.io, lock_dir) catch {};
            if (try fetch.tryExclusive(init.io, try std.fs.path.join(arena, &.{ lock_dir, "dkbuild.lock" }))) |free| {
                free.close(init.io);
                std.debug.print("error: no pkg or world is running in this tree; nothing was queued (build with `dkbuild pkg NAME...`)\n", .{});
                std.process.exit(1);
            }
        }
        queue.enqueue(arena, init.io, root, rest) catch |err| {
            std.debug.print("error: cannot queue: {s}\n", .{@errorName(err)});
            std.process.exit(1);
        };
        if (rest.len == 0) {
            std.debug.print("a new plan was asked for; a running pkg or world makes it when its running builds end\n", .{});
        } else std.debug.print("queued {d} package(s); a running pkg or world builds them next\n", .{rest.len});
    } else if (std.mem.eql(u8, cmd, "pkg") or std.mem.eql(u8, cmd, "world")) {
        const is_world = std.mem.eql(u8, cmd, "world");
        var opts: build.Options = .{
            .root = root,
            .jobs = std.Thread.getCpuCount() catch 1,
            .fast_work = init.environ_map.get("DKBUILD_FAST_WORK"),
        };
        if (init.environ_map.get("HOME")) |home|
            opts.key = try std.fs.path.join(arena, &.{ home, ".config", "dkbuild", "signing.rsa" });
        var names: std.ArrayList([]const u8) = .empty;
        var force = false;
        var keep_going = false;
        var queue_child = false; // `pkg` started by an interrupted run for its queue (flat hand-over, see below)
        var reuse_root = false;
        var dry_run = false;
        var color_mode: ?[]const u8 = null;
        var parallel: usize = 1;
        var k: usize = 0;
        while (k < rest.len) : (k += 1) {
            if (std.mem.eql(u8, rest[k], "-j") and k + 1 < rest.len) {
                k += 1;
                opts.jobs = std.fmt.parseInt(usize, rest[k], 10) catch return die(usage);
            } else if (std.mem.eql(u8, rest[k], "-P") and k + 1 < rest.len) {
                k += 1;
                parallel = std.fmt.parseInt(usize, rest[k], 10) catch return die(usage);
                if (parallel == 0) return die(usage);
            } else if (std.mem.eql(u8, rest[k], "--key") and k + 1 < rest.len) {
                k += 1;
                opts.key = rest[k];
            } else if (std.mem.eql(u8, rest[k], "--keep-root")) {
                opts.keep_root = true;
            } else if (std.mem.eql(u8, rest[k], "--reuse-root")) {
                reuse_root = true;
            } else if (std.mem.eql(u8, rest[k], "--keep-going")) {
                keep_going = true;
            } else if (std.mem.eql(u8, rest[k], "--no-check")) {
                opts.no_check = true;
            } else if (std.mem.eql(u8, rest[k], "--dry-run")) {
                dry_run = true;
                keep_going = true; // the plan lists what is wrong instead of stopping at the first
            } else if (std.mem.eql(u8, rest[k], "--stage2")) {
                opts.stage2 = true;
            } else if (std.mem.eql(u8, rest[k], "--twice")) {
                opts.twice = true;
            } else if (std.mem.eql(u8, rest[k], "--queue-child")) {
                queue_child = true;
            } else if (std.mem.eql(u8, rest[k], "--force")) {
                force = true;
            } else if (std.mem.startsWith(u8, rest[k], "--arch=")) {
                opts.arch = rest[k]["--arch=".len..];
            } else if (std.mem.startsWith(u8, rest[k], "--color=")) {
                color_mode = rest[k]["--color=".len..];
            } else try names.append(arena, rest[k]);
        }
        term.setup(init.io, color_mode, init.environ_map.get("NO_COLOR") != null);
        if (names.items.len == 0 and !is_world) return die(usage);
        if (names.items.len > 0 and is_world) return die(usage);
        if (reuse_root) {
            // One package, one pass: its kept tree is the whole point, and a second pass is a clean build by definition.
            if (is_world or names.items.len != 1 or opts.twice) {
                std.debug.print("error: --reuse-root takes exactly one package (`pkg --reuse-root NAME`), not world and not with --twice\n", .{});
                std.process.exit(2);
            }
            opts.reuse_pkg = names.items[0];
        }
        // Said before anything is locked, fetched or written.
        if (!recipe.known(opts.arch)) {
            std.debug.print("error: unknown architecture '{s}' (known: x86_64, aarch64, riscv64)\n", .{opts.arch});
            std.process.exit(2);
        }
        if (!std.mem.eql(u8, opts.arch, opts.host_arch)) {
            std.debug.print("error: building for {s} on {s}: cross builds are not implemented yet (SPEC.md 6.2)\n", .{ opts.arch, opts.host_arch });
            std.process.exit(1);
        }
        const tree_lock = try lockTree(arena, init.io, root);
        defer tree_lock.close(init.io);
        var t = try tree.loadFor(arena, init.io, root, opts.arch, &problems);
        t.allow_external = true;
        opts.tree = t;
        // `world` is every recipe in the tree; what is up to date is skipped below.
        if (is_world) for (t.recipes) |wr| try names.append(arena, wr.name);
        // `pkg` builds what the named packages need at run time too (an image of
        // `base` needs base's rundeps built, not only what base builds against).
        if (!is_world) {
            var k2: usize = 0;
            while (k2 < names.items.len) : (k2 += 1) {
                const pi = t.provider(names.items[k2]) orelse continue;
                const pr = t.recipes[pi];
                for ([_][]const []const u8{pr.rundeps}) |deps| for (deps) |d| {
                    const di = t.provider(d) orelse continue;
                    if (!contains(names.items, t.recipes[di].name)) try names.append(arena, t.recipes[di].name);
                };
                for (pr.subpackages) |sp| for (sp.depends) |d| {
                    const di = t.provider(d) orelse continue;
                    if (!contains(names.items, t.recipes[di].name)) try names.append(arena, t.recipes[di].name);
                };
            }
        }
        // ... and what goes into the build roots on the way (world has every recipe already).
        if (!is_world) try t.closeOverNeeds(arena, &names);
        const order = try t.order(arena, names.items, &problems);
        if (problems.items.len > 0) {
            report(problems.items);
            std.process.exit(1);
        }
        // Rebuild decisions (SPEC.md 7.2).
        const own = try arena.alloc(inputs.Hex, t.recipes.len);
        for (t.recipes, own) |r, *h| h.* = try inputs.ownHash(arena, init.io, root, r.name, opts.arch);
        // What can be settled before anything builds is settled here: a recipe
        // edited without a new release stops the run before any work is lost.
        // Whether a package whose recipe is unchanged needs rebuilding depends
        // on what its dependencies produce in this run; sched.zig decides that.
        const outputs = try arena.alloc(?inputs.Produced, t.recipes.len);
        @memset(outputs, null);
        var jobs: std.ArrayList(sched.Job) = .empty;
        var unbumped: std.ArrayList([]const u8) = .empty;
        var certain: usize = 0;
        for (t.recipes, 0..) |r, idx| {
            const rec_path = try std.fmt.allocPrint(arena, "{s}/repo/{s}/{s}.dkhash", .{ root, opts.arch, r.name });
            const rec_text = std.Io.Dir.cwd().readFileAlloc(init.io, rec_path, arena, .limited(1 << 16)) catch continue;
            if (try inputs.parse(arena, rec_text)) |rec| if (rec.output) |o| {
                outputs[idx] = .{ .output = o, .interface = rec.interface orelse o };
            };
        }
        for (order) |idx| {
            const r = t.recipes[idx];
            if (!recipe.supportsArch(r.archs, opts.arch)) {
                // world passes over it; a package asked for (or needed) by name cannot be left out silently
                if (is_world) continue;
                std.debug.print("error: {s}: its archs list does not include {s}\n", .{ r.name, opts.arch });
                std.process.exit(1);
            }
            const ver = try std.fmt.allocPrint(arena, "{s}-r{d}", .{ r.version, r.release });
            const rec_path = try std.fmt.allocPrint(arena, "{s}/repo/{s}/{s}.dkhash", .{ root, opts.arch, r.name });
            const pkg_path = try std.fmt.allocPrint(arena, "{s}/repo/{s}/{s}-{s}.apk", .{ root, opts.arch, r.name, ver });
            const rec_text = std.Io.Dir.cwd().readFileAlloc(init.io, rec_path, arena, .limited(1 << 16)) catch null;
            var rec = if (rec_text) |txt| try inputs.parse(arena, txt) else null;
            // A record of an older scheme that still matches is written back in today's: scheme 2 can only be checked
            // while the recipe's comments are as they were built, and this run holds the tree's lock.
            if (rec) |*known| if (try inputs.adopt(arena, init.io, root, r.name, opts.arch, own[idx], known)) {
                sched.replaceFile(arena, init.io, rec_path, try inputs.format(arena, known.*)) catch |err| {
                    std.debug.print("warning: cannot write {s}: {s}\n", .{ rec_path, @errorName(err) });
                };
            };
            const exists = if (std.Io.Dir.cwd().access(init.io, pkg_path, .{})) |_| true else |_| false;
            var job: sched.Job = .{
                .idx = idx,
                .id = try std.fmt.allocPrint(arena, "{s}-{s}", .{ r.name, ver }),
                .rec_path = rec_path,
                .version = ver,
                .own = own[idx],
                .certain = true,
                .script = try build.scriptHash(arena, init.io, r, opts),
            };
            if (force or rec == null or !exists or !std.mem.eql(u8, rec.?.version, ver) or rec.?.output == null) {
                // never built, a new version or release, --force, or a record
                // from before outputs were recorded: built at this release,
                // with nothing to compare against and no reason to bump it
            } else if (!std.mem.eql(u8, &rec.?.inputs, &own[idx])) {
                std.debug.print("error: {s}: its recipe, patches or files changed but the release is still r{d}; bump `release` (or use --force)\n", .{ r.name, r.release });
                if (!keep_going) std.process.exit(1);
                // --keep-going: the rest of the tree still builds; this one is
                // reported with the failures (its old package stays in repo/).
                try unbumped.append(arena, r.name);
                continue;
            } else {
                job.certain = false;
                job.old_root = rec.?.deps;
                // A record from before scripts were recorded is taken as current.
                if (rec.?.script) |old| job.script_changed = !std.mem.eql(u8, &old, &job.script);
            }
            if (job.certain) certain += 1;
            try jobs.append(arena, job);
        }
        if (parallel > 1 and certain > 0)
            std.debug.print("{d} package(s) to build, others when what they build against changed; up to {d} at a time\n", .{ certain, parallel });
        if (dry_run) {
            const rc = try dryRunPlan(arena, init.io, root, opts.arch, t, jobs.items, unbumped.items, if (is_world) "world" else "pkg");
            if (rc != 0) std.process.exit(rc);
            return;
        }
        const res = try sched.run(arena, init.io, t, jobs.items, outputs, opts, parallel, keep_going, is_world);
        const failed_names = res.failed;
        const skipped_names = res.skipped;
        writeRunSummary(arena, init.io, root, opts.arch, t, if (is_world) "world" else "pkg", jobs.items, failed_names, unbumped.items, skipped_names);
        if (res.interrupted) {
            // Something was queued. A run that is itself a queue child does not start another level: it ends with 75 and leaves the
            // queue files where they are, and the top run (below) builds old and new names together in ONE child. Before 2026-12-17 every
            // enqueue during a queue build added a nested child, and each level re-planned on the way back up.
            if (queue_child) {
                if (failed_names.len > 0 and !keep_going) std.process.exit(1);
                std.process.exit(75);
            }
            // Build the queued names first, then start this command again, which makes a new plan from the recipes as they are now
            // (what is built is seen as up to date). The children take the tree lock, so it is released first; this process only waits.
            var queued: []const []const u8 = try queue.take(arena, init.io, try queue.dirPath(arena, root));
            tree_lock.close(init.io);
            var again: std.ArrayList([]const u8) = .empty;
            for (args) |a| try again.append(arena, a);
            const had_queue = queued.len > 0;
            while (queued.len > 0) {
                var argv: std.ArrayList([]const u8) = .empty;
                try argv.append(arena, args[0]);
                if (!std.mem.eql(u8, root, ".")) try argv.appendSlice(arena, &.{ "--tree", root });
                try argv.appendSlice(arena, &.{ "pkg", "--queue-child", "-j", try std.fmt.allocPrint(arena, "{d}", .{opts.jobs}), "-P", try std.fmt.allocPrint(arena, "{d}", .{parallel}) });
                if (opts.key.len > 0) try argv.appendSlice(arena, &.{ "--key", opts.key });
                if (keep_going) try argv.append(arena, "--keep-going");
                if (opts.no_check) try argv.append(arena, "--no-check");
                if (opts.twice) try argv.append(arena, "--twice");
                if (opts.stage2) try argv.append(arena, "--stage2");
                if (!std.mem.eql(u8, opts.arch, build.native_arch)) try argv.append(arena, try std.fmt.allocPrint(arena, "--arch={s}", .{opts.arch}));
                if (color_mode) |c| try argv.append(arena, try std.fmt.allocPrint(arena, "--color={s}", .{c}));
                try argv.appendSlice(arena, queued);
                term.print("==> queued: {s}\n", .{try std.mem.join(arena, " ", queued)});
                const queued_rc = runChild(init.io, argv.items);
                if (queued_rc == 75) {
                    // More was queued while it built: the same child again with the old and the new names (what is built is up to date).
                    const more = try queue.take(arena, init.io, try queue.dirPath(arena, root));
                    var merged: std.ArrayList([]const u8) = .empty;
                    for (queued) |n| try merged.append(arena, n);
                    for (more) |n| if (!contains(merged.items, n)) try merged.append(arena, n);
                    queued = merged.items;
                    continue;
                }
                if (queued_rc != 0 and !keep_going) std.process.exit(queued_rc);
                break;
            }
            if (!had_queue) term.print("==> a new plan was asked for\n", .{});
            // A failure before the interruption still stops a run without --keep-going, as it would have without the queue.
            if (failed_names.len > 0 and !keep_going) std.process.exit(1);
            term.print("==> starting again with a new plan\n", .{});
            // The process image is replaced, not waited for: a child that waited made one more `world` level per queue hand-over (six
            // nested worlds by 2026-12-17 16:20). If the exec fails, run it as a child as before.
            const exec_err = std.process.replace(init.io, .{ .argv = again.items });
            std.debug.print("error: cannot replace this process with {s}: {s}; running it as a child\n", .{ again.items[0], @errorName(exec_err) });
            std.process.exit(runChild(init.io, again.items));
        }
        // What the builds took from the base image (dependencies no recipe
        // provides; stage 1 does not check them, SPEC.md 7.3): once, not per build.
        {
            var base_names: std.ArrayList([]const u8) = .empty;
            for (jobs.items) |jb| {
                const jr = t.recipes[jb.idx];
                for ([_][]const []const u8{ jr.hostdeps, jr.builddeps }) |deps| for (deps) |d| {
                    if (t.provider(d) == null and !contains(base_names.items, d)) try base_names.append(arena, d);
                };
            }
            if (base_names.items.len > 0) {
                std.mem.sort([]const u8, base_names.items, {}, struct {
                    fn lt(_: void, a: []const u8, b: []const u8) bool {
                        return std.mem.order(u8, a, b) == .lt;
                    }
                }.lt);
                term.print("note: taken from the base image (no recipe provides them): {s}\n", .{try std.mem.join(arena, " ", base_names.items)});
            }
        }
        if (failed_names.len > 0 and !keep_going) std.process.exit(1);
        if (failed_names.len > 0 or skipped_names.len > 0 or unbumped.items.len > 0) {
            term.print("\n{d} failed:", .{failed_names.len});
            for (failed_names) |n| term.print(" {s}", .{n});
            if (unbumped.items.len > 0) {
                term.print("\n{d} changed without a release bump (not built):", .{unbumped.items.len});
                for (unbumped.items) |n| term.print(" {s}", .{n});
            }
            term.print("\n{d} skipped:", .{skipped_names.len});
            for (skipped_names) |n| term.print(" {s}", .{n});
            term.print("\nsummary: logs/{s}/last-run.txt\n", .{opts.arch});
            std.process.exit(1);
        }
        term.print("summary: logs/{s}/last-run.txt\n", .{opts.arch});
    } else if (std.mem.eql(u8, cmd, "outdated")) {
        // Recipes whose recipe, patches or files changed since they were built,
        // at the same version-release: world would refuse them (SPEC.md 7.2).
        // Builds nothing; --bump raises `release` in each package.toml.
        var bump = false;
        var arch: []const u8 = build.native_arch;
        for (rest) |a| {
            if (std.mem.eql(u8, a, "--bump")) {
                bump = true;
            } else if (std.mem.startsWith(u8, a, "--arch=") and recipe.known(a["--arch=".len..])) {
                arch = a["--arch=".len..];
            } else return die(usage);
        }
        problems.clearRetainingCapacity();
        const t = try tree.loadFor(arena, init.io, root, arch, &problems);
        var n: usize = 0;
        for (t.recipes) |r| {
            const ver = try std.fmt.allocPrint(arena, "{s}-r{d}", .{ r.version, r.release });
            const rec_path = try std.fmt.allocPrint(arena, "{s}/repo/{s}/{s}.dkhash", .{ root, arch, r.name });
            const txt = std.Io.Dir.cwd().readFileAlloc(init.io, rec_path, arena, .limited(1 << 16)) catch continue;
            var rec = (try inputs.parse(arena, txt)) orelse continue;
            if (!std.mem.eql(u8, rec.version, ver) or rec.output == null) continue;
            const own = try inputs.ownHash(arena, init.io, root, r.name, arch);
            _ = try inputs.adopt(arena, init.io, root, r.name, arch, own, &rec);
            if (std.mem.eql(u8, &rec.inputs, &own)) continue;
            n += 1;
            if (!bump) {
                std.debug.print("{s}: changed at r{d}\n", .{ r.name, r.release });
                continue;
            }
            const path = try std.fmt.allocPrint(arena, "{s}/package.toml", .{try recipe.dirPath(arena, root, r.name)});
            sched.setRelease(arena, init.io, path, r.release - r.release_extra, r.release - r.release_extra + 1) catch |err| {
                std.debug.print("{s}: changed at r{d}, but its release line could not be changed ({s}); bump it by hand\n", .{ r.name, r.release, @errorName(err) });
                continue;
            };
            std.debug.print("{s}: r{d} -> r{d}\n", .{ r.name, r.release, r.release + 1 });
        }
        if (n == 0) std.debug.print("nothing changed without a release bump\n", .{});
    } else if (std.mem.eql(u8, cmd, "image")) {
        var verbose = false;
        var dated = false;
        var fetch_only = false;
        var chroot = false;
        var test_root = false;
        var tag: []const u8 = "";
        var file: ?[]const u8 = null;
        var ai: usize = 0;
        while (ai < rest.len) : (ai += 1) {
            const a = rest[ai];
            if (std.mem.eql(u8, a, "-v") or std.mem.eql(u8, a, "--verbose")) {
                verbose = true;
            } else if (std.mem.eql(u8, a, "--date")) {
                dated = true;
            } else if (std.mem.eql(u8, a, "--fetch")) {
                fetch_only = true;
            } else if (std.mem.eql(u8, a, "--chroot")) {
                chroot = true;
            } else if (std.mem.eql(u8, a, "--test")) {
                test_root = true;
            } else if (std.mem.eql(u8, a, "--tag") or std.mem.startsWith(u8, a, "--tag=")) {
                const v = if (a.len > 5) a[6..] else blk: {
                    ai += 1;
                    break :blk if (ai < rest.len) rest[ai] else "";
                };
                if (v.len == 0 or v.len > 40) return die("--tag needs a word of 1 to 40 characters: letters, digits and - _ . +");
                for (v) |c| switch (c) {
                    'a'...'z', 'A'...'Z', '0'...'9', '-', '_', '.', '+' => {},
                    else => return die("--tag: only letters, digits and - _ . + (the tag is part of a file name)"),
                };
                tag = v;
            } else if (file == null and !std.mem.startsWith(u8, a, "-")) {
                file = a;
            } else return die(usage);
        }
        const image_file = file orelse return die(usage);
        const text = std.Io.Dir.cwd().readFileAlloc(init.io, image_file, arena, .limited(1 << 20)) catch |err| {
            std.debug.print("{s}: {s}\n", .{ image_file, @errorName(err) });
            std.process.exit(1);
        };
        var diag: imagefile.Diagnostic = .{};
        const img = imagefile.parse(arena, text, &diag) catch |err| switch (err) {
            error.InvalidImage => {
                std.debug.print("{s}: {s}\n", .{ image_file, diag.message });
                std.process.exit(1);
            },
            else => return err,
        };
        const image_opts: imagefile.Options = .{
            .root = root,
            .verbose = verbose,
            .dated = dated or tag.len > 0,
            .tag = tag,
            .image_dir = std.fs.path.dirname(image_file) orelse ".",
            .chroot = chroot,
            .test_root = test_root,
            .term = init.environ_map.get("TERM") orelse "",
        };
        if (fetch_only) {
            // downloading is its own step, as `dkbuild fetch` is for sources: making the image never uses the network
            if (chroot or test_root or dated or tag.len > 0) {
                std.debug.print("error: --fetch only downloads; make the image with a second run (with --chroot, --test, --date or --tag)\n", .{});
                std.process.exit(2);
            }
            imagefile.fetch(arena, init.io, img, image_opts) catch |err| switch (err) {
                error.OutOfMemory => return err,
                else => std.process.exit(1),
            };
            return;
        }
        if (chroot and !((std.Io.File.stdin().isTty(init.io) catch false) and (std.Io.File.stderr().isTty(init.io) catch false))) {
            std.debug.print("error: --chroot opens a shell: run it on a terminal\n", .{});
            std.process.exit(2);
        }
        imagefile.build(arena, init.io, img, image_opts) catch |err| switch (err) {
            error.OutOfMemory => return err,
            else => std.process.exit(1),
        };
    } else if (std.mem.eql(u8, cmd, "discs")) {
        var media: ?[]const u8 = null;
        var file: ?[]const u8 = null;
        var key: ?[]const u8 = null;
        var k: usize = 0;
        while (k < rest.len) : (k += 1) {
            if (std.mem.eql(u8, rest[k], "--media") and k + 1 < rest.len) {
                k += 1;
                media = rest[k];
            } else if (std.mem.eql(u8, rest[k], "--key") and k + 1 < rest.len) {
                k += 1;
                key = rest[k];
            } else if (file == null and rest[k].len > 0 and rest[k][0] != '-') {
                file = rest[k];
            } else return die(usage);
        }
        const path = file orelse return die(usage);
        const text = std.Io.Dir.cwd().readFileAlloc(init.io, path, arena, .limited(1 << 20)) catch |err| {
            std.debug.print("{s}: {s}\n", .{ path, @errorName(err) });
            std.process.exit(1);
        };
        var diag: discs.Diagnostic = .{};
        var set = discs.parse(arena, text, &diag) catch |err| switch (err) {
            error.InvalidSet => {
                std.debug.print("{s}: {s}\n", .{ path, diag.message });
                std.process.exit(1);
            },
            else => return err,
        };
        if (media) |m| {
            set.media = m;
            discs.check(arena, &diag, set) catch {
                std.debug.print("--media: {s}\n", .{diag.message});
                std.process.exit(1);
            };
        }
        var t = try tree.load(arena, init.io, root, &problems);
        t.allow_external = true;
        var dopts: discs.Options = .{ .root = root };
        if (init.environ_map.get("HOME")) |home|
            dopts.key = try std.fs.path.join(arena, &.{ home, ".config", "dkbuild", "signing.rsa" });
        if (key) |given| {
            // a key that was asked for must be there: without this a mistyped
            // path would make an unsigned source set
            _ = std.Io.Dir.cwd().statFile(init.io, given, .{}) catch |err| {
                std.debug.print("--key {s}: {s}\n", .{ given, @errorName(err) });
                std.process.exit(1);
            };
            // the usual key stays guarded: it must not go on a disc either
            dopts.other_key = dopts.key;
            dopts.key = given;
        }
        discs.make(arena, init.io, t, set, dopts) catch |err| switch (err) {
            error.OutOfMemory => return err,
            else => std.process.exit(1),
        };
    } else if (std.mem.eql(u8, cmd, "catalog")) {
        var opts: build.Options = .{ .root = root };
        if (init.environ_map.get("HOME")) |home|
            opts.key = try std.fs.path.join(arena, &.{ home, ".config", "dkbuild", "signing.rsa" });
        var rebuild = false;
        var k: usize = 0;
        while (k < rest.len) : (k += 1) {
            if (std.mem.eql(u8, rest[k], "--rebuild")) {
                rebuild = true;
            } else if (std.mem.eql(u8, rest[k], "--key") and k + 1 < rest.len) {
                k += 1;
                opts.key = rest[k];
            } else return die(usage);
        }
        build.catalogCmd(arena, init.io, opts, rebuild) catch |err| switch (err) {
            error.OutOfMemory => return err,
            else => std.process.exit(1),
        };
    } else if (std.mem.eql(u8, cmd, "prune")) {
        var opts: build.Options = .{ .root = root };
        if (init.environ_map.get("HOME")) |home|
            opts.key = try std.fs.path.join(arena, &.{ home, ".config", "dkbuild", "signing.rsa" });
        var dry_run = false;
        var k: usize = 0;
        while (k < rest.len) : (k += 1) {
            if (std.mem.eql(u8, rest[k], "--dry-run")) {
                dry_run = true;
            } else if (std.mem.eql(u8, rest[k], "--key") and k + 1 < rest.len) {
                k += 1;
                opts.key = rest[k];
            } else return die(usage);
        }
        var t = try tree.load(arena, init.io, root, &problems);
        // A recipe that does not load is missing from the tree: its vendored dependencies would count as unused
        // and be deleted, and they may not be downloadable again.
        if (problems.items.len > 0) {
            report(problems.items);
            std.debug.print("prune: nothing removed; fix these first (dkbuild check)\n", .{});
            std.process.exit(1);
        }
        t.allow_external = true;
        opts.tree = t;
        const tree_lock = try lockTree(arena, init.io, root);
        defer tree_lock.close(init.io);
        // nor while anything is being fetched into the cache prune cleans
        const locks_dir = try std.fs.path.join(arena, &.{ root, "cache", "locks" });
        std.Io.Dir.cwd().createDirPath(init.io, locks_dir) catch {};
        const fetch_lock = try fetch.tryExclusive(init.io, try std.fs.path.join(arena, &.{ locks_dir, "prune.lock" })) orelse {
            std.debug.print("prune: a dkbuild fetch is running; try again when it is done\n", .{});
            std.process.exit(1);
        };
        defer fetch_lock.close(init.io);
        build.prune(arena, init.io, opts, dry_run) catch |err| switch (err) {
            error.OutOfMemory => return err,
            else => std.process.exit(1),
        };
    } else if (std.mem.eql(u8, cmd, "hackage-lock") or std.mem.eql(u8, cmd, "python-lock") or std.mem.eql(u8, cmd, "yarn-lock")) {
        // src/scripts/hackage-lock.py, src/scripts/python-lock.py (embedded): download into
        // cache/hackage/ or cache/python/ and write the lock.
        if (rest.len == 0) return die(usage);
        const kind = cmd[0 .. cmd.len - "-lock".len];
        const data = if (std.mem.eql(u8, kind, "hackage")) @embedFile("scripts/hackage-lock.py") else if (std.mem.eql(u8, kind, "python")) @embedFile("scripts/python-lock.py") else @embedFile("scripts/yarn-lock.py");
        const dir = try std.fs.path.join(arena, &.{ root, "work", kind });
        try std.Io.Dir.cwd().createDirPath(init.io, dir);
        const script = try std.fs.path.join(arena, &.{ dir, try std.fmt.allocPrint(arena, "{s}.py", .{cmd}) });
        try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = script, .data = data });
        var argv: std.ArrayList([]const u8) = .empty;
        try argv.appendSlice(arena, &.{ "python3", "-I", script });
        // the store writers take the cache directory first
        if (!std.mem.eql(u8, kind, "yarn")) try argv.append(arena, try std.fs.path.join(arena, &.{ root, "cache" }));
        try argv.appendSlice(arena, rest);
        var child = std.process.spawn(init.io, .{ .argv = argv.items }) catch |err| {
            std.debug.print("{s}: cannot run python3: {s}\n", .{ cmd, @errorName(err) });
            std.process.exit(1);
        };
        const res = child.wait(init.io) catch std.process.exit(1);
        switch (res) {
            .exited => |c| if (c != 0) std.process.exit(c),
            else => std.process.exit(1),
        }
    } else if (std.mem.eql(u8, cmd, "licenses")) {
        // Python (src/scripts/licenses.py, embedded), like `upstream`: reads the recipes with tomllib; no network.
        const dir = try std.fs.path.join(arena, &.{ root, "work", "licenses" });
        try std.Io.Dir.cwd().createDirPath(init.io, dir);
        const script = try std.fs.path.join(arena, &.{ dir, "licenses.py" });
        try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = script, .data = @embedFile("scripts/licenses.py") });
        var argv: std.ArrayList([]const u8) = .empty;
        try argv.appendSlice(arena, &.{ "python3", "-I", script, root });
        for (rest) |a| try argv.append(arena, a);
        var child = std.process.spawn(init.io, .{ .argv = argv.items }) catch |err| {
            std.debug.print("licenses: cannot run python3: {s}\n", .{@errorName(err)});
            std.process.exit(1);
        };
        const res = child.wait(init.io) catch std.process.exit(1);
        switch (res) {
            .exited => |c| if (c != 0) std.process.exit(c),
            else => std.process.exit(1),
        }
    } else if (std.mem.eql(u8, cmd, "upstream")) {
        // The checker is Python (src/scripts/upstream.py, embedded): it reads the
        // recipes with tomllib and asks each source's host for its releases.
        const dir = try std.fs.path.join(arena, &.{ root, "work", "upstream" });
        try std.Io.Dir.cwd().createDirPath(init.io, dir);
        const script = try std.fs.path.join(arena, &.{ dir, "upstream.py" });
        try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = script, .data = @embedFile("scripts/upstream.py") });
        var argv: std.ArrayList([]const u8) = .empty;
        try argv.appendSlice(arena, &.{ "python3", "-I", script, root });
        for (rest) |a| {
            if (std.mem.startsWith(u8, a, "-") and !std.mem.eql(u8, a, "--all") and !std.mem.eql(u8, a, "--refresh") and !std.mem.eql(u8, a, "--notify")) return die(usage);
            try argv.append(arena, a);
        }
        var child = std.process.spawn(init.io, .{ .argv = argv.items }) catch |err| {
            std.debug.print("upstream: cannot run python3: {s}\n", .{@errorName(err)});
            std.process.exit(1);
        };
        const res = child.wait(init.io) catch std.process.exit(1);
        switch (res) {
            .exited => |c| if (c != 0) std.process.exit(c),
            else => std.process.exit(1),
        }
    } else if (std.mem.eql(u8, cmd, "graph")) {
        if (rest.len == 0) return die(usage);
        const t = try tree.load(arena, init.io, root, &problems);
        const order = try t.order(arena, rest, &problems);
        if (problems.items.len > 0) {
            report(problems.items);
            std.process.exit(1);
        }
        for (order) |idx| {
            const r = t.recipes[idx];
            std.debug.print("{s}-{s}-r{d}\n", .{ r.name, r.version, r.release });
        }
    } else if (std.mem.eql(u8, cmd, "import-cbuild")) {
        var out_dir: []const u8 = try std.fs.path.join(arena, &.{ root, "imported" });
        var inputs_list: std.ArrayList([]const u8) = .empty;
        var overwrite = false;
        var k: usize = 0;
        var paths_only = false;
        // every argument is read before anything is converted: a mistyped --out must not become the default one
        while (k < rest.len) : (k += 1) {
            if (paths_only or !std.mem.startsWith(u8, rest[k], "-")) {
                try inputs_list.append(arena, rest[k]);
            } else if (std.mem.eql(u8, rest[k], "--")) {
                paths_only = true;
            } else if (std.mem.eql(u8, rest[k], "--force")) {
                overwrite = true;
            } else if (std.mem.eql(u8, rest[k], "--out") and k + 1 < rest.len and !std.mem.startsWith(u8, rest[k + 1], "-")) {
                k += 1;
                out_dir = rest[k];
            } else if (std.mem.startsWith(u8, rest[k], "--out=") and rest[k].len > "--out=".len) {
                out_dir = rest[k]["--out=".len..];
            } else return die(usage);
        }
        if (inputs_list.items.len == 0) return die(usage);
        var failed = false;
        for (inputs_list.items) |path| {
            const res = cbuild.importPath(arena, init.io, path, out_dir, overwrite) catch |err| {
                std.debug.print("{s}: {s}\n", .{ path, switch (err) {
                    error.BadPackageName => "its pkgname is not a usable package name (or could not be read); nothing written",
                    error.DraftExists => "a draft for this package is there already; not overwritten (--force replaces it)",
                    else => @errorName(err),
                } });
                failed = true;
                continue;
            };
            cbuild.printResult(res);
        }
        if (failed) std.process.exit(1);
    } else if (std.mem.eql(u8, cmd, "doctor")) {
        const ok = try doctor.run(arena, init.io, root, init.environ_map.get("PATH") orelse "/usr/bin:/bin", init.environ_map.get("HOME"));
        if (!ok) std.process.exit(1);
    } else if (std.mem.eql(u8, cmd, "bootstrap-root")) {
        var force = false;
        var dest: ?[]const u8 = null;
        var image: ?[]const u8 = null;
        var k: usize = 0;
        while (k < rest.len) : (k += 1) {
            if (std.mem.eql(u8, rest[k], "--force")) {
                force = true;
            } else if (std.mem.eql(u8, rest[k], "--dest") and k + 1 < rest.len) {
                k += 1;
                dest = rest[k];
            } else if (image == null) {
                image = rest[k];
            } else return die(usage);
        }
        const img = image orelse return die(usage);
        const where = dest orelse try std.fs.path.join(arena, &.{ root, "rootfs", "dkrescue" });
        const work = try std.fs.path.join(arena, &.{ root, "work" });
        bootstrap.bootstrapRoot(arena, init.io, img, where, .{ .work_dir = work, .force = force }) catch |err| switch (err) {
            error.OutOfMemory => return err,
            else => std.process.exit(1),
        };
    } else return die(usage);
}

fn die(msg: []const u8) noreturn {
    std.debug.print("{s}", .{if (cur_cmd.len > 0) help.forCommand(cur_cmd) orelse msg else msg});
    std.process.exit(2);
}

fn report(ps: []const tree.Problem) void {
    for (ps) |p| std.debug.print("{s}: {s}\n", .{ p.where, p.message });
}

fn hasProblem(ps: []const tree.Problem, where: []const u8) bool {
    for (ps) |p| if (std.mem.eql(u8, p.where, where)) return true;
    return false;
}

fn contains(hay: []const []const u8, needle: []const u8) bool {
    for (hay) |h| if (std.mem.eql(u8, h, needle)) return true;
    return false;
}

test {
    _ = @import("cfg.zig");
    _ = @import("recipe.zig");
    _ = @import("profile.zig");
    _ = @import("macro.zig");
    _ = @import("tree.zig");
    _ = @import("bootstrap.zig");
    _ = @import("queue.zig");
    _ = @import("sandbox.zig");
    _ = @import("doctor.zig");
    _ = @import("catalog.zig");
    _ = @import("cbuild.zig");
    _ = @import("maven.zig");
    _ = @import("fetch.zig");
    _ = @import("npmdeps.zig");
    _ = @import("gemdeps.zig");
    _ = @import("pubdeps.zig");
    _ = @import("hackagedeps.zig");
    _ = @import("pydeps.zig");
    _ = @import("build.zig");
    _ = @import("split.zig");
    _ = @import("scan.zig");
    _ = @import("inputs.zig");
    _ = @import("sched.zig");
    _ = @import("status.zig");
    _ = @import("image.zig");
    _ = @import("discs.zig");
    _ = @import("repocheck.zig");
}

/// After `pkg` or `world`: logs/<arch>/last-run.txt, and a dated copy in
/// logs/<arch>/runs/, listing what failed (with each build log), what was not
/// built because its recipe changed without a release bump, and what was
/// skipped because something it needs failed. Read it instead of scrolling.
fn writeRunSummary(arena: std.mem.Allocator, io: std.Io, root: []const u8, arch: []const u8, t: tree.Tree, what: []const u8, jobs: []const sched.Job, failed: []const []const u8, unbumped: []const []const u8, skipped: []const []const u8) void {
    var b: std.ArrayList(u8) = .empty;
    const stamp = blk: {
        const res = std.process.run(arena, io, .{ .argv = &.{ "date", "+%F %T" } }) catch break :blk "?";
        break :blk std.mem.trim(u8, res.stdout, "\n ");
    };
    const w = struct {
        fn line(a: std.mem.Allocator, list: *std.ArrayList(u8), comptime fmt: []const u8, args: anytype) void {
            const text = std.fmt.allocPrint(a, fmt, args) catch return;
            list.appendSlice(a, text) catch {};
        }
    };
    w.line(arena, &b, "dkbuild {s} ({s}), finished {s}\n", .{ what, arch, stamp });
    w.line(arena, &b, "{d} package(s) considered; {d} failed, {d} changed without a release bump, {d} skipped\n\n", .{ jobs.len, failed.len, unbumped.len, skipped.len });
    w.line(arena, &b, "failed ({d}):\n", .{failed.len});
    for (failed) |n| {
        // the log is named for the release the build started as (a failed bumped rebuild's tree copy says the next)
        const id: ?[]const u8 = for (jobs) |j| {
            if (std.mem.eql(u8, t.recipes[j.idx].name, n)) break j.id;
        } else null;
        if (id) |i| w.line(arena, &b, "  {s}  logs/{s}/{s}.log\n", .{ n, arch, i }) else w.line(arena, &b, "  {s}\n", .{n});
    }
    w.line(arena, &b, "\nchanged without a release bump, not built ({d}):\n", .{unbumped.len});
    for (unbumped) |n| w.line(arena, &b, "  {s}\n", .{n});
    w.line(arena, &b, "\nskipped, something they need failed ({d}):\n", .{skipped.len});
    for (skipped) |n| w.line(arena, &b, "  {s}\n", .{n});
    const dir = std.fs.path.join(arena, &.{ root, "logs", arch, "runs" }) catch return;
    std.Io.Dir.cwd().createDirPath(io, dir) catch {};
    const last = std.fs.path.join(arena, &.{ root, "logs", arch, "last-run.txt" }) catch return;
    std.Io.Dir.cwd().writeFile(io, .{ .sub_path = last, .data = b.items }) catch {};
    var name = std.ArrayList(u8).empty;
    for (stamp) |c| name.append(arena, if (c == ' ' or c == ':') '-' else c) catch {};
    const dated = std.fmt.allocPrint(arena, "{s}/{s}-{s}.txt", .{ dir, name.items, what }) catch return;
    std.Io.Dir.cwd().writeFile(io, .{ .sub_path = dated, .data = b.items }) catch {};
}

/// True when a TOML text sets a top-level `kind` key (disc sets do; images don't).
fn hasKindKey(text: []const u8) bool {
    var it = std.mem.splitScalar(u8, text, '\n');
    while (it.next()) |line| {
        if (std.mem.startsWith(u8, line, "[")) return false; // top-level keys come before the first table
        if (!std.mem.startsWith(u8, line, "kind")) continue;
        const r = std.mem.trimStart(u8, line["kind".len..], " \t");
        if (r.len > 0 and r[0] == '=') return true;
    }
    return false;
}

/// True when the path's directory is named `images` (images/x.toml, ../images/x.toml), not any path that merely contains "images/".
fn inImagesDir(path: []const u8) bool {
    const dir = std.fs.path.dirname(path) orelse return false;
    return std.mem.eql(u8, std.fs.path.basename(dir), "images");
}
