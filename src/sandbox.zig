//! The build sandbox (SPEC.md 7.1), written against the Linux system calls
//! directly: no bubblewrap, no util-linux, no PATH lookups.
//!
//! A sandboxed command sees:
//!   - a root that is an overlay: `lower` (read-only, e.g. the DKRescue root)
//!     under a writable `upper` directory. Whatever the command writes lands in
//!     `upper`; `lower` is never touched, so one unpacked root serves every build.
//!   - its own user (the caller is uid 0 inside, nothing outside), mount, PID,
//!     UTS, IPC and, unless asked otherwise, network namespaces. No network
//!     means only the loopback interface (brought up: 127.0.0.1 works).
//!   - /proc for its own PID namespace, a small tmpfs /dev (null, zero, full,
//!     random, urandom, tty), and tmpfs /tmp and /run.
//!   - the directories it was given with `binds`, and nothing else of the host.
//!     The command runs one user namespace further in than the one that made the
//!     mounts, so it cannot make a read-only one writable (`lockMounts`).
//!
//! The work is done by a re-executed copy of this program (`sandbox-child`),
//! because it must `fork` after `unshare`, and the main program may have
//! threads. When the parent dies the sandbox is killed (PR_SET_PDEATHSIG), and
//! the PID namespace takes every process in it along when its first one ends.

const std = @import("std");
const linux = std.os.linux;
const Allocator = std.mem.Allocator;

pub const Bind = struct {
    /// Absolute path on the host (a directory or a file).
    src: []const u8,
    /// Absolute path inside the sandbox.
    dst: []const u8,
    read_only: bool = false,
};

pub const Spec = struct {
    /// Absolute paths. `upper` and `work` must be empty directories on the same
    /// file system; `merged` is a directory used as the mount point. None of
    /// the four may contain ',' or ':' (they go into the overlay's options).
    lower: []const u8,
    upper: []const u8,
    work: []const u8,
    merged: []const u8,
    binds: []const Bind = &.{},
    net: bool = false,
    cwd: []const u8 = "/",
    /// `NAME=value` entries. Nothing else is inherited from the host.
    env: []const []const u8 = &.{},
    /// argv[0] is an absolute path inside the sandbox.
    argv: []const []const u8,
    /// Map a whole range of ids, not just root: uid/gid 1.. inside become the
    /// caller's sub-ids (/etc/subuid, /etc/subgid) outside, so files can be
    /// owned by other users (an image's /home/<user>). See `subIds`.
    ids: ?Ids = null,
    /// Also copy the command's standard output to dkbuild's stderr as it
    /// arrives (`dkbuild image --verbose`). Its stderr then goes straight to
    /// the terminal and not into the log: a script that wants both in the log
    /// sends its stderr to stdout (`exec 2>&1`).
    echo: bool = false,
    /// Run the command with this directory (a path inside the sandbox, normally a bind such as `/target`) as its
    /// root, with its own /proc, the sandbox's /dev, and empty /tmp and /run mounted over it: an image's root as a
    /// system to run commands in (`customize`, `dkbuild image --chroot`). The mounts lie over the directory and
    /// leave nothing in it.
    chroot: []const u8 = "",
    /// The command reads and writes the terminal (stdin, stdout and stderr are dkbuild's) and nothing goes to the
    /// log: an interactive shell. Ctrl-C reaches the command, not dkbuild: dkbuild and the sandbox's own processes
    /// ignore SIGINT and SIGQUIT while it runs, and the command keeps dkbuild's session and terminal.
    interactive: bool = false,
};

/// The caller's sub-id ranges and the setuid helpers that map them.
pub const Ids = struct {
    newuidmap: []const u8,
    newgidmap: []const u8,
    uid_start: u32,
    uid_count: u32,
    gid_start: u32,
    gid_count: u32,
};

/// Finds the calling user's sub-id ranges and newuidmap/newgidmap, or null
/// when either is missing (then only root can be mapped).
/// The root `dkbuild image` and `dkbuild discs` run their scripts in: `rootfs/image-tools` when the tree has one (made from images/image-tools.toml: it has
/// useradd, mksquashfs and xorriso, which the build root lacks), otherwise the build root `rootfs/dkrescue`. One tree can then build packages and make images.
pub fn imageToolRoot(arena: Allocator, io: std.Io, root: []const u8) Allocator.Error![]const u8 {
    const tools = try std.fs.path.join(arena, &.{ root, "rootfs", "image-tools" });
    _ = std.Io.Dir.cwd().statFile(io, tools, .{}) catch return std.fs.path.join(arena, &.{ root, "rootfs", "dkrescue" });
    return tools;
}

pub fn subIds(arena: Allocator, io: std.Io) ?Ids {
    const uid = linux.getuid();
    const uid_s = std.fmt.allocPrint(arena, "{d}", .{uid}) catch return null;
    // The user name, from /etc/passwd (sub-id files may use either).
    var name: []const u8 = uid_s;
    if (std.Io.Dir.cwd().readFileAlloc(io, "/etc/passwd", arena, .limited(1 << 22))) |pw| {
        var lines = std.mem.splitScalar(u8, pw, '\n');
        while (lines.next()) |l| {
            var f = std.mem.splitScalar(u8, l, ':');
            const n = f.next() orelse continue;
            _ = f.next();
            if (std.mem.eql(u8, f.next() orelse continue, uid_s)) {
                name = n;
                break;
            }
        }
    } else |_| {}
    var ids: Ids = undefined;
    inline for (.{ .{ "/etc/subuid", "uid_start", "uid_count" }, .{ "/etc/subgid", "gid_start", "gid_count" } }) |t| {
        const text = std.Io.Dir.cwd().readFileAlloc(io, t[0], arena, .limited(1 << 22)) catch return null;
        var found = false;
        var lines = std.mem.splitScalar(u8, text, '\n');
        while (lines.next()) |l| {
            var f = std.mem.splitScalar(u8, l, ':');
            const who = f.next() orelse continue;
            if (!std.mem.eql(u8, who, name) and !std.mem.eql(u8, who, uid_s)) continue;
            @field(ids, t[1]) = std.fmt.parseInt(u32, f.next() orelse continue, 10) catch continue;
            @field(ids, t[2]) = std.fmt.parseInt(u32, f.next() orelse continue, 10) catch continue;
            if (@field(ids, t[2]) == 0) continue;
            found = true;
            break;
        }
        if (!found) return null;
    }
    inline for (.{ "newuidmap", "newgidmap" }) |tool| {
        var path: ?[]const u8 = null;
        for ([_][]const u8{ "/usr/bin/", "/bin/", "/usr/sbin/", "/sbin/" }) |d| {
            const c = std.fmt.allocPrint(arena, "{s}{s}", .{ d, tool }) catch return null;
            std.Io.Dir.cwd().access(io, c, .{}) catch continue;
            path = c;
            break;
        }
        @field(ids, tool) = path orelse return null;
    }
    return ids;
}

pub const subcommand = "sandbox-child";

pub const Error = error{BadSpec} || Allocator.Error || std.process.RunError;

fn badChar(s: []const u8) bool {
    return std.mem.indexOfAny(u8, s, ",:\n") != null;
}

/// Runs the sandboxed command to completion; its output is appended to `log`.
/// Returns whether it exited with status 0.
pub fn run(arena: Allocator, io: std.Io, spec: Spec, log: *std.ArrayList(u8)) Error!bool {
    if (spec.argv.len == 0 or spec.argv[0].len == 0 or spec.argv[0][0] != '/') return error.BadSpec;
    for ([_][]const u8{ spec.lower, spec.upper, spec.work, spec.merged }) |p| {
        if (p.len == 0 or p[0] != '/' or badChar(p)) return error.BadSpec;
    }
    var argv: std.ArrayList([]const u8) = .empty;
    try argv.appendSlice(arena, &.{
        "/proc/self/exe", subcommand,
        "--lower",        spec.lower,
        "--upper",        spec.upper,
        "--work",         spec.work,
        "--merged",       spec.merged,
        "--cwd",          spec.cwd,
    });
    if (spec.net) try argv.append(arena, "--net");
    if (spec.chroot.len > 0) {
        if (spec.chroot[0] != '/' or std.mem.eql(u8, spec.chroot, "/")) return error.BadSpec;
        try argv.appendSlice(arena, &.{ "--chroot", spec.chroot });
    }
    if (spec.interactive) try argv.append(arena, "--interactive");
    if (spec.ids) |m| try argv.appendSlice(arena, &.{
        "--ids",                                              m.newuidmap,                                          m.newgidmap,
        try std.fmt.allocPrint(arena, "{d}", .{m.uid_start}), try std.fmt.allocPrint(arena, "{d}", .{m.uid_count}), try std.fmt.allocPrint(arena, "{d}", .{m.gid_start}),
        try std.fmt.allocPrint(arena, "{d}", .{m.gid_count}),
    });
    for (spec.binds) |b| try argv.appendSlice(arena, &.{ if (b.read_only) "--robind" else "--bind", b.src, b.dst });
    for (spec.env) |e| try argv.appendSlice(arena, &.{ "--env", e });
    try argv.append(arena, "--");
    try argv.appendSlice(arena, spec.argv);

    if (spec.interactive) {
        // Ctrl-C at the shell's prompt is for the shell: dkbuild must outlive it (and so must the sandbox, which dies
        // with dkbuild).
        const ign: linux.Sigaction = .{ .handler = .{ .handler = linux.SIG.IGN }, .mask = linux.sigemptyset(), .flags = 0 };
        var old_int: linux.Sigaction = undefined;
        var old_quit: linux.Sigaction = undefined;
        _ = linux.sigaction(.INT, &ign, &old_int);
        _ = linux.sigaction(.QUIT, &ign, &old_quit);
        defer {
            _ = linux.sigaction(.INT, &old_int, null);
            _ = linux.sigaction(.QUIT, &old_quit, null);
        }
        var child = try std.process.spawn(io, .{ .argv = argv.items, .stdin = .inherit, .stdout = .inherit, .stderr = .inherit });
        const term = child.wait(io) catch return false;
        return switch (term) {
            .exited => |c| c == 0,
            else => false,
        };
    }
    if (spec.echo) {
        var child = try std.process.spawn(io, .{ .argv = argv.items, .stdin = .ignore, .stdout = .pipe, .stderr = .inherit });
        defer child.kill(io);
        const err_out = std.Io.File.stderr();
        var buf: [4096]u8 = undefined;
        while (true) {
            const n = child.stdout.?.readStreaming(io, &.{&buf}) catch break;
            if (n == 0) continue;
            try log.appendSlice(arena, buf[0..n]);
            err_out.writeStreamingAll(io, buf[0..n]) catch {};
        }
        const term = child.wait(io) catch return false;
        return switch (term) {
            .exited => |c| c == 0,
            else => false,
        };
    }
    const res = try std.process.run(arena, io, .{ .argv = argv.items });
    try log.appendSlice(arena, res.stdout);
    try log.appendSlice(arena, res.stderr);
    return switch (res.term) {
        .exited => |c| c == 0,
        else => false,
    };
}

/// Makes a finished sandbox's directories removable. The kernel creates the
/// overlay's `work/work` with mode 000 and a recursive delete cannot enter it,
/// which would leave the whole writable layer behind after every build. Call
/// this with the `work` directory that was in the `Spec`, then delete the tree.
pub fn makeRemovable(io: std.Io, work: []const u8) void {
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    const inner = std.fmt.bufPrint(&buf, "{s}/work", .{work}) catch return;
    std.Io.Dir.cwd().setFilePermissions(io, inner, .fromMode(0o700), .{}) catch {};
}

// ---- the child --------------------------------------------------------------
//
// Everything below runs in the re-executed process, between the first system
// call and `execve`. It does not return to the caller and prints one line to
// stderr, prefixed `sandbox:`, when something fails.

const page = std.heap.page_allocator;

fn die(comptime fmt: []const u8, args: anytype) noreturn {
    std.debug.print("sandbox: " ++ fmt ++ "\n", args);
    linux.exit_group(125);
}

fn sys(rc: usize, what: []const u8, path: []const u8) void {
    const e = linux.errno(rc);
    if (e != .SUCCESS) die("{s} {s}: {s}", .{ what, path, @tagName(e) });
}

fn z(comptime fmt: []const u8, args: anytype) [:0]const u8 {
    return std.fmt.allocPrintSentinel(page, fmt, args, 0) catch die("out of memory", .{});
}

fn dupeZ(s: []const u8) [:0]const u8 {
    return page.dupeSentinel(u8, s, 0) catch die("out of memory", .{});
}

fn writeFile(path: [:0]const u8, data: []const u8) void {
    const rc = linux.open(path, .{ .ACCMODE = .WRONLY }, 0);
    sys(rc, "open", path);
    const fd: i32 = @intCast(rc);
    sys(linux.write(fd, data.ptr, data.len), "write", path);
    _ = linux.close(fd);
}

/// `mkdir -p`.
fn mkdirAll(path: []const u8) void {
    var i: usize = 1;
    while (i <= path.len) : (i += 1) {
        if (i == path.len or path[i] == '/') {
            const part = dupeZ(path[0..i]);
            const e = linux.errno(linux.mkdir(part, 0o755));
            if (e != .SUCCESS and e != .EXIST) die("mkdir {s}: {s}", .{ part, @tagName(e) });
        }
    }
}

fn touch(path: [:0]const u8) void {
    const rc = linux.open(path, .{ .ACCMODE = .WRONLY, .CREAT = true }, 0o644);
    sys(rc, "create", path);
    _ = linux.close(@intCast(rc));
}

fn isDir(path: [:0]const u8) bool {
    const rc = linux.open(path, .{ .ACCMODE = .RDONLY, .DIRECTORY = true }, 0);
    if (linux.errno(rc) != .SUCCESS) return false;
    _ = linux.close(@intCast(rc));
    return true;
}

fn mountFs(source: [:0]const u8, target: [:0]const u8, fstype: [:0]const u8, flags: u32, data: [:0]const u8) void {
    sys(linux.mount(source, target, fstype, flags, @intFromPtr(data.ptr)), "mount", target);
}

/// `path` under the root at `merged`, with every link on the way (the last name too) followed as it will be
/// inside, where `merged` is `/`. Before pivot_root, a link in the lower image or left in the writable layer by
/// an earlier step would otherwise lead to the host's paths, and files and mounts would be made there.
fn inside(merged: []const u8, path: []const u8) [:0]const u8 {
    var done: std.ArrayList(u8) = .empty; // resolved so far: "" or "/a/b"
    var rest: []const u8 = path;
    var links: u32 = 0;
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    while (rest.len > 0) {
        const slash = std.mem.indexOfScalar(u8, rest, '/') orelse rest.len;
        const name = rest[0..slash];
        rest = if (slash < rest.len) rest[slash + 1 ..] else "";
        if (name.len == 0 or std.mem.eql(u8, name, ".")) continue;
        if (std.mem.eql(u8, name, "..")) {
            done.shrinkRetainingCapacity(std.mem.lastIndexOfScalar(u8, done.items, '/') orelse 0);
            continue;
        }
        const here = z("{s}{s}/{s}", .{ merged, done.items, name });
        const n = linux.readlink(here, &buf, buf.len);
        if (linux.errno(n) != .SUCCESS) { // not a link, or not there yet
            done.append(page, '/') catch die("out of memory", .{});
            done.appendSlice(page, name) catch die("out of memory", .{});
            continue;
        }
        links += 1;
        if (links > 40) die("too many links in {s}", .{path});
        const target = buf[0..n];
        if (target.len > 0 and target[0] == '/') done.clearRetainingCapacity();
        rest = std.mem.concat(page, u8, &.{ target, "/", rest }) catch die("out of memory", .{});
    }
    return z("{s}{s}", .{ merged, done.items });
}

fn bindMount(src: []const u8, dst_inside: []const u8, merged: []const u8, read_only: bool) void {
    const s = dupeZ(src);
    const dst_path = inside(merged, dst_inside);
    if (isDir(s)) {
        mkdirAll(dst_path);
    } else {
        if (std.fs.path.dirname(dst_path)) |parent| mkdirAll(parent);
        touch(dst_path);
    }
    sys(linux.mount(s, dst_path, null, linux.MS.BIND | linux.MS.REC, 0), "bind", dst_path);
    if (read_only) {
        // A read-only bind needs a remount. In a user namespace the remount must
        // repeat the flags the source mount has locked in, so try plain first,
        // then nosuid,nodev, then also noexec (a file on /run, like systemd's
        // /run/systemd/resolve/stub-resolv.conf behind /etc/resolv.conf).
        const base = linux.MS.BIND | linux.MS.REMOUNT | linux.MS.RDONLY;
        var rc = linux.mount(null, dst_path, null, base, 0);
        if (linux.errno(rc) == .PERM) rc = linux.mount(null, dst_path, null, base | linux.MS.NOSUID | linux.MS.NODEV, 0);
        if (linux.errno(rc) == .PERM) rc = linux.mount(null, dst_path, null, base | linux.MS.NOSUID | linux.MS.NODEV | linux.MS.NOEXEC, 0);
        sys(rc, "remount read-only", dst_path);
    }
}

/// Runs a program (absolute path) with an empty environment and waits.
fn runWait(argv: []const [:0]const u8) bool {
    const pid = linux.fork();
    sys(pid, "fork", "");
    if (pid == 0) {
        const argv_c = page.alloc(?[*:0]const u8, argv.len + 1) catch linux.exit_group(127);
        for (argv, 0..) |c, k| argv_c[k] = c.ptr;
        argv_c[argv.len] = null;
        const envp = [_:null]?[*:0]const u8{};
        _ = linux.execve(argv[0], @ptrCast(argv_c.ptr), &envp);
        linux.exit_group(127);
    }
    return waitOk(@intCast(pid));
}

fn waitOk(pid: i32) bool {
    var status: i32 = 0;
    while (true) {
        const rc = linux.waitpid(pid, &status, 0);
        if (linux.errno(rc) == .INTR) continue;
        if (linux.errno(rc) != .SUCCESS) return false;
        break;
    }
    return @as(u32, @bitCast(status)) == 0;
}

const dev_nodes = [_][]const u8{ "null", "zero", "full", "random", "urandom", "tty" };

pub fn childMain(args: []const [:0]const u8) noreturn {
    var lower: []const u8 = "";
    var upper: []const u8 = "";
    var work: []const u8 = "";
    var merged: []const u8 = "";
    var cwd: []const u8 = "/";
    var net = false;
    var chroot_dir: []const u8 = "";
    var interactive = false;
    var ids: ?[]const [:0]const u8 = null;
    var binds: std.ArrayList(Bind) = .empty;
    var env: std.ArrayList([]const u8) = .empty;
    var cmd: []const [:0]const u8 = &.{};

    var i: usize = 0;
    while (i < args.len) : (i += 1) {
        const a: []const u8 = args[i];
        if (std.mem.eql(u8, a, "--")) {
            cmd = args[i + 1 ..];
            break;
        } else if (std.mem.eql(u8, a, "--net")) {
            net = true;
        } else if (std.mem.eql(u8, a, "--interactive")) {
            interactive = true;
        } else if (i + 1 < args.len and std.mem.eql(u8, a, "--chroot")) {
            i += 1;
            chroot_dir = args[i];
        } else if (i + 6 < args.len and std.mem.eql(u8, a, "--ids")) {
            ids = args[i + 1 .. i + 7];
            i += 6;
        } else if (i + 1 < args.len and std.mem.eql(u8, a, "--lower")) {
            i += 1;
            lower = args[i];
        } else if (i + 1 < args.len and std.mem.eql(u8, a, "--upper")) {
            i += 1;
            upper = args[i];
        } else if (i + 1 < args.len and std.mem.eql(u8, a, "--work")) {
            i += 1;
            work = args[i];
        } else if (i + 1 < args.len and std.mem.eql(u8, a, "--merged")) {
            i += 1;
            merged = args[i];
        } else if (i + 1 < args.len and std.mem.eql(u8, a, "--cwd")) {
            i += 1;
            cwd = args[i];
        } else if (i + 1 < args.len and std.mem.eql(u8, a, "--env")) {
            i += 1;
            env.append(page, args[i]) catch die("out of memory", .{});
        } else if (i + 2 < args.len and (std.mem.eql(u8, a, "--bind") or std.mem.eql(u8, a, "--robind"))) {
            binds.append(page, .{ .src = args[i + 1], .dst = args[i + 2], .read_only = std.mem.eql(u8, a, "--robind") }) catch die("out of memory", .{});
            i += 2;
        } else die("bad argument '{s}'", .{a});
    }
    if (cmd.len == 0 or lower.len == 0 or upper.len == 0 or work.len == 0 or merged.len == 0) die("missing arguments", .{});

    const uid = linux.getuid();
    const gid = linux.getgid();

    // Die with our parent, so a stopped dkbuild leaves nothing running.
    _ = linux.prctl(@backingInt(linux.PR.SET_PDEATHSIG), @backingInt(linux.SIG.KILL), 0, 0, 0);
    // An interactive command shares the terminal: its Ctrl-C must not stop the processes that wait for it here (they
    // pass on its exit status; the command gets the default signals back before it starts).
    if (interactive) {
        const ign: linux.Sigaction = .{ .handler = .{ .handler = linux.SIG.IGN }, .mask = linux.sigemptyset(), .flags = 0 };
        _ = linux.sigaction(.INT, &ign, null);
        _ = linux.sigaction(.QUIT, &ign, null);
    }

    var flags: usize = linux.CLONE.NEWUSER | linux.CLONE.NEWNS | linux.CLONE.NEWPID | linux.CLONE.NEWUTS | linux.CLONE.NEWIPC;
    if (!net) flags |= linux.CLONE.NEWNET;
    if (ids) |m| {
        // A whole range: only the setuid newuidmap/newgidmap may write such
        // maps, and from outside the new namespace. A helper forked before
        // unshare waits for it, then maps this process: 0 is this user, 1..
        // the sub-ids.
        var fds: [2]i32 = undefined;
        sys(linux.pipe2(&fds, .{ .CLOEXEC = true }), "pipe", "");
        const me = linux.getpid();
        const h = linux.fork();
        sys(h, "fork", "");
        if (h == 0) {
            _ = linux.close(fds[1]);
            var b: [1]u8 = undefined;
            if (linux.read(fds[0], &b, 1) != 1) linux.exit_group(1);
            const pid_s = z("{d}", .{me});
            if (!runWait(&.{ m[0], pid_s, "0", z("{d}", .{uid}), "1", "1", m[2], m[3] })) linux.exit_group(1);
            if (!runWait(&.{ m[1], pid_s, "0", z("{d}", .{gid}), "1", "1", m[4], m[5] })) linux.exit_group(1);
            linux.exit_group(0);
        }
        _ = linux.close(fds[0]);
        sys(linux.unshare(flags), "unshare", "namespaces (are unprivileged user namespaces enabled?)");
        sys(linux.write(fds[1], "x", 1), "write", "pipe");
        _ = linux.close(fds[1]);
        if (!waitOk(@intCast(h))) die("newuidmap/newgidmap could not map the sub-ids", .{});
        // Drop the host's supplementary groups (unmapped inside).
        const none = [_]u32{};
        sys(linux.setgroups(0, &none), "setgroups", "");
    } else {
        sys(linux.unshare(flags), "unshare", "namespaces (are unprivileged user namespaces enabled?)");

        // Become root inside: map this user to uid/gid 0. setgroups must be
        // denied first, or the kernel refuses an unprivileged gid_map.
        writeFile("/proc/self/setgroups", "deny");
        writeFile("/proc/self/uid_map", z("0 {d} 1\n", .{uid}));
        writeFile("/proc/self/gid_map", z("0 {d} 1\n", .{gid}));
    }

    // A network namespace of its own starts with loopback down: bring it up,
    // so builds can use 127.0.0.1 (pnpm's local registry, test servers). It
    // still has no route out.
    if (!net) loopbackUp();

    // The first fork lands in the new PID namespace as its PID 1. This process
    // stays outside it and passes on the exit status.
    const pid_rc = linux.fork();
    sys(pid_rc, "fork", "");
    if (pid_rc != 0) waitAndExit(@intCast(pid_rc));

    // ---- PID 1 of the sandbox ----
    _ = linux.prctl(@backingInt(linux.PR.SET_PDEATHSIG), @backingInt(linux.SIG.KILL), 0, 0, 0);

    // Nothing mounted from here on may reach the host's mount table.
    sys(linux.mount(null, "/", null, linux.MS.REC | linux.MS.PRIVATE, 0), "make private", "/");

    mkdirAll(merged);
    // The root's mode is the upper directory's, which the caller made, possibly under another umask.
    sys(linux.chmod(dupeZ(upper), 0o755), "chmod", upper);
    const opts = z("lowerdir={s},upperdir={s},workdir={s},userxattr", .{ lower, upper, work });
    mountFs("overlay", dupeZ(merged), "overlay", 0, opts);

    // /proc of the new PID namespace.
    {
        const p = inside(merged, "/proc");
        mkdirAll(p);
        mountFs("proc", p, "proc", linux.MS.NOSUID | linux.MS.NODEV | linux.MS.NOEXEC, "");
    }
    // A small /dev: a tmpfs with the harmless device nodes bound from the host.
    {
        const d = inside(merged, "/dev");
        mkdirAll(d);
        mountFs("tmpfs", d, "tmpfs", linux.MS.NOSUID, "mode=755,size=1m");
        for (dev_nodes) |n| {
            const dst = z("{s}/dev/{s}", .{ merged, n });
            touch(dst);
            sys(linux.mount(z("/dev/{s}", .{n}), dst, null, linux.MS.BIND, 0), "bind", dst);
        }
        mkdirAll(z("{s}/dev/shm", .{merged}));
        mountFs("tmpfs", z("{s}/dev/shm", .{merged}), "tmpfs", linux.MS.NOSUID | linux.MS.NODEV, "mode=1777");
        // A private devpts instance, so programs that need a pseudo-terminal
        // (texinfo's info tests, gawk's pty1) can open one. "newinstance" keeps
        // it apart from the host's ptys; no gid=, as group 5 may be unmapped here.
        mkdirAll(z("{s}/dev/pts", .{merged}));
        mountFs("devpts", z("{s}/dev/pts", .{merged}), "devpts", linux.MS.NOSUID | linux.MS.NOEXEC, "newinstance,ptmxmode=0666,mode=0620");
        sys(linux.symlink("pts/ptmx", z("{s}/dev/ptmx", .{merged})), "symlink", "/dev/ptmx");
        sys(linux.symlink("/proc/self/fd", z("{s}/dev/fd", .{merged})), "symlink", "/dev/fd");
        sys(linux.symlink("/proc/self/fd/0", z("{s}/dev/stdin", .{merged})), "symlink", "/dev/stdin");
        sys(linux.symlink("/proc/self/fd/1", z("{s}/dev/stdout", .{merged})), "symlink", "/dev/stdout");
        sys(linux.symlink("/proc/self/fd/2", z("{s}/dev/stderr", .{merged})), "symlink", "/dev/stderr");
    }
    for ([_][]const u8{ "tmp", "run" }) |name| {
        const p = inside(merged, name);
        mkdirAll(p);
        mountFs("tmpfs", p, "tmpfs", linux.MS.NOSUID | linux.MS.NODEV, "mode=1777");
    }
    for (binds.items) |b| bindMount(b.src, b.dst, merged, b.read_only);

    // Make the overlay the root and drop the host's tree.
    const old = inside(merged, "/.oldroot");
    mkdirAll(old);
    sys(linux.pivot_root(dupeZ(merged), old), "pivot_root", merged);
    sys(linux.chdir("/"), "chdir", "/");
    sys(linux.umount2(dupeZ(old[merged.len..]), linux.MNT.DETACH), "umount", old);
    lockMounts(ids, net);
    if (chroot_dir.len > 0) enterRoot(chroot_dir);
    sys(linux.chdir(dupeZ(cwd)), "chdir", cwd);

    // A session of its own. In the caller's, `kill 0` in a build (a common clean-up) would signal dkbuild, its
    // other builds and the shell that ran it, and the build would hold the user's terminal. Stopping dkbuild
    // still stops everything here: PR_SET_PDEATHSIG, not the terminal's signals. An interactive command keeps the
    // caller's session: it is a shell on the caller's terminal.
    if (!interactive) sys(linux.setsid(), "setsid", "");
    defaultSignals();
    // Only stdin, stdout and stderr go on: a directory dkbuild's caller had open (a CI runner, a terminal tool)
    // would reach the host's tree through /proc/self/fd, past pivot_root.
    sys(linux.close_range(3, std.math.maxInt(i32), .{ .UNSHARE = false, .CLOEXEC = false }), "close_range", "");

    // Run the command with exactly the environment it was given.
    if (cmd[0][0] != '/') die("the command must be an absolute path: {s}", .{cmd[0]});
    const argv_c = page.alloc(?[*:0]const u8, cmd.len + 1) catch die("out of memory", .{});
    for (cmd, 0..) |c, k| argv_c[k] = c.ptr;
    argv_c[cmd.len] = null;
    const envp = page.alloc(?[*:0]const u8, env.items.len + 1) catch die("out of memory", .{});
    for (env.items, 0..) |e, k| envp[k] = dupeZ(e).ptr;
    envp[env.items.len] = null;
    const rc = linux.execve(cmd[0], @ptrCast(argv_c.ptr), @ptrCast(envp.ptr));
    die("exec {s}: {s}", .{ cmd[0], @tagName(linux.errno(rc)) });
}

/// Ignored signals and the blocked mask survive `execve`: under nohup, or as a background job, builds would run
/// with HUP, INT or QUIT ignored, and test suites that send them behave differently or hang.
fn defaultSignals() void {
    const act: linux.Sigaction = .{ .handler = .{ .handler = linux.SIG.DFL }, .mask = linux.sigemptyset(), .flags = 0 };
    var n: u32 = 1;
    while (n < linux.NSIG) : (n += 1) {
        const sig: linux.SIG = @fromBackingInt(@intCast(n));
        if (sig == .KILL or sig == .STOP) continue;
        _ = linux.sigaction(sig, &act, null);
    }
    const none = linux.sigemptyset();
    _ = linux.sigprocmask(linux.SIG.SETMASK, &none, null);
}

/// Waits for `pid` and exits as it did.
fn waitAndExit(pid: i32) noreturn {
    var status: i32 = 0;
    while (true) {
        const rc = linux.waitpid(pid, &status, 0);
        if (linux.errno(rc) == .INTR) continue;
        sys(rc, "waitpid", "");
        break;
    }
    const s: u32 = @bitCast(status);
    if (s & 0x7f == 0) linux.exit_group(@intCast((s >> 8) & 0xff));
    linux.exit_group(@intCast(128 + (s & 0x7f)));
}

/// Moves into a second, nested set of namespaces, which locks every mount made
/// so far. The command runs as root with all capabilities; in the namespaces
/// that made the mounts it could `mount -o remount,bind,rw` a read-only bind and
/// write to the host through it. A mount copied into a mount namespace owned by
/// a *less* privileged user namespace cannot be made writable, moved or
/// unmounted. The command keeps all capabilities over the new namespaces (it can
/// still mount things of its own), which is why all of them are made anew, and
/// ids map to themselves. Returns in the new PID namespace's PID 1.
fn lockMounts(ids: ?[]const [:0]const u8, net: bool) void {
    var flags: usize = linux.CLONE.NEWUSER | linux.CLONE.NEWNS | linux.CLONE.NEWPID | linux.CLONE.NEWUTS | linux.CLONE.NEWIPC;
    if (!net) flags |= linux.CLONE.NEWNET;
    if (ids) |m| {
        // A whole range may only be written from the parent namespace, by a
        // process with CAP_SETUID there: a helper forked before unshare.
        var fds: [2]i32 = undefined;
        sys(linux.pipe2(&fds, .{ .CLOEXEC = true }), "pipe", "");
        const me = linux.getpid();
        const h = linux.fork();
        sys(h, "fork", "");
        if (h == 0) {
            _ = linux.close(fds[1]);
            var b: [1]u8 = undefined;
            if (linux.read(fds[0], &b, 1) != 1) linux.exit_group(1);
            writeFile(z("/proc/{d}/uid_map", .{me}), z("0 0 1\n1 1 {s}\n", .{m[3]}));
            writeFile(z("/proc/{d}/gid_map", .{me}), z("0 0 1\n1 1 {s}\n", .{m[5]}));
            linux.exit_group(0);
        }
        _ = linux.close(fds[0]);
        sys(linux.unshare(flags), "unshare", "nested namespaces");
        sys(linux.write(fds[1], "x", 1), "write", "pipe");
        _ = linux.close(fds[1]);
        if (!waitOk(@intCast(h))) die("could not map the ids of the nested namespace", .{});
    } else {
        // setgroups stays denied, inherited from the outer namespace.
        sys(linux.unshare(flags), "unshare", "nested namespaces");
        writeFile("/proc/self/uid_map", "0 0 1\n");
        writeFile("/proc/self/gid_map", "0 0 1\n");
    }
    if (!net) loopbackUp();
    // A new UTS namespace starts with the host's names, which builds record (and so differ between machines).
    for ([_]struct { nr: linux.SYS, name: []const u8 }{ .{ .nr = .sethostname, .name = "dkbuild" }, .{ .nr = .setdomainname, .name = "(none)" } }) |u|
        sys(linux.syscall2(u.nr, @intFromPtr(u.name.ptr), u.name.len), "set", "the sandbox's host name");
    const pid_rc = linux.fork();
    sys(pid_rc, "fork", "");
    if (pid_rc != 0) waitAndExit(@intCast(pid_rc));
    _ = linux.prctl(@backingInt(linux.PR.SET_PDEATHSIG), @backingInt(linux.SIG.KILL), 0, 0, 0);
    // /proc of this PID namespace, over the outer one.
    mountFs("proc", "/proc", "proc", linux.MS.NOSUID | linux.MS.NODEV | linux.MS.NOEXEC, "");
}

/// Makes `dir` (inside the sandbox) the root of what runs next, as a system: /proc of the current PID namespace, the
/// sandbox's /dev, and new empty /tmp and /run are mounted over its own, then chroot. Called after `lockMounts`, in the
/// innermost namespaces, which own these mounts: they cover the directory's contents and never reach them.
fn enterRoot(dir: []const u8) void {
    const d = dupeZ(dir);
    if (!isDir(d)) die("--chroot {s}: not a directory", .{dir});
    const p = z("{s}/proc", .{dir});
    mkdirAll(p);
    mountFs("proc", p, "proc", linux.MS.NOSUID | linux.MS.NODEV | linux.MS.NOEXEC, "");
    const dev = z("{s}/dev", .{dir});
    mkdirAll(dev);
    sys(linux.mount("/dev", dev, null, linux.MS.BIND | linux.MS.REC, 0), "bind", dev);
    for ([_][]const u8{ "tmp", "run" }) |name| {
        const t = z("{s}/{s}", .{ dir, name });
        mkdirAll(t);
        mountFs("tmpfs", t, "tmpfs", linux.MS.NOSUID | linux.MS.NODEV, if (std.mem.eql(u8, name, "tmp")) "mode=1777" else "mode=755");
    }
    sys(linux.chroot(d), "chroot", dir);
    sys(linux.chdir("/"), "chdir", "/");
}

/// Sets `lo` up in the current network namespace (SIOCSIFFLAGS); a failure
/// leaves it down, which only matters to builds that use 127.0.0.1.
fn loopbackUp() void {
    const rc = linux.socket(linux.AF.INET, linux.SOCK.DGRAM | linux.SOCK.CLOEXEC, 0);
    if (linux.errno(rc) != .SUCCESS) return;
    const fd: linux.fd_t = @intCast(rc);
    defer _ = linux.close(fd);
    var ifr = std.mem.zeroes(linux.ifreq);
    @memcpy(ifr.ifrn.name[0..2], "lo");
    if (linux.errno(linux.ioctl(fd, linux.SIOCGIFFLAGS, @intFromPtr(&ifr))) != .SUCCESS) return;
    ifr.ifru.flags.UP = true;
    ifr.ifru.flags.RUNNING = true;
    _ = linux.ioctl(fd, linux.SIOCSIFFLAGS, @intFromPtr(&ifr));
}
