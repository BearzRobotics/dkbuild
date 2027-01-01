//! `dkbuild image` (SPEC.md 8): a root filesystem made with apk from the
//! repository this tree built, with users and services set up, written out as
//! a directory, a tarball and/or a squashfs.
//!
//! Everything runs in the sandbox on the build machine (rootfs/dkrescue), as
//! uid 0 of a user namespace: apk can chown files to root and run install
//! scripts in a chroot, and nothing on the host is touched except the output
//! directory, `out/<name>/`. Files are root-owned inside the sandbox and owned
//! by the calling user on the host, which is why the tarball and squashfs are
//! also made inside: they record root ownership.

const std = @import("std");
const cfg = @import("cfg.zig");
const sandbox = @import("sandbox.zig");
const Allocator = std.mem.Allocator;
const Dir = std.Io.Dir;

pub const User = struct {
    name: []const u8,
    groups: []const []const u8 = &.{},
    /// "locked" (no password login), "empty" (no password), or a crypt(3) hash.
    password: []const u8 = "locked",
    shell: []const u8 = "/bin/bash",
};

pub const Image = struct {
    name: []const u8,
    arch: []const u8 = "x86_64",
    packages: []const []const u8,
    /// Patterns (`*` within a name) no package named in `packages` may match.
    exclude: []const []const u8 = &.{},
    /// Packages that must not be installed, even as a dependency: passed to apk as
    /// `!name`, so it stops with a conflict when something in the image requires
    /// one, instead of installing it. (`exclude` only checks the names in `packages`.)
    unwanted: []const []const u8 = &.{},
    /// Also install the `-doc` package of every installed package that has one (the manual pages and documentation of what the image
    /// holds), after the packages above. Without it only the `-doc` packages named in `packages` are there: on 2026-12-01 330 of them were
    /// missing from an installed system (no manual for bash, coreutils, sudo, dinit ...).
    docs: bool = false,
    /// Repository lines written (active) to /etc/apk/repositories: a path to a
    /// Packages.adb or a URL, as apk reads them. The file also always carries a
    /// commented-out entry for a repository disc mounted at /mnt/cdrom.
    repositories: []const []const u8 = &.{},
    /// dinit services started at boot.
    services: []const []const u8 = &.{},
    users: []const User = &.{},
    hostname: []const u8 = "fenriros",
    /// The ISO's volume label, which the live init looks for; default: the
    /// name in capitals.
    label: []const u8 = "",
    /// A user logged in on tty1 at boot without a password (agetty
    /// --autologin): a live system, or a kiosk-like desktop.
    autologin: []const u8 = "",
    /// A command every user's login shell runs on tty1 (`exec`), such as
    /// `dkde-session`: with autologin, the machine boots to the desktop.
    session: []const u8 = "",
    /// The text of /etc/issue, which agetty prints before `login:` on each text
    /// console (`\r` kernel, `\l` tty, `\n` host); empty keeps the package's.
    /// A live image says there which user to log in as.
    issue: []const u8 = "",
    /// What the installer gives the INSTALLED system (the live image keeps `issue` and
    /// `repositories`): written to /etc/dkinstaller/target-issue and
    /// /etc/dkinstaller/target-repositories in the image. Empty: the installer's defaults.
    target_issue: []const u8 = "",
    /// A live system's "how to install" text: put on the autologin user's
    /// desktop and printed in a terminal at login (XDG autostart). The installer removes that
    /// user, so nothing of it reaches the installed system.
    welcome: []const u8 = "",
    target_repositories: []const []const u8 = &.{},
    /// The login program on the text consoles: "agetty" (the default) or
    /// "dkconsole". With dkconsole the image gets the package, and on tty2 to tty6
    /// (`console_first`/`console_vts` choose the range) its services dktty2.. are
    /// linked into boot.d instead of the agetty services tty2.. (dinit-services
    /// 1-r19 or later). tty1 and the serial console stay on agetty.
    console: []const u8 = "agetty",
    /// Last VT dkconsole takes over (default 6); the rest stay on agetty.
    console_vts: u8 = 6,
    /// First VT dkconsole takes over (default 2; tty1 always stays on agetty).
    console_first: u8 = 2,
    /// How the graphical session is reached: "console" (the default: `autologin`
    /// and `session` act on tty1, above) or "greetd": the image has greetd
    /// (the package; enable the service) and `autologin` + `session` become
    /// greetd's `initial_session` (that user's first session, started without a
    /// password, running `session`), leaving the gettys alone. After logging out
    /// the greeter asks for a login; a user whose password is "empty" can log in
    /// with nothing typed, because the image's /etc/pam.d/greetd then gets
    /// `nullok` (the package's has none).
    login: []const u8 = "console",
    /// What gives the graphical session its seat: "seatd" (the default: the
    /// `seatd` service) or "elogind" (the `elogind` service, which also
    /// registers the login session, so the desktop's Shut Down and Restart need
    /// no password). With greetd, "elogind" puts pam_elogind in its PAM file. greetd's
    /// service starts after either and starts neither, so with greetd the seat's
    /// service must be in `services` (never both: they fight over the seat).
    seat: []const u8 = "seatd",
    /// Any of "rootfs", "tar", "squashfs", "iso".
    output: []const []const u8,
    /// Where the packages come from when the image is made (docs/custom-images.md): "local", this tree's
    /// repo/<arch>/, and URLs of other repositories' Packages.adb (the FenrirOS repository, a friend's), in that
    /// order of preference. Packages of a URL are downloaded only by `dkbuild image --fetch`, into
    /// cache/images/<arch>/; making the image never uses the network. Their signing keys must be in keys/.
    sources: []const []const u8 = &.{"local"},
    /// A directory (relative to the image file's) copied over the root after the packages and the image's own
    /// settings: /etc files, wallpapers, /etc/skel. Its files become root's.
    overlay: []const u8 = "",
    /// Shell commands (sh -e) run inside the finished root as a system (its own /proc and /dev; /tmp and /run
    /// empty and not kept), after the overlay: enable a dksysconf task, make locales, set a default.
    customize: []const u8 = "",
};

pub const Diagnostic = cfg.Diagnostic;
pub const Error = error{InvalidImage} || Allocator.Error;

const known_outputs = [_][]const u8{ "rootfs", "tar", "squashfs", "iso" };

pub fn parse(arena: Allocator, text: []const u8, diag: *Diagnostic) Error!Image {
    return parseChecked(arena, text, diag) catch |err| switch (err) {
        error.Invalid => error.InvalidImage,
        error.OutOfMemory => |e| e,
    };
}

fn parseChecked(arena: Allocator, text: []const u8, diag: *Diagnostic) cfg.Error!Image {
    const root = try cfg.parse(arena, text, diag);
    try cfg.onlyKeys(arena, diag, root, &.{ "name", "arch", "packages", "exclude", "unwanted", "repositories", "services", "users", "hostname", "label", "autologin", "session", "issue", "target_issue", "welcome", "target_repositories", "console", "console_vts", "console_first", "login", "seat", "docs", "output", "sources", "overlay", "customize" }, "");
    var img: Image = .{
        .name = try cfg.reqString(arena, diag, root, "name"),
        .packages = try cfg.optStrings(arena, diag, root, "packages"),
        .exclude = try cfg.optStrings(arena, diag, root, "exclude"),
        .unwanted = try cfg.optStrings(arena, diag, root, "unwanted"),
        .repositories = try cfg.optStrings(arena, diag, root, "repositories"),
        .services = try cfg.optStrings(arena, diag, root, "services"),
        .output = try cfg.optStrings(arena, diag, root, "output"),
    };
    if (try cfg.optString(arena, diag, root, "arch")) |a| img.arch = a;
    if (root.get("sources") != null) {
        img.sources = try cfg.optStrings(arena, diag, root, "sources");
        if (img.sources.len == 0) return cfg.fail(arena, diag, "'sources' is empty; give \"local\" and/or repository URLs", .{});
    }
    for (img.sources, 0..) |src, k| {
        if (!std.mem.eql(u8, src, "local") and !isRepoUrl(src))
            return cfg.fail(arena, diag, "source '{s}': give \"local\" or the http(s) URL of a Packages.adb (no spaces or quotes)", .{src});
        for (img.sources[0..k]) |earlier| if (std.mem.eql(u8, earlier, src))
            return cfg.fail(arena, diag, "source '{s}' is given twice", .{src});
    }
    if (try cfg.optString(arena, diag, root, "overlay")) |o| {
        if (o.len == 0 or std.mem.indexOfAny(u8, o, "\n\r") != null) return cfg.fail(arena, diag, "'overlay' must be a directory's path", .{});
        img.overlay = o;
    }
    if (try cfg.optString(arena, diag, root, "customize")) |c| {
        if (std.mem.trim(u8, c, " \t\r\n").len == 0) return cfg.fail(arena, diag, "'customize' is empty", .{});
        if (std.mem.indexOfScalar(u8, c, 0) != null) return cfg.fail(arena, diag, "'customize' may not contain a NUL", .{});
        img.customize = c;
    }
    if (root.get("docs")) |v| switch (v) {
        .boolean => |d| img.docs = d,
        else => return cfg.fail(arena, diag, "'docs' must be true or false", .{}),
    };
    if (try cfg.optString(arena, diag, root, "hostname")) |h| img.hostname = h;
    if (try cfg.optString(arena, diag, root, "autologin")) |u| img.autologin = u;
    if (try cfg.optString(arena, diag, root, "session")) |c| img.session = c;
    if (try cfg.optString(arena, diag, root, "console")) |c| img.console = c;
    if (root.get("console_vts")) |v| {
        if (v != .integer or v.integer < 2 or v.integer > 6) return cfg.fail(arena, diag, "'console_vts' must be a number from 2 to 6", .{});
        img.console_vts = @intCast(v.integer);
    }
    if (root.get("console_first")) |v| {
        if (v != .integer or v.integer < 2 or v.integer > 6) return cfg.fail(arena, diag, "'console_first' must be a number from 2 to 6 (tty1 stays on agetty)", .{});
        img.console_first = @intCast(v.integer);
    }
    if (!std.mem.eql(u8, img.console, "agetty") and !std.mem.eql(u8, img.console, "dkconsole"))
        return cfg.fail(arena, diag, "'console' must be \"agetty\" or \"dkconsole\"", .{});
    if (try cfg.optString(arena, diag, root, "login")) |l| img.login = l;
    if (try cfg.optString(arena, diag, root, "seat")) |v| img.seat = v;
    if (!std.mem.eql(u8, img.login, "console") and !std.mem.eql(u8, img.login, "greetd"))
        return cfg.fail(arena, diag, "'login' must be \"console\" or \"greetd\"", .{});
    if (try cfg.optString(arena, diag, root, "issue")) |t| img.issue = t;
    if (try cfg.optString(arena, diag, root, "target_issue")) |t| img.target_issue = t;
    if (try cfg.optString(arena, diag, root, "welcome")) |t| img.welcome = t;
    img.target_repositories = try cfg.optStrings(arena, diag, root, "target_repositories");
    if (std.mem.indexOf(u8, img.target_issue, "DKISSUE_EOF") != null) return cfg.fail(arena, diag, "'target_issue' may not contain DKISSUE_EOF", .{});
    for (img.target_repositories) |r| if (r.len == 0 or std.mem.indexOfAny(u8, r, "\n\r") != null or std.mem.indexOf(u8, r, "DKREPO_EOF") != null)
        return cfg.fail(arena, diag, "target_repositories: one non-empty line each, no newlines", .{});
    if (std.mem.indexOf(u8, img.issue, "DKISSUE_EOF") != null) return cfg.fail(arena, diag, "'issue' may not contain DKISSUE_EOF", .{});
    if (std.mem.indexOfAny(u8, img.session, "'\n") != null) return cfg.fail(arena, diag, "'session' may not contain quotes or newlines", .{});
    if (try cfg.optString(arena, diag, root, "label")) |l| img.label = l else {
        const up = try arena.dupe(u8, img.name);
        for (up) |*c| c.* = std.ascii.toUpper(c.*);
        img.label = up;
    }
    if (img.packages.len == 0) return cfg.fail(arena, diag, "'packages' is empty", .{});
    if (img.output.len == 0) return cfg.fail(arena, diag, "'output' is empty; give any of rootfs, tar, squashfs, iso", .{});
    for (img.output) |o| if (!contains(&known_outputs, o))
        return cfg.fail(arena, diag, "unknown output '{s}'; give any of rootfs, tar, squashfs, iso", .{o});
    if (contains(img.output, "iso") and !contains(img.packages, "live-initramfs"))
        return cfg.fail(arena, diag, "the iso output needs 'live-initramfs' in packages (the live system's initramfs)", .{});
    if (std.mem.eql(u8, img.name, "archive")) return cfg.fail(arena, diag, "name 'archive' is taken: out/archive/ keeps dated ISOs", .{});
    if (img.label.len > 32) return cfg.fail(arena, diag, "label '{s}' is longer than an ISO volume label (32)", .{img.label});
    for (img.repositories) |r| if (r.len == 0 or std.mem.indexOfAny(u8, r, "\n\r") != null or std.mem.indexOf(u8, r, "DKREPO_EOF") != null)
        return cfg.fail(arena, diag, "repositories: one non-empty line each, no newlines", .{});
    if (img.docs) for (img.exclude) |x| if (glob(x, "x-doc"))
        return cfg.fail(arena, diag, "docs = true installs -doc packages, but exclude pattern '{s}' matches them", .{x});
    for (img.unwanted) |u| {
        if (!plainWord(u)) return cfg.fail(arena, diag, "unwanted '{s}': only letters, digits, '-', '_', '.', '+'", .{u});
        if (contains(img.packages, u)) return cfg.fail(arena, diag, "package '{s}' is in both 'packages' and 'unwanted'", .{u});
    }
    for (img.packages) |p| for (img.exclude) |x| if (glob(x, p))
        return cfg.fail(arena, diag, "package '{s}' matches exclude pattern '{s}'", .{ p, x });
    // out/<name> is deleted and replaced by each successful run: ".." would be the build tree itself.
    for ([_][]const u8{ img.name, img.arch }) |s| if (!safeWord(s) or s[0] == '.' or s[0] == '-')
        return cfg.fail(arena, diag, "'{s}': a name or arch is letters, digits, '-', '_', '.', '+', and does not start with '.' or '-'", .{s});
    for ([_][]const []const u8{ img.packages, img.services, &.{ img.name, img.hostname, img.label } }) |list| for (list) |s| if (!plainWord(s))
        return cfg.fail(arena, diag, "'{s}': only letters, digits, '-', '_', '.', '+', and not starting with '-'", .{s});

    if (root.get("users")) |v| {
        const items = switch (v) {
            .array => |a| a.items.items,
            else => return cfg.fail(arena, diag, "'users' must be a list of [[users]] tables", .{}),
        };
        const users = try arena.alloc(User, items.len);
        for (items, users) |item, *u| {
            const t = switch (item) {
                .table => |t| t,
                else => return cfg.fail(arena, diag, "'users' must be a list of [[users]] tables", .{}),
            };
            try cfg.onlyKeys(arena, diag, t, &.{ "name", "groups", "password", "shell" }, "users");
            u.* = .{ .name = try cfg.reqString(arena, diag, t, "name"), .groups = try cfg.optStrings(arena, diag, t, "groups") };
            if (try cfg.optString(arena, diag, t, "password")) |p| u.password = p;
            if (try cfg.optString(arena, diag, t, "shell")) |s| u.shell = s;
            for ([_][]const []const u8{ &.{u.name}, u.groups }) |list| for (list) |s| if (!plainWord(s))
                return cfg.fail(arena, diag, "user '{s}': '{s}': only letters, digits, '-', '_', '.', '+'", .{ u.name, s });
            if (std.mem.indexOfAny(u8, u.password, "'\n") != null or std.mem.indexOfAny(u8, u.shell, "'\n ") != null)
                return cfg.fail(arena, diag, "user '{s}': password and shell may not contain quotes, spaces or newlines", .{u.name});
        }
        img.users = users;
    }
    if (img.autologin.len > 0) {
        if (!safeWord(img.autologin)) return cfg.fail(arena, diag, "autologin '{s}': only letters, digits, '-', '_', '.', '+'", .{img.autologin});
        for (img.users) |u| {
            if (std.mem.eql(u8, u.name, img.autologin)) break;
        } else return cfg.fail(arena, diag, "autologin '{s}' is not one of the [[users]]", .{img.autologin});
    }
    if (!std.mem.eql(u8, img.seat, "seatd") and !std.mem.eql(u8, img.seat, "elogind"))
        return cfg.fail(arena, diag, "seat '{s}': give \"seatd\" or \"elogind\"", .{img.seat});
    if (std.mem.eql(u8, img.login, "greetd")) {
        var listed = false;
        for (img.services) |sv| if (std.mem.eql(u8, sv, img.seat)) {
            listed = true;
        };
        if (!listed) return cfg.fail(arena, diag, "login = \"greetd\" with seat = \"{s}\": add \"{s}\" to services (greetd does not start the seat itself)", .{ img.seat, img.seat });
    }
    if (std.mem.eql(u8, img.login, "greetd") and img.autologin.len > 0 and img.session.len == 0)
        return cfg.fail(arena, diag, "login = \"greetd\" with 'autologin' needs 'session' (the command greetd starts for that user)", .{});
    return img;
}

const w = struct {
    fn add(a: Allocator, list: *std.ArrayList(u8), comptime fmt: []const u8, args: anytype) !void {
        try list.appendSlice(a, try std.fmt.allocPrint(a, fmt, args));
    }
};

/// `build` installs from the sources with no network: this tree's repository, and the cache of what
/// `dkbuild image --fetch` downloaded from the others. `fetch` resolves the same packages with the network on, into a
/// root that is thrown away, keeping every package it downloads (and the indexes) in the cache.
pub const Mode = enum { build, fetch };

/// apk's repository and cache options for the image's sources. Inside the sandbox /dkrepo is repo/<arch>/ and
/// /dkcache is cache/images/<arch>/. An image of the local repository alone is made as before: no cache at all.
fn repoArgs(arena: Allocator, img: Image, mode: Mode) Allocator.Error![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    for (img.sources) |src| {
        if (std.mem.eql(u8, src, "local")) {
            try out.appendSlice(arena, " --repository /dkrepo/Packages.adb");
        } else try w.add(arena, &out, " --repository '{s}'", .{src});
    }
    switch (mode) {
        .build => try out.appendSlice(arena, if (hasRemote(img)) " --no-network --cache-dir /dkcache" else " --no-network --no-cache"),
        .fetch => try out.appendSlice(arena, " --cache-dir /dkcache --cache-packages --update-cache --no-scripts"),
    }
    return out.items;
}

/// The whole script of an image made without `customize` or `--chroot` (also what the tests read): packages,
/// settings and overlay, outputs.
pub fn script(arena: Allocator, img: Image) Allocator.Error![]const u8 {
    var s: std.ArrayList(u8) = .empty;
    try packagesPart(arena, &s, img, .build);
    try configPart(arena, &s, img);
    try outputPart(arena, &s, img);
    return s.items;
}

/// The first run: the packages, then the image's settings and its overlay.
pub fn prepareScript(arena: Allocator, img: Image) Allocator.Error![]const u8 {
    var s: std.ArrayList(u8) = .empty;
    try packagesPart(arena, &s, img, .build);
    try configPart(arena, &s, img);
    return s.items;
}

/// `dkbuild image --fetch`: only the packages, with the network, into a root that is thrown away.
pub fn fetchScript(arena: Allocator, img: Image) Allocator.Error![]const u8 {
    var s: std.ArrayList(u8) = .empty;
    try packagesPart(arena, &s, img, .fetch);
    return s.items;
}

/// `dkbuild image --test`: run as the root of an overlay over the finished image (thrown away afterwards, so nothing
/// of it reaches the image): installs dktest with the image's own apk from the same repositories as the image, with
/// no network, and tests every installed package (docs/dktest.md). dktest's exit status is the step's: 1 a package
/// failed, 2 dktest could not run. The results are kept as /out/dktest.json, beside the image.
pub fn testScript(arena: Allocator, img: Image) Allocator.Error![]const u8 {
    var s: std.ArrayList(u8) = .empty;
    try s.appendSlice(arena,
        \\set -eu
        \\exec 2>&1
        \\echo '==> test: dktest over the finished root (in an overlay that is thrown away)'
        \\if [ ! -x /usr/bin/apk ]; then echo "error: --test installs dktest with the image's apk, and the image has none (add apk-tools)"; exit 2; fi
        \\
    );
    try w.add(arena, &s, "/usr/bin/apk add --quiet --repositories-file /dev/null --keys-dir /dkkeys{s} dktest\n", .{try repoArgs(arena, img, .build)});
    try s.appendSlice(arena,
        \\st=0
        \\dktest --json /out/dktest.json || st=$?
        \\case $st in
        \\0) echo '==> test: every package passed' ;;
        \\1) echo '==> test: packages failed (above; out/NAME/dktest.json)' ;;
        \\*) echo "==> test: dktest could not run (status $st)" ;;
        \\esac
        \\exit $st
        \\
    );
    return s.items;
}

/// The last run: what is made of the root.
pub fn outputScript(arena: Allocator, img: Image) Allocator.Error![]const u8 {
    var s: std.ArrayList(u8) = .empty;
    try outputPart(arena, &s, img);
    return s.items;
}

/// The script that makes the image, run in the sandbox. /target is the root
/// being made, /dkrepo the repository (read-only), /dkkeys the trusted keys,
/// /out the output directory.
fn packagesPart(arena: Allocator, s: *std.ArrayList(u8), img: Image, mode: Mode) Allocator.Error!void {
    try s.appendSlice(arena,
        \\set -eu
        \\# One stream, in order (the log, and `dkbuild image --verbose`).
        \\exec 2>&1
        \\# A root left by an earlier run holds files of other users, which only
        \\# this namespace may remove.
        \\find /target -mindepth 1 -delete
        \\echo '==> packages'
        \\mkdir -p /target/etc/apk/keys
        \\cp /dkkeys/*.pub /target/etc/apk/keys/
        \\
    );
    try w.add(arena, s, "apk add --root /target --initdb --arch {s} --keys-dir /target/etc/apk/keys{s}", .{ img.arch, try repoArgs(arena, img, mode) });
    for (img.packages) |p| try w.add(arena, s, " {s}", .{p});
    // `dkbuild image --test` installs dktest over the finished root with no network: it is downloaded with the rest
    if (mode == .fetch and !contains(img.packages, "dktest")) try s.appendSlice(arena, " dktest");
    if (std.mem.eql(u8, img.console, "dkconsole") and !contains(img.packages, "dkconsole")) try s.appendSlice(arena, " dkconsole");
    for (img.unwanted) |u| try w.add(arena, s, " '!{s}'", .{u});
    try s.appendSlice(arena, "\n");
    if (img.docs) {
        // what `unwanted` names stays out of the documentation packages too
        try s.appendSlice(arena, ": > /tmp/dk-unwanted\n");
        for (img.unwanted) |u| try w.add(arena, s, "echo '{s}' >> /tmp/dk-unwanted\n", .{u});
    }
    if (img.docs) try s.appendSlice(arena,
        \\echo '==> documentation'
        \\# the -doc package of each installed package that has one, from the repository's own list
        \\apk info --root /target -q | sort > /tmp/dk-installed
        \\
    );
    if (img.docs) {
        const ra = try repoArgs(arena, img, mode);
        try w.add(arena, s, "apk search --root /target --keys-dir /target/etc/apk/keys{s} -q '*-doc' | sort -u > /tmp/dk-alldocs\n", .{ra});
        try s.appendSlice(arena,
            \\docs=$(awk 'NR==FNR { i[$1] = 1; next } { b = $0; sub(/-doc$/, "", b) } (b in i) && !($0 in i) { print }' /tmp/dk-installed /tmp/dk-alldocs | grep -vxFf /tmp/dk-unwanted || true)
            \\
        );
        try w.add(arena, s, "[ -z \"$docs\" ] || apk add --root /target --keys-dir /target/etc/apk/keys{s} $docs\n", .{ra});
    }
}

/// The image's own settings over the installed packages: host name, repositories, services, users, consoles, login,
/// then the overlay.
fn configPart(arena: Allocator, s: *std.ArrayList(u8), img: Image) Allocator.Error!void {
    try w.add(arena, s, "echo '{s}' > /target/etc/hostname\n", .{img.hostname});
    // /etc/apk/repositories: the configured repositories, then the repository disc (commented out)
    try s.appendSlice(arena, "cat > /target/etc/apk/repositories <<'DKREPO_EOF'\n");
    for (img.repositories) |r| try w.add(arena, s, "{s}\n", .{r});
    try w.add(arena, s,
        \\# apk package repositories, one per line: a path to a Packages.adb, or a URL.
        \\#
        \\# FenrirOS repository disc (an ISO made by `dkbuild discs`, or its USB image), for
        \\# installing without a network: mount the disc, uncomment the line below, run
        \\# `apk update`. For example:
        \\#
        \\#     mkdir -p /mnt/cdrom && mount -o ro /dev/sr0 /mnt/cdrom
        \\#
        \\# (Every disc keeps it under data/; a directory filled by a disc's import.sh has apks/ without it.
        \\# One disc of a set of several has the whole index but only some of the packages.)
        \\# The @cdrom tag keeps the disc to packages you ask for with `apk add name@cdrom`;
        \\# remove the tag to make it an ordinary source for every package.
        \\#
        \\#@cdrom /mnt/cdrom/data/apks/{0s}/Packages.adb
        \\DKREPO_EOF
        \\
    , .{img.arch});

    try s.appendSlice(arena, "echo '==> services'\nmkdir -p /target/etc/dinit.d/boot.d\n");
    for (img.services) |sv| try w.add(arena, s,
        \\if [ -e /target/etc/dinit.d/{0s} ]; then ln -sfn ../{0s} /target/etc/dinit.d/boot.d/{0s}
        \\elif [ -e /target/usr/lib/dinit.d/{0s} ]; then ln -sfn /usr/lib/dinit.d/{0s} /target/etc/dinit.d/boot.d/{0s}
        \\else echo "error: service '{0s}' is in no installed package" >&2; exit 1; fi
        \\
    , .{sv});

    const greetd = std.mem.eql(u8, img.login, "greetd");
    if (img.session.len > 0 and !greetd) try w.add(arena, s,
        \\mkdir -p /target/etc/skel
        \\cat >> /target/etc/skel/.profile <<'EOF'
        \\# The desktop starts on the first console (dkbuild image: session).
        \\# Once only: a session may read this file again (dkde-session does).
        \\if [ "$(tty)" = /dev/tty1 ] && [ -z "${{WAYLAND_DISPLAY:-}}" ] && [ -z "${{SESSION_STARTED:-}}" ]; then
        \\    export SESSION_STARTED=1
        \\    exec {s}
        \\fi
        \\EOF
        \\
    , .{img.session});
    if (img.users.len > 0) try s.appendSlice(arena, "echo '==> users'\n");
    for (img.users) |u| {
        // useradd from the build machine, working on the image's /etc (-R).
        try w.add(arena, s, "useradd -R /target -m -s '{s}'", .{u.shell});
        if (u.groups.len > 0) try w.add(arena, s, " -G '{s}'", .{try std.mem.join(arena, ",", u.groups)});
        try w.add(arena, s, " '{s}'\n", .{u.name});
        if (std.mem.eql(u8, u.password, "empty")) {
            try w.add(arena, s, "usermod -R /target -p '' '{s}'\n", .{u.name});
        } else if (!std.mem.eql(u8, u.password, "locked")) {
            try w.add(arena, s, "usermod -R /target -p '{s}' '{s}'\n", .{ u.password, u.name });
        }
    }

    if (img.welcome.len > 0 and img.autologin.len > 0) try w.add(arena, s,
        \\echo '==> welcome'
        \\h=/target/home/{0s}
        \\mkdir -p "$h/Desktop" "$h/.config/autostart" "$h/.config/fenriros"
        \\cat > "$h/Desktop/How to install FenrirOS.txt" <<'DKWELCOME_EOF'
        \\{1s}
        \\DKWELCOME_EOF
        \\cat > "$h/.config/fenriros/welcome.sh" <<'DKWELCOME_EOF'
        \\#!/bin/sh
        \\# opens a terminal that prints the install instructions and stays open at a prompt
        \\if [ "${{1:-}}" = show ]; then
        \\    cat "$HOME/Desktop/How to install FenrirOS.txt"
        \\    exec "${{SHELL:-/bin/sh}}"
        \\fi
        \\for t in dkde-term qterminal konsole cosmic-term kitty foot; do
        \\    command -v "$t" >/dev/null 2>&1 && exec "$t" -e sh "$0" show
        \\done
        \\echo "no terminal to show the install instructions in" >&2
        \\DKWELCOME_EOF
        \\cat > "$h/.config/autostart/fenriros-welcome.desktop" <<'DKWELCOME_EOF'
        \\[Desktop Entry]
        \\Type=Application
        \\Name=How to install FenrirOS
        \\Exec=sh /home/{0s}/.config/fenriros/welcome.sh
        \\DKWELCOME_EOF
        \\chown -R "$(stat -c %u:%g "$h")" "$h/Desktop" "$h/.config"
        \\
    , .{ img.autologin, std.mem.trimEnd(u8, img.welcome, "\n") });

    if (std.mem.eql(u8, img.console, "dkconsole")) {
        // boot.d gets dkttyN in place of ttyN; tty1 (fixed in the boot service) and ttyS0 keep agetty
        try s.appendSlice(arena, "echo '==> console (dkconsole)'\n[ -x /target/usr/bin/dkconsole ] || { echo \"error: no /usr/bin/dkconsole (the package did not install it)\" >&2; exit 1; }\n");
        var n: u8 = img.console_first;
        while (n <= img.console_vts) : (n += 1) try w.add(arena, s,
            \\[ -f /target/usr/lib/dinit.d/dktty{0d} ] || [ -f /target/etc/dinit.d/dktty{0d} ] || {{ echo "error: no /usr/lib/dinit.d/dktty{0d} (the dkconsole package ships it)" >&2; exit 1; }}
            \\if grep -qx 'depends-ms: tty{0d}' /target/etc/dinit.d/boot; then echo "error: the boot service still starts tty{0d} itself: dinit-services 1-r19 or later is needed" >&2; exit 1; fi
            \\rm -f /target/etc/dinit.d/boot.d/tty{0d}
            \\ln -sfn /usr/lib/dinit.d/dktty{0d} /target/etc/dinit.d/boot.d/dktty{0d}
            \\
        , .{n});
    }
    if (img.issue.len > 0) try w.add(arena, s,
        \\echo '==> issue'
        \\cat > /target/etc/issue <<'DKISSUE_EOF'
        \\{s}
        \\DKISSUE_EOF
        \\
    , .{std.mem.trimEnd(u8, img.issue, "\n")});
    if (img.target_issue.len > 0 or img.target_repositories.len > 0) try s.appendSlice(arena, "mkdir -p /target/etc/dkinstaller\n");
    if (img.target_issue.len > 0) try w.add(arena, s,
        \\cat > /target/etc/dkinstaller/target-issue <<'DKISSUE_EOF'
        \\{s}
        \\DKISSUE_EOF
        \\
    , .{std.mem.trimEnd(u8, img.target_issue, "\n")});
    if (img.target_repositories.len > 0) {
        try s.appendSlice(arena, "cat > /target/etc/dkinstaller/target-repositories <<'DKREPO_EOF'\n");
        for (img.target_repositories) |r| try w.add(arena, s, "{s}\n", .{r});
        try s.appendSlice(arena, "DKREPO_EOF\n");
    }
    if (greetd) {
        try s.appendSlice(arena,
            \\echo '==> login (greetd)'
            \\[ -f /target/etc/greetd/config.toml ] || { echo "error: no /etc/greetd/config.toml (add the greetd package)" >&2; exit 1; }
            \\
        );
        // the greeter asks for a password: an empty one (the live user) must be accepted
        for (img.users) |u| if (std.mem.eql(u8, u.password, "empty")) {
            try s.appendSlice(arena,
                \\mkdir -p /target/etc/pam.d
                \\sed 's/^\(auth[[:space:]].*pam_unix\.so.*\)$/\1 nullok/' /target/usr/lib/pam.d/greetd > /target/etc/pam.d/greetd
                \\grep -q nullok /target/etc/pam.d/greetd || { echo "error: /usr/lib/pam.d/greetd has no pam_unix auth line to give nullok" >&2; exit 1; }
                \\
            );
            break;
        };
        if (std.mem.eql(u8, img.seat, "elogind")) try s.appendSlice(arena,
            \\[ -f /target/usr/lib/security/pam_elogind.so ] || { echo "error: seat = \"elogind\" but no pam_elogind.so (add the elogind package)" >&2; exit 1; }
            \\[ -f /target/etc/pam.d/greetd ] || { mkdir -p /target/etc/pam.d; cp /target/usr/lib/pam.d/greetd /target/etc/pam.d/greetd; }
            \\echo 'session  optional pam_elogind.so' >> /target/etc/pam.d/greetd
            \\
        );
        if (img.autologin.len > 0) try w.add(arena, s,
            \\cat >> /target/etc/greetd/config.toml <<'EOF'
            \\
            \\# The first session after boot starts without a login (dkbuild image: autologin).
            \\[initial_session]
            \\command = "{s}"
            \\user = "{s}"
            \\EOF
            \\
        , .{ try tomlEscaped(arena, img.session), img.autologin });
    }
    if (img.autologin.len > 0 and !greetd) try w.add(arena, s,
        \\echo '==> autologin'
        \\[ -f /target/etc/dinit.d/tty1 ] || cp /target/usr/lib/dinit.d/tty1 /target/etc/dinit.d/tty1 2>/dev/null || {{ echo "error: no /usr/lib/dinit.d/tty1 to log in on (add dinit-services)" >&2; exit 1; }}
        \\sed -i 's|^command = /sbin/agetty |command = /sbin/agetty --autologin {s} |' /target/etc/dinit.d/tty1
        \\
    , .{img.autologin});
    if (img.overlay.len > 0) try s.appendSlice(arena,
        \\echo '==> overlay'
        \\# the image's own files over the root; they become root's (the copy is made as root)
        \\cp -a --no-preserve=ownership /dkoverlay/. /target/
        \\
    );
}

/// What is made of the finished root: the outputs, then the root is removed unless it is one of them. After
/// `dkbuild image --chroot`, first the list of what changed in the shell (/dkmark is the time it started).
fn outputPart(arena: Allocator, s: *std.ArrayList(u8), img: Image) Allocator.Error!void {
    try s.appendSlice(arena,
        \\set -eu
        \\exec 2>&1
        \\if [ -e /dkmark ]; then
        \\    echo '==> changed in the --chroot shell (copy what should stay into the overlay; removed files are not listed)'
        \\    find /target -xdev \( -newer /dkmark -o -cnewer /dkmark \) ! -type d | sed 's|^/target||' | sort | tee /out/chroot-changes.txt
        \\fi
        \\
    );
    for (img.output) |o| {
        if (std.mem.eql(u8, o, "tar")) {
            try w.add(arena, s, "echo '==> tar'\ntar -C /target --numeric-owner --xattrs -cf - . | zstd -T0 -19 -q -o /out/{s}.tar.zst\n", .{img.name});
        } else if (std.mem.eql(u8, o, "squashfs")) {
            try w.add(arena, s, "echo '==> squashfs'\nmksquashfs /target /out/{s}.sfs -comp zstd -noappend -quiet\n", .{img.name});
        } else if (std.mem.eql(u8, o, "iso")) {
            // A hybrid BIOS + UEFI ISO booted by dklilo (its README's recipe):
            // the kernel and initramfs in the ISO 9660 part, the root as a
            // squashfs the live init mounts under a RAM overlay.
            try w.add(arena, s,
                \\echo '==> iso'
                \\t=/out/.iso-tree; img=/out/.iso-img
                \\rm -rf "$t" "$img"; mkdir -p "$t/boot/dklilo" "$t/live" "$img"
                \\k=$(ls /target/boot/vmlinuz-* 2>/dev/null | sort -V | tail -n1)
                \\[ -n "$k" ] || {{ echo "error: no kernel in /boot (add 'linux' to packages)" >&2; exit 1; }}
                \\# With ZFS, the live system boots the newest kernel ZFS's module is built for (linux-zfs beside linux),
                \\# or the installer could not make a pool: each kernel package's kernel-keep manifest names its image
                \\# and its module directory.
                \\if [ -e /target/usr/sbin/zpool ]; then
                \\    z=
                \\    for m in /target/usr/lib/kernel-keep/*.manifest; do
                \\        [ -f "$m" ] || continue
                \\        # not $img: that is the boot images' directory, used below
                \\        kimg=$(sed -n 's,^boot/\(vmlinuz-[^/]*\)$,\1,p' "$m")
                \\        rel=$(sed -n 's,^usr/lib/modules/\([^/]*\)/modules\.dep$,\1,p' "$m")
                \\        [ -n "$kimg" ] && [ -n "$rel" ] || continue
                \\        ls /target/usr/lib/modules/"$rel"/extra/zfs.ko* > /dev/null 2>&1 && z="$z /target/boot/$kimg"
                \\    done
                \\    [ -n "$z" ] || {{ echo "error: zfs is in the image, but no kernel has its module (zfs-kmod)" >&2; exit 1; }}
                \\    k=$(printf '%s\n' $z | sort -V | tail -n1)
                \\fi
                \\echo "live kernel: ${{k#/target/boot/}}"
                \\cp "$k" "$t/boot/vmlinuz"
                \\cp /target/usr/lib/live/initrd.img "$t/boot/initrd.img"
                \\# The installer's minimum disk size: what the root takes, unpacked.
                \\du -sb /target | cut -f1 > "$t/live/rootfs.size"
                \\# This ISO's own ID, on the disc and on every boot menu entry: the initramfs boots only the system
                \\# image that came with its kernel, never another ISO's that happens to be on some drive.
                \\buildid=$(cat /proc/sys/kernel/random/uuid)
                \\echo "$buildid" > "$t/live/build.id"
                \\# Which image this is, in the system (/etc/fenriros-image) and on the disc, so that a report of a
                \\# problem can name the exact ISO, whatever the file or USB stick is called.
                \\printf 'IMAGE={0s}\nBUILT=%s\nBUILD_ID=%s\n' "$DKIMAGE_STAMP" "$buildid" > /target/etc/fenriros-image
                \\cp /target/etc/fenriros-image "$t/live/image.info"
                \\mksquashfs /target "$t/live/rootfs.sfs" -comp zstd -noappend -quiet
                \\# The image's own dklilo: its boot loader goes onto the disc. The build machine's is
                \\# whatever its image was made with (DKRescue's 0.0.1 had no keyboard at a BIOS menu).
                \\dklilo=/target/usr/sbin/dklilo
                \\[ -x "$dklilo" ] || {{ echo "error: no /usr/sbin/dklilo in the image (add 'dklilo' to packages)" >&2; exit 1; }}
                \\"$dklilo" mkiso-images "$img"
                \\cp "$img/eltorito.bin" "$img/efiboot.img" "$t/boot/dklilo/"
                \\# The early microcode image (package cpu-microcode), if the image has it: listed before the initramfs in every entry, which
                \\# dklilo joins into one, and the kernel applies it before anything else runs.
                \\if [ -f /target/boot/microcode.img ]; then cp /target/boot/microcode.img "$t/boot/microcode.img"; fi
                \\cat > "$t/boot/dklilo.conf" <<'EOF'
                \\timeout = 50
                \\default = {0s}
                \\serial  = 0,115200
                \\
                \\image   = /boot/vmlinuz
                \\    label  = {0s}
                \\    append = "root=live:LABEL={1s} quiet fenriros.build=@BUILDID@"
                \\    initrd = /boot/initrd.img
                \\
                \\image   = /boot/vmlinuz
                \\    label  = {0s}-safe
                \\    append = "root=live:LABEL={1s} nomodeset fenriros.build=@BUILDID@"
                \\    initrd = /boot/initrd.img
                \\
                \\image   = /boot/vmlinuz
                \\    label  = {0s}-toram
                \\    append = "root=live:LABEL={1s} toram fenriros.build=@BUILDID@"
                \\    initrd = /boot/initrd.img
                \\
                \\image   = /boot/vmlinuz
                \\    label  = {0s}-serial
                \\    append = "root=live:LABEL={1s} console=tty0 console=ttyS0,115200 fenriros.build=@BUILDID@"
                \\    initrd = /boot/initrd.img
                \\
                \\image   = /boot/vmlinuz
                \\    label  = {0s}-text
                \\    append = "root=live:LABEL={1s} nosplash fenriros.text fenriros.build=@BUILDID@"
                \\    initrd = /boot/initrd.img
                \\
                \\image   = /boot/vmlinuz
                \\    label  = {0s}-storage
                \\    append = "root=live:LABEL={1s} nvme_core.default_ps_max_latency_us=0 pcie_aspm=off pcie_port_pm=off fenriros.build=@BUILDID@"
                \\    initrd = /boot/initrd.img
                \\EOF
                \\sed -i "s/@BUILDID@/$buildid/g" "$t/boot/dklilo.conf"
                \\if [ -f "$t/boot/microcode.img" ]; then
                \\    sed -i 's|^\( *\)initrd = /boot/initrd.img$|\1initrd = /boot/microcode.img\n\1initrd = /boot/initrd.img|' "$t/boot/dklilo.conf"
                \\fi
                \\xorriso -as mkisofs -R -V {1s} -o /out/{0s}.iso \
                \\    --grub2-mbr "$img/mbr.bin" \
                \\    -b boot/dklilo/eltorito.bin -no-emul-boot -boot-load-size 4 -boot-info-table \
                \\    -eltorito-alt-boot -e boot/dklilo/efiboot.img -no-emul-boot \
                \\    -append_partition 2 0xEF "$img/efiboot.img" -appended_part_as_gpt \
                \\    "$t"
                \\"$dklilo" isohybrid /out/{0s}.iso
                \\rm -rf "$t" "$img"
                \\
            , .{ img.name, img.label });
        }
    }
    // Only a rootfs output keeps the root on disk.
    if (!contains(img.output, "rootfs")) try s.appendSlice(arena, "find /target -mindepth 1 -delete\n");
}

pub const Options = struct {
    /// Project root (holds repo/, keys/, rootfs/, work/).
    root: []const u8,
    /// Show the image script's output (apk's "Installing <package>" lines,
    /// services, users, outputs) while it runs, not only in the log.
    verbose: bool = false,
    /// Also keep the ISO under a dated name in out/archive/ (see `keepDated`).
    dated: bool = false,
    /// `--tag TEXT` (implies `dated`): TEXT goes into the kept ISO's name, FenrirOS-v<release>-<name>-<tag>-<stamp>.iso. Only letters, digits and - _ . +.
    tag: []const u8 = "",
    /// The directory of the image file: a relative `overlay` is found from there.
    image_dir: []const u8 = ".",
    /// `--chroot`: a shell in the root on the terminal, after `customize` and before the outputs.
    chroot: bool = false,
    /// The caller's $TERM, for the --chroot shell.
    term: []const u8 = "",
    /// `--test`: dktest over the finished root before the outputs; a failure stops the image (`testScript`).
    test_root: bool = false,
};

/// The sandboxed runs that make one image. Each gets a fresh writable layer under `work`/<step>/, removed after it;
/// the image's root is the bind /target, which all of them share.
const Step = struct {
    lower: []const u8,
    work: []const u8,
    ids: ?sandbox.Ids,
    verbose: bool,
    net: bool = false,

    const Run = struct {
        binds: []const sandbox.Bind,
        env: []const []const u8,
        argv: []const []const u8,
        chroot: []const u8 = "",
        interactive: bool = false,
    };

    fn run(self: Step, arena: Allocator, io: std.Io, name: []const u8, r: Run, log: *std.ArrayList(u8)) !bool {
        const dir = try std.fs.path.join(arena, &.{ self.work, name });
        var sb: [3][]const u8 = undefined;
        for ([_][]const u8{ "upper", "work", "merged" }, &sb) |sub, *p| {
            const rel = try std.fs.path.join(arena, &.{ dir, sub });
            Dir.cwd().createDirPath(io, rel) catch return error.PrepareFailed;
            p.* = Dir.cwd().realPathFileAlloc(io, rel, arena) catch return error.PrepareFailed;
        }
        const ok = sandbox.run(arena, io, .{
            .lower = self.lower,
            .upper = sb[0],
            .work = sb[1],
            .merged = sb[2],
            .binds = r.binds,
            .env = r.env,
            .argv = r.argv,
            .ids = self.ids,
            .net = self.net,
            .echo = self.verbose and !r.interactive,
            .chroot = r.chroot,
            .interactive = r.interactive,
        }, log) catch false;
        sandbox.makeRemovable(io, sb[1]);
        Dir.cwd().deleteTree(io, dir) catch {};
        return ok;
    }

    /// `text` as /image.sh, run with the tool root's sh.
    fn script(self: Step, arena: Allocator, io: std.Io, name: []const u8, text: []const u8, binds: []const sandbox.Bind, env: []const []const u8, log: *std.ArrayList(u8)) !bool {
        const path = try std.fs.path.join(arena, &.{ self.work, try std.fmt.allocPrint(arena, "{s}.sh", .{name}) });
        Dir.cwd().writeFile(io, .{ .sub_path = path, .data = text }) catch return error.PrepareFailed;
        const abs = Dir.cwd().realPathFileAlloc(io, path, arena) catch return error.PrepareFailed;
        var all: std.ArrayList(sandbox.Bind) = .empty;
        try all.appendSlice(arena, binds);
        try all.append(arena, .{ .src = abs, .dst = "/image.sh", .read_only = true });
        return self.run(arena, io, name, .{ .binds = all.items, .env = env, .argv = &.{ "/usr/bin/sh", "/image.sh" } }, log);
    }
};

/// `dkbuild image --fetch`: downloads what the image needs from its other repositories (`sources` URLs) into
/// cache/images/<arch>/, with the indexes, so that `dkbuild image` makes it with no network (docs/custom-images.md).
/// apk resolves the whole package list against every source, as the image will, in a root that is thrown away;
/// packages of this tree's repository are kept in the cache too, which costs only space. Run it again when the
/// image file changes or the other repositories have newer packages.
pub fn fetch(arena: Allocator, io: std.Io, img: Image, opts: Options) !void {
    if (!hasRemote(img)) {
        std.debug.print("image {s} takes every package from this tree's repository: nothing to download\n", .{img.name});
        return;
    }
    const cache = try std.fs.path.join(arena, &.{ opts.root, "cache", "images", img.arch });
    const work = try std.fs.path.join(arena, &.{ opts.root, "work", try std.fmt.allocPrint(arena, "image-{s}-fetch", .{img.name}) });
    const ids = sandbox.subIds(arena, io);
    if (!removeImageDir(arena, io, opts.root, work, ids)) {
        std.debug.print("error: cannot remove {s}, left by an earlier run\n", .{work});
        return error.PrepareFailed;
    }
    const scratch_root = try std.fs.path.join(arena, &.{ work, "root" });
    for ([_][]const u8{ cache, scratch_root }) |d| Dir.cwd().createDirPath(io, d) catch return error.PrepareFailed;
    var binds: std.ArrayList(sandbox.Bind) = .empty;
    const real = struct {
        fn of(a: Allocator, i: std.Io, path: []const u8) ![]const u8 {
            return Dir.cwd().realPathFileAlloc(i, path, a) catch {
                std.debug.print("error: {s} is missing\n", .{path});
                return error.PrepareFailed;
            };
        }
    };
    try binds.append(arena, .{ .src = try real.of(arena, io, scratch_root), .dst = "/target" });
    try binds.append(arena, .{ .src = try real.of(arena, io, cache), .dst = "/dkcache" });
    try binds.append(arena, .{ .src = try real.of(arena, io, try std.fs.path.join(arena, &.{ opts.root, "keys" })), .dst = "/dkkeys", .read_only = true });
    if (contains(img.sources, "local"))
        try binds.append(arena, .{ .src = try real.of(arena, io, try std.fs.path.join(arena, &.{ opts.root, "repo", img.arch })), .dst = "/dkrepo", .read_only = true });
    // the host's name servers, for the repositories' host names (the tool root has none)
    if (Dir.cwd().realPathFileAlloc(io, "/etc/resolv.conf", arena)) |rc| try binds.append(arena, .{ .src = rc, .dst = "/etc/resolv.conf", .read_only = true }) else |_| {}
    std.debug.print("==> downloading the packages of image {s} into {s}\n", .{ img.name, cache });
    var log: std.ArrayList(u8) = .empty;
    const step: Step = .{ .lower = try real.of(arena, io, try sandbox.imageToolRoot(arena, io, opts.root)), .work = work, .ids = ids, .verbose = opts.verbose, .net = true };
    const ok = try step.script(arena, io, "fetch", try fetchScript(arena, img), binds.items, &.{ "PATH=/usr/bin:/usr/sbin:/bin:/sbin", "HOME=/root" }, &log);
    _ = removeImageDir(arena, io, opts.root, work, ids);
    if (!ok) {
        const tail_start = if (log.items.len > 3000) log.items.len - 3000 else 0;
        std.debug.print("{s}\nerror: downloading for image {s} failed (the cache keeps what it had)\n", .{ log.items[tail_start..], img.name });
        return error.BuildFailed;
    }
    std.debug.print("    done; `dkbuild image` now makes {s} with no network\n", .{img.name});
}

/// The time an image is made, YYYYMMDD-HHMM in the build machine's time zone: in the ISO (/etc/fenriros-image,
/// live/image.info) and, with `--date`, in the kept copy's name.
fn timeStamp(arena: Allocator, io: std.Io) ![]const u8 {
    const r = std.process.run(arena, io, .{ .argv = &.{ "date", "+%Y%m%d-%H%M" } }) catch return error.PrepareFailed;
    const s = std.mem.trim(u8, r.stdout, " \n");
    if (r.term != .exited or r.term.exited != 0 or s.len != 13 or !safeWord(s)) return error.PrepareFailed;
    return s;
}

/// The release number in the kept ISOs' names (FenrirOS-v<release>-<name>-<stamp>.iso): the first line of the file
/// RELEASE at the top of the tree, "0" when there is none (before 1.0 it stays 0). Only letters, digits and - _ . +.
fn releaseNumber(arena: Allocator, io: std.Io, root: []const u8) ![]const u8 {
    const path = try std.fmt.allocPrint(arena, "{s}/RELEASE", .{root});
    const data = Dir.cwd().readFileAlloc(io, path, arena, .limited(64)) catch |err| switch (err) {
        error.FileNotFound => return "0",
        else => return error.ArchiveFailed,
    };
    const line = std.mem.trim(u8, data[0 .. std.mem.indexOfScalar(u8, data, '\n') orelse data.len], " \t\r");
    if (!safeWord(line)) return error.ArchiveFailed;
    return line;
}

/// Keeps out/<name>/<name>.iso as out/archive/FenrirOS-v<release>-<name>-<stamp>.iso, with its .sha256 and the image's log beside it,
/// so that one exact ISO can still be named after later builds have replaced out/<name>/. A hard link, so it costs
/// no space while out/<name>/ holds the same ISO (a copy where links do not work). Nothing is ever written over: a
/// second ISO of the same minute gets "-2". Returns the kept ISO's path.
fn keepDated(arena: Allocator, io: std.Io, root: []const u8, name: []const u8, tag: []const u8, stamp: []const u8) ![]const u8 {
    if (tag.len > 0 and !safeWord(tag)) return error.ArchiveFailed;
    const tagpart = if (tag.len > 0) try std.fmt.allocPrint(arena, "-{s}", .{tag}) else "";
    const dir = try std.fs.path.join(arena, &.{ root, "out", "archive" });
    Dir.cwd().createDirPath(io, dir) catch return error.ArchiveFailed;
    const made = try std.fmt.allocPrint(arena, "{s}/out/{s}/{s}.iso", .{ root, name, name });
    const release = try releaseNumber(arena, io, root);
    var n: u8 = 1;
    const base, const iso = while (n < 100) : (n += 1) {
        const base = if (n == 1) try std.fmt.allocPrint(arena, "FenrirOS-v{s}-{s}{s}-{s}", .{ release, name, tagpart, stamp }) else try std.fmt.allocPrint(arena, "FenrirOS-v{s}-{s}{s}-{s}-{d}", .{ release, name, tagpart, stamp, n });
        const iso = try std.fmt.allocPrint(arena, "{s}/{s}.iso", .{ dir, base });
        _ = Dir.cwd().statFile(io, iso, .{ .follow_symlinks = false }) catch |err| switch (err) {
            error.FileNotFound => break .{ base, iso },
            else => return error.ArchiveFailed,
        };
    } else return error.ArchiveFailed;
    if (!runs(arena, io, &.{ "ln", "--", made, iso }) and !runs(arena, io, &.{ "cp", "--", made, iso })) return error.ArchiveFailed;
    const sum = std.process.run(arena, io, .{ .argv = &.{ "sha256sum", "--", iso } }) catch return error.ArchiveFailed;
    if (sum.term != .exited or sum.term.exited != 0 or sum.stdout.len < 64) return error.ArchiveFailed;
    // the line `sha256sum -c` reads, naming the file without its directory
    Dir.cwd().writeFile(io, .{
        .sub_path = try std.fmt.allocPrint(arena, "{s}.sha256", .{iso}),
        .data = try std.fmt.allocPrint(arena, "{s}  {s}.iso\n", .{ sum.stdout[0..64], base }),
    }) catch return error.ArchiveFailed;
    if (!runs(arena, io, &.{ "cp", "--", try std.fmt.allocPrint(arena, "{s}/out/{s}/image.log", .{ root, name }), try std.fmt.allocPrint(arena, "{s}/{s}.log", .{ dir, base }) })) return error.ArchiveFailed;
    return iso;
}

fn runs(arena: Allocator, io: std.Io, argv: []const []const u8) bool {
    const r = std.process.run(arena, io, .{ .argv = argv }) catch return false;
    return r.term == .exited and r.term.exited == 0;
}

/// Deletes an image's directory and says whether it is gone. In a `rootfs` output, users' homes and service
/// accounts' files belong to the caller's sub-ids, which the caller cannot remove: what is left after an ordinary
/// delete is emptied by a sandbox with the same ids mapped, given that one directory.
fn removeImageDir(arena: Allocator, io: std.Io, root: []const u8, path: []const u8, ids: ?sandbox.Ids) bool {
    const st = Dir.cwd().statFile(io, path, .{ .follow_symlinks = false }) catch return true;
    if (st.kind != .directory) { // a link here is removed, never followed
        Dir.cwd().deleteFile(io, path) catch return false;
        return true;
    }
    _ = std.process.run(arena, io, .{ .argv = &.{ "chmod", "-R", "u+rwX", "--", path } }) catch {};
    Dir.cwd().deleteTree(io, path) catch {};
    _ = Dir.cwd().statFile(io, path, .{ .follow_symlinks = false }) catch return true;
    const map = ids orelse return false;
    const lower = Dir.cwd().realPathFileAlloc(io, sandbox.imageToolRoot(arena, io, root) catch return false, arena) catch return false;
    const victim = Dir.cwd().realPathFileAlloc(io, path, arena) catch return false;
    const scratch = std.fs.path.join(arena, &.{ root, "work", "image-remove" }) catch return false;
    var sb: [3][]const u8 = undefined;
    for ([_][]const u8{ "upper", "work", "merged" }, &sb) |name, *d| {
        const rel = std.fs.path.join(arena, &.{ scratch, name }) catch return false;
        Dir.cwd().createDirPath(io, rel) catch return false;
        d.* = Dir.cwd().realPathFileAlloc(io, rel, arena) catch return false;
    }
    var log: std.ArrayList(u8) = .empty;
    _ = sandbox.run(arena, io, .{
        .lower = lower,
        .upper = sb[0],
        .work = sb[1],
        .merged = sb[2],
        .binds = &.{.{ .src = victim, .dst = "/victim" }},
        .env = &.{"PATH=/usr/bin:/bin"},
        .argv = &.{ "/usr/bin/find", "/victim", "-mindepth", "1", "-delete" },
        .ids = map,
    }, &log) catch {};
    sandbox.makeRemovable(io, sb[1]);
    Dir.cwd().deleteTree(io, scratch) catch {};
    Dir.cwd().deleteTree(io, path) catch {};
    _ = Dir.cwd().statFile(io, path, .{ .follow_symlinks = false }) catch return true;
    return false;
}

pub fn build(arena: Allocator, io: std.Io, img: Image, opts: Options) !void {
    // The image is made in out/.<name>.new and replaces out/<name> only when it
    // succeeds: a failed run leaves the last good ISO where it was.
    const final_rel = try std.fs.path.join(arena, &.{ opts.root, "out", img.name });
    const out_rel = try std.fs.path.join(arena, &.{ opts.root, "out", try std.fmt.allocPrint(arena, ".{s}.new", .{img.name}) });
    const target_rel = try std.fs.path.join(arena, &.{ out_rel, "rootfs" });
    const work = try std.fs.path.join(arena, &.{ opts.root, "work", try std.fmt.allocPrint(arena, "image-{s}", .{img.name}) });
    // the previous image, once the new one has taken its place
    const old_rel = try std.fs.path.join(arena, &.{ opts.root, "out", try std.fmt.allocPrint(arena, ".{s}.old", .{img.name}) });
    // The swap renames out/<name>, and the work directory is emptied: a link in either place would be moved aside, or its
    // target emptied, and a plain directory put on the link's own disk.
    for ([_][]const u8{ final_rel, work }) |d| {
        if (Dir.cwd().statFile(io, d, .{ .follow_symlinks = false })) |st| {
            if (st.kind == .sym_link) {
                std.debug.print("error: {s} is a link; point its target at a new directory yourself, or remove the link first\n", .{d});
                return error.PrepareFailed;
            }
        } else |_| {}
    }
    const may_own = sandbox.subIds(arena, io);
    // Start from nothing: an unfinished earlier attempt is removed.
    for ([_][]const u8{ out_rel, work, old_rel }) |d| if (!removeImageDir(arena, io, opts.root, d, may_own)) {
        std.debug.print("error: cannot remove {s}, left by an earlier run\n", .{d});
        return error.PrepareFailed;
    };
    Dir.cwd().createDirPath(io, target_rel) catch return error.PrepareFailed;
    var abs: [6][]const u8 = undefined;
    // An image made only from other repositories needs no repository of this tree (abs[2] then repeats keys/, unused).
    const local = contains(img.sources, "local");
    const rels = [_][]const u8{
        target_rel,
        out_rel,
        if (local) try std.fs.path.join(arena, &.{ opts.root, "repo", img.arch }) else try std.fs.path.join(arena, &.{ opts.root, "keys" }),
        try std.fs.path.join(arena, &.{ opts.root, "keys" }),
        try sandbox.imageToolRoot(arena, io, opts.root),
        work,
    };
    Dir.cwd().createDirPath(io, work) catch return error.PrepareFailed;
    for (rels, &abs) |r, *a| a.* = Dir.cwd().realPathFileAlloc(io, r, arena) catch {
        std.debug.print("error: {s} is missing\n", .{r});
        return error.PrepareFailed;
    };
    if (opts.dated and !contains(img.output, "iso")) {
        std.debug.print("error: --date is for an ISO, and image {s} makes none\n", .{img.name});
        return error.PrepareFailed;
    }
    const stamp = timeStamp(arena, io) catch {
        std.debug.print("error: cannot read the time with `date`\n", .{});
        return error.PrepareFailed;
    };

    // Files owned by users other than root (a user's home, a package's
    // service account) need the caller's sub-ids mapped too.
    const ids = sandbox.subIds(arena, io);
    if (ids == null and img.users.len > 0) {
        std.debug.print("error: image {s} makes users, whose files need sub-ids: give your user a range in /etc/subuid and /etc/subgid and install newuidmap/newgidmap (Ubuntu: uidmap)\n", .{img.name});
        return error.PrepareFailed;
    }
    var binds: std.ArrayList(sandbox.Bind) = .empty;
    try binds.appendSlice(arena, &.{
        .{ .src = abs[0], .dst = "/target" },
        .{ .src = abs[1], .dst = "/out" },
        .{ .src = abs[3], .dst = "/dkkeys", .read_only = true },
    });
    if (local) try binds.append(arena, .{ .src = abs[2], .dst = "/dkrepo", .read_only = true });
    // Packages from other repositories come only from the cache `dkbuild image --fetch` filled: no network here.
    if (hasRemote(img)) {
        const cache = try std.fs.path.join(arena, &.{ opts.root, "cache", "images", img.arch });
        const cache_abs = Dir.cwd().realPathFileAlloc(io, cache, arena) catch {
            std.debug.print("error: image {s} takes packages from other repositories, and none are downloaded yet: run `dkbuild image --fetch` with this file first (it fills {s})\n", .{ img.name, cache });
            return error.PrepareFailed;
        };
        // writable: apk opens its cache for writing even when it downloads nothing (--no-network)
        try binds.append(arena, .{ .src = cache_abs, .dst = "/dkcache" });
    }
    if (img.overlay.len > 0) {
        const o = if (std.fs.path.isAbsolute(img.overlay)) img.overlay else try std.fs.path.join(arena, &.{ opts.image_dir, img.overlay });
        const st = Dir.cwd().statFile(io, o, .{}) catch {
            std.debug.print("error: overlay {s} is missing\n", .{o});
            return error.PrepareFailed;
        };
        if (st.kind != .directory) {
            std.debug.print("error: overlay {s} is not a directory\n", .{o});
            return error.PrepareFailed;
        }
        try binds.append(arena, .{ .src = Dir.cwd().realPathFileAlloc(io, o, arena) catch return error.PrepareFailed, .dst = "/dkoverlay", .read_only = true });
    }

    std.debug.print("==> image {s} ({d} package(s) asked for)\n", .{ img.name, img.packages.len });
    if (opts.verbose) for (img.packages) |p| std.debug.print("    {s}\n", .{p});
    const env_img: []const []const u8 = &.{ "PATH=/usr/bin:/usr/sbin:/bin:/sbin", "HOME=/root", try std.fmt.allocPrint(arena, "DKIMAGE_STAMP={s}", .{stamp}) };
    var log: std.ArrayList(u8) = .empty;
    const step: Step = .{ .lower = abs[4], .work = work, .ids = ids, .verbose = opts.verbose };

    // 1. packages, the image's settings and its overlay
    var ok = try step.script(arena, io, "prepare", try prepareScript(arena, img), binds.items, env_img, &log);
    // 2. customize: the image's commands, run in its root as a system
    if (ok and (img.customize.len > 0 or opts.chroot or opts.test_root)) {
        // both run the image's own shell
        const sh = try std.fs.path.join(arena, &.{ abs[0], "usr", "bin", "sh" });
        Dir.cwd().access(io, sh, .{}) catch {
            const msg = "error: customize, --chroot and --test run the image's /bin/sh, and the image has none (add dash, or bash, to packages)\n";
            try log.appendSlice(arena, msg);
            std.debug.print("{s}", .{msg});
            ok = false;
        };
    }
    if (ok and img.customize.len > 0) {
        try log.appendSlice(arena, "==> customize\n");
        if (opts.verbose) std.debug.print("==> customize\n", .{});
        ok = try step.run(arena, io, "customize", .{
            .binds = binds.items,
            .env = &.{ "PATH=/usr/bin:/usr/sbin:/bin:/sbin", "HOME=/root", "TERM=dumb", "LANG=C.UTF-8" },
            .argv = &.{ "/bin/sh", "-e", "-c", img.customize },
            .chroot = "/target",
        }, &log);
    }
    // 3. --chroot: a shell in the root, on the terminal; what it changes is listed afterwards
    var mark: ?[]const u8 = null;
    if (ok and opts.chroot) {
        const m = try std.fs.path.join(arena, &.{ abs[5], "chroot.mark" });
        Dir.cwd().writeFile(io, .{ .sub_path = m, .data = "" }) catch return error.PrepareFailed;
        mark = m;
        std.debug.print(
            \\==> a shell in image {s}'s root (as root). Change what you like; nothing here is kept in the image file.
            \\    exit (or Ctrl-D): go on and make the image, with the files that changed listed (out/{s}/chroot-changes.txt)
            \\    touch /ABORT-IMAGE; exit: stop without making it (out/{s}/ stays as it was)
            \\
        , .{ img.name, img.name, img.name });
        const term_env = try std.fmt.allocPrint(arena, "TERM={s}", .{if (opts.term.len > 0) opts.term else "linux"});
        _ = try step.run(arena, io, "chroot", .{
            .binds = binds.items,
            .env = &.{ "PATH=/usr/bin:/usr/sbin:/bin:/sbin", "HOME=/root", term_env, "LANG=C.UTF-8", try std.fmt.allocPrint(arena, "PS1=[{s} chroot] # ", .{img.name}) },
            // no job control (+m): the shell shares dkbuild's session and is not its leader
            .argv = &.{ "/bin/sh", "-c", "if [ -x /bin/bash ]; then exec /bin/bash --norc -i +m; fi; exec /bin/sh -i +m" },
            .chroot = "/target",
            .interactive = true,
        }, &log);
        const abort_file = try std.fs.path.join(arena, &.{ abs[0], "ABORT-IMAGE" });
        if (Dir.cwd().statFile(io, abort_file, .{ .follow_symlinks = false })) |_| {
            std.debug.print("==> /ABORT-IMAGE found: the image is not made\n", .{});
            try log.appendSlice(arena, "==> stopped in the --chroot shell (/ABORT-IMAGE)\n");
            ok = false;
        } else |_| {}
    }
    // 4. --test: dktest in an overlay over the finished root (its upper layer, with dktest in it, is thrown away)
    if (ok and opts.test_root) {
        if (opts.verbose) std.debug.print("==> test\n", .{});
        const tstep: Step = .{ .lower = abs[0], .work = work, .ids = ids, .verbose = opts.verbose };
        var tbinds: std.ArrayList(sandbox.Bind) = .empty;
        for (binds.items) |b| if (!std.mem.eql(u8, b.dst, "/target")) try tbinds.append(arena, b);
        const text = try testScript(arena, img);
        const path = try std.fs.path.join(arena, &.{ work, "test.sh" });
        Dir.cwd().writeFile(io, .{ .sub_path = path, .data = text }) catch return error.PrepareFailed;
        try tbinds.append(arena, .{ .src = Dir.cwd().realPathFileAlloc(io, path, arena) catch return error.PrepareFailed, .dst = "/dktest.sh", .read_only = true });
        // the image's own shell runs it: dash or bash must be in packages, as for customize
        ok = try tstep.run(arena, io, "test", .{
            .binds = tbinds.items,
            .env = &.{ "PATH=/usr/bin:/usr/sbin:/bin:/sbin", "HOME=/root", "TERM=dumb", "LANG=C.UTF-8" },
            .argv = &.{ "/bin/sh", "/dktest.sh" },
        }, &log);
        if (!ok) std.debug.print("==> test: dktest found problems in the image; it is not made (the log has dktest's report)\n", .{});
    }
    // 5. the outputs
    if (ok) {
        var out_binds: std.ArrayList(sandbox.Bind) = .empty;
        try out_binds.appendSlice(arena, binds.items);
        if (mark) |m| try out_binds.append(arena, .{ .src = m, .dst = "/dkmark", .read_only = true });
        ok = try step.script(arena, io, "output", try outputScript(arena, img), out_binds.items, env_img, &log);
    }
    Dir.cwd().deleteTree(io, work) catch {};
    if (!ok) {
        // The log goes beside the old image, which stays.
        const logpath = try std.fmt.allocPrint(arena, "{s}-failed.log", .{final_rel});
        Dir.cwd().writeFile(io, .{ .sub_path = logpath, .data = log.items }) catch {};
        _ = removeImageDir(arena, io, opts.root, out_rel, ids);
        const tail_start = if (log.items.len > 2000) log.items.len - 2000 else 0;
        std.debug.print("{s}\nerror: image {s} failed; log: {s} (out/{s}/ is unchanged)\n", .{ log.items[tail_start..], img.name, logpath, img.name });
        if (std.mem.indexOf(u8, log.items, "masked in: --no-network") != null)
            std.debug.print("hint: a package is not in the cache of downloaded packages (the image file changed, or a repository has newer ones): run `dkbuild image --fetch` with this file, then make the image again\n", .{});
        return error.BuildFailed;
    }
    const logpath = try std.fmt.allocPrint(arena, "{s}/image.log", .{out_rel});
    Dir.cwd().writeFile(io, .{ .sub_path = logpath, .data = log.items }) catch {};
    if (!contains(img.output, "rootfs")) _ = removeImageDir(arena, io, opts.root, target_rel, ids);
    // Succeeded: the new image replaces the old one. The old one is moved aside first and removed afterwards, so
    // that nothing of it is lost unless the new one is in place.
    const had_one = if (Dir.cwd().rename(final_rel, Dir.cwd(), old_rel, io)) |_| true else |err| switch (err) {
        error.FileNotFound => false,
        else => {
            std.debug.print("error: cannot move the old {s} aside: {s}\n", .{ final_rel, @errorName(err) });
            return error.BuildFailed;
        },
    };
    Dir.cwd().rename(out_rel, Dir.cwd(), final_rel, io) catch |err| {
        if (had_one) Dir.cwd().rename(old_rel, Dir.cwd(), final_rel, io) catch {};
        std.debug.print("error: cannot move {s} to {s}: {s}\n", .{ out_rel, final_rel, @errorName(err) });
        return error.BuildFailed;
    };
    if (had_one and !removeImageDir(arena, io, opts.root, old_rel, ids)) std.debug.print("warning: the previous image is left at {s}\n", .{old_rel});
    Dir.cwd().deleteFile(io, try std.fmt.allocPrint(arena, "{s}-failed.log", .{final_rel})) catch {};
    std.debug.print("    made", .{});
    for (img.output) |o| {
        if (std.mem.eql(u8, o, "rootfs")) std.debug.print(" {s}/rootfs/", .{final_rel});
        if (std.mem.eql(u8, o, "tar")) std.debug.print(" {s}/{s}.tar.zst", .{ final_rel, img.name });
        if (std.mem.eql(u8, o, "squashfs")) std.debug.print(" {s}/{s}.sfs", .{ final_rel, img.name });
        if (std.mem.eql(u8, o, "iso")) std.debug.print(" {s}/{s}.iso", .{ final_rel, img.name });
    }
    std.debug.print("; log: {s}/image.log\n", .{final_rel});
    if (opts.dated or opts.tag.len > 0) {
        const kept = keepDated(arena, io, opts.root, img.name, opts.tag, stamp) catch |err| switch (err) {
            error.OutOfMemory => return err,
            else => {
                std.debug.print("error: the image was made, but its dated copy could not be kept in {s}/out/archive/\n", .{opts.root});
                return error.BuildFailed;
            },
        };
        std.debug.print("    kept as {s}\n", .{kept});
    }
}

fn contains(hay: []const []const u8, needle: []const u8) bool {
    for (hay) |h| if (std.mem.eql(u8, h, needle)) return true;
    return false;
}

/// `s` as the inside of a TOML basic string.
fn tomlEscaped(arena: Allocator, s: []const u8) Allocator.Error![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    for (s) |c| {
        if (c == '"' or c == '\\') try out.append(arena, '\\');
        try out.append(arena, c);
    }
    return out.items;
}

/// A word that is given to a command as an argument: never read as an option (a "package" `--allow-untrusted`
/// would turn signature checking off).
/// An http(s) URL apk can be given as a repository: no white space or quotes, which would end it in a command line.
fn isRepoUrl(s: []const u8) bool {
    if (!std.mem.startsWith(u8, s, "https://") and !std.mem.startsWith(u8, s, "http://")) return false;
    if (s.len < 12) return false;
    for (s) |c| if (c <= ' ' or c == '\'' or c == '"' or c == '\\' or c == '`' or c == '$' or c >= 0x7f) return false;
    return true;
}

/// Whether the image takes packages from any repository other than this tree's.
pub fn hasRemote(img: Image) bool {
    for (img.sources) |src| if (!std.mem.eql(u8, src, "local")) return true;
    return false;
}

fn plainWord(s: []const u8) bool {
    return safeWord(s) and s[0] != '-';
}

fn safeWord(s: []const u8) bool {
    if (s.len == 0) return false;
    for (s) |c| switch (c) {
        'a'...'z', 'A'...'Z', '0'...'9', '-', '_', '.', '+' => {},
        else => return false,
    };
    return true;
}

/// `*` matches any run of characters.
fn glob(pat: []const u8, s: []const u8) bool {
    if (pat.len == 0) return s.len == 0;
    if (pat[0] == '*') {
        var i: usize = 0;
        while (i <= s.len) : (i += 1) if (glob(pat[1..], s[i..])) return true;
        return false;
    }
    return s.len > 0 and s[0] == pat[0] and glob(pat[1..], s[1..]);
}

test "image files parse; bad outputs, excluded packages and odd names are refused" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    var diag: Diagnostic = .{};
    const img = try parse(a,
        \\name = "fenriros"
        \\packages = ["base", "hyprland"]
        \\exclude = ["*-devel"]
        \\services = ["udevd", "seatd"]
        \\output = ["rootfs", "tar"]
        \\[[users]]
        \\name = "fenrir"
        \\groups = ["wheel", "video"]
        \\
    , &diag);
    try std.testing.expectEqualStrings("x86_64", img.arch);
    try std.testing.expectEqualStrings("wheel", img.users[0].groups[0]);
    try std.testing.expectEqualStrings("locked", img.users[0].password);
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"img\"]\n", &diag));
    try std.testing.expectEqualStrings("unknown output 'img'; give any of rootfs, tar, squashfs, iso", diag.message);
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"iso\"]\n", &diag));
    try std.testing.expectEqualStrings("the iso output needs 'live-initramfs' in packages (the live system's initramfs)", diag.message);
    const live = try parse(a, "name = \"base\"\npackages = [\"linux\", \"live-initramfs\"]\noutput = [\"iso\"]\n", &diag);
    try std.testing.expectEqualStrings("BASE", live.label);
    const ls = try script(a, live);
    try std.testing.expect(std.mem.indexOf(u8, ls, "root=live:LABEL=BASE quiet") != null);
    try std.testing.expect(std.mem.indexOf(u8, ls, "-V BASE -o /out/base.iso") != null);
    // the boot loader written to the disc is the image's, never the build machine's (a bare `dklilo`)
    try std.testing.expect(std.mem.indexOf(u8, ls, "\ndklilo=/target/usr/sbin/dklilo\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, ls, "\n\"$dklilo\" mkiso-images ") != null);
    try std.testing.expect(std.mem.indexOf(u8, ls, "\n\"$dklilo\" isohybrid /out/base.iso\n") != null);
    // img is the boot images' directory from its first line to mkiso-images: nothing in between assigns it again
    const img_set = std.mem.indexOf(u8, ls, "img=/out/.iso-img").?;
    const mkiso = std.mem.indexOf(u8, ls, "mkiso-images \"$img\"").?;
    try std.testing.expect(std.mem.indexOf(u8, ls[img_set + 1 .. mkiso], " img=") == null);
    // the early microcode image goes in front of the initramfs of every boot entry, when the image has it
    try std.testing.expect(std.mem.indexOf(u8, ls, "/target/boot/microcode.img") != null);
    try std.testing.expect(std.mem.indexOf(u8, ls, "initrd = /boot/microcode.img") != null);
    try std.testing.expect(std.mem.indexOf(u8, ls, "\ndklilo ") == null);
    // the optional entry that copies the system into RAM (live-initramfs' init reads `toram`); never the default
    try std.testing.expect(std.mem.indexOf(u8, ls, "label  = base-toram\n    append = \"root=live:LABEL=BASE toram fenriros.build=@BUILDID@\"") != null);
    try std.testing.expect(std.mem.indexOf(u8, ls, "default = base\n") != null);
    // the disc and every menu entry carry the same new ID
    try std.testing.expect(std.mem.indexOf(u8, ls, "\necho \"$buildid\" > \"$t/live/build.id\"\n") != null);
    try std.testing.expectEqual(@as(usize, 6), std.mem.count(u8, ls, " fenriros.build=@BUILDID@\"\n"));
    try std.testing.expect(std.mem.indexOf(u8, ls, "nosplash fenriros.text") != null);
    try std.testing.expect(std.mem.indexOf(u8, ls, "\nsed -i \"s/@BUILDID@/$buildid/g\" \"$t/boot/dklilo.conf\"\n") != null);
    // the system and the disc say which build they are, with the same ID as the boot entries
    try std.testing.expect(std.mem.indexOf(u8, ls, "\nprintf 'IMAGE=base\\nBUILT=%s\\nBUILD_ID=%s\\n' \"$DKIMAGE_STAMP\" \"$buildid\" > /target/etc/fenriros-image\ncp /target/etc/fenriros-image \"$t/live/image.info\"\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, ls, "> /target/etc/fenriros-image\n").? < std.mem.indexOf(u8, ls, "\nmksquashfs /target \"$t/live/rootfs.sfs\"").?);
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a-devel\"]\nexclude = [\"*-devel\"]\noutput = [\"tar\"]\n", &diag));
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a;rm\"]\noutput = [\"tar\"]\n", &diag));
    const s = try script(a, img);
    try std.testing.expect(std.mem.indexOf(u8, s, "--initdb --arch x86_64") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, " base hyprland\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "useradd -R /target -m -s '/bin/bash' -G 'wheel,video' 'fenrir'") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "fenriros.tar.zst") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "mksquashfs") == null);
}

test "a dated ISO is kept in out/archive/, is never written over and outlives its out/<name>/" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const root = try std.fmt.allocPrint(a, ".zig-cache/tmp/{s}", .{tmp.sub_path});
    try tmp.dir.createDirPath(io, "out/x");
    try tmp.dir.writeFile(io, .{ .sub_path = "out/x/x.iso", .data = "first" });
    try tmp.dir.writeFile(io, .{ .sub_path = "out/x/image.log", .data = "log" });
    const first = try keepDated(a, io, root, "x", "", "20261127-1530");
    try std.testing.expect(std.mem.endsWith(u8, first, "/out/archive/FenrirOS-v0-x-20261127-1530.iso"));
    // what a later image run does: the old directory goes, a new ISO takes its place, here in the same minute
    try tmp.dir.deleteTree(io, "out/x");
    try tmp.dir.createDirPath(io, "out/x");
    try tmp.dir.writeFile(io, .{ .sub_path = "out/x/x.iso", .data = "second" });
    try tmp.dir.writeFile(io, .{ .sub_path = "out/x/image.log", .data = "log" });
    const second = try keepDated(a, io, root, "x", "", "20261127-1530");
    try std.testing.expect(std.mem.endsWith(u8, second, "/out/archive/FenrirOS-v0-x-20261127-1530-2.iso"));
    try std.testing.expectEqualStrings("first", try Dir.cwd().readFileAlloc(io, first, a, .limited(64)));
    try std.testing.expectEqualStrings("second", try Dir.cwd().readFileAlloc(io, second, a, .limited(64)));
    // sha256 of "first", in the form `sha256sum -c` reads
    try std.testing.expectEqualStrings("a7937b64b8caa58f03721bb6bacf5c78cb235febe0e70b1b84cd99541461a08e  FenrirOS-v0-x-20261127-1530.iso\n", try tmp.dir.readFileAlloc(io, "out/archive/FenrirOS-v0-x-20261127-1530.iso.sha256", a, .limited(256)));
    try std.testing.expectEqualStrings("log", try tmp.dir.readFileAlloc(io, "out/archive/FenrirOS-v0-x-20261127-1530.log", a, .limited(64)));
    // a RELEASE file at the top of the tree sets the number; a bad one stops the copy
    try tmp.dir.writeFile(io, .{ .sub_path = "RELEASE", .data = "1.2\n" });
    try std.testing.expect(std.mem.endsWith(u8, try keepDated(a, io, root, "x", "", "20261127-1530"), "/out/archive/FenrirOS-v1.2-x-20261127-1530.iso"));
    // --tag: the word goes between the name and the stamp; one with a slash (or any other odd character) is refused
    try std.testing.expect(std.mem.endsWith(u8, try keepDated(a, io, root, "x", "beta1", "20261127-1530"), "/out/archive/FenrirOS-v1.2-x-beta1-20261127-1530.iso"));
    try std.testing.expectError(error.ArchiveFailed, keepDated(a, io, root, "x", "../beta", "20261127-1530"));
    try tmp.dir.writeFile(io, .{ .sub_path = "RELEASE", .data = "../x\n" });
    try std.testing.expectError(error.ArchiveFailed, keepDated(a, io, root, "x", "", "20261127-1530"));
    var diag: Diagnostic = .{};
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"archive\"\npackages = [\"a\"]\noutput = [\"tar\"]\n", &diag));
}

test "an image name that would name another directory is refused (ID-03)" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    var diag: Diagnostic = .{};
    const a = arena_state.allocator();
    // out/<name> is deleted when an image succeeds: ".." is the build tree itself
    for ([_][]const u8{ "..", ".", ".hidden", "-rf" }) |bad|
        try std.testing.expectError(error.InvalidImage, parse(a, try std.fmt.allocPrint(a, "name = \"{s}\"\npackages = [\"a\"]\noutput = [\"tar\"]\n", .{bad}), &diag));
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\narch = \"../..\"\npackages = [\"a\"]\noutput = [\"tar\"]\n", &diag));
    _ = try parse(a, "name = \"dkde-devel.2\"\npackages = [\"a\"]\noutput = [\"tar\"]\n", &diag);
}

test "image values that reach a command or a config file are checked or escaped (ID-14, ID-15, ID-16)" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    var diag: Diagnostic = .{};
    const a = arena_state.allocator();
    const head = "name = \"x\"\noutput = [\"tar\"]\n";
    // a name that is an option: apk would read '--allow-untrusted' and stop checking signatures
    for ([_][]const u8{ "packages = [\"--allow-untrusted\", \"base\"]", "packages = [\"a\"]\nunwanted = [\"-x\"]", "packages = [\"a\"]\nservices = [\"-q\"]", "packages = [\"a\"]\nhostname = \"-F\"", "packages = [\"a\"]\n[[users]]\nname = \"-o\"", "packages = [\"a\"]\n[[users]]\nname = \"u\"\ngroups = [\"-p\"]", "packages = [\"a\"]\narch = \"x86_64; rm -rf /\"" }) |bad|
        try std.testing.expectError(error.InvalidImage, parse(a, try std.fmt.allocPrint(a, "{s}{s}\n", .{ head, bad }), &diag));
    // a session command with quotes stays a valid greetd string
    const base = head ++ "packages = [\"a\"]\nservices = [\"seatd\"]\nautologin = \"u\"\nlogin = \"greetd\"\nconsole = \"dkconsole\"\n";
    const img = try parse(a, base ++ "session = \"sh -c \\\"dkde-session\\\"\"\n[[users]]\nname = \"u\"\n", &diag);
    const s = try script(a, img);
    try std.testing.expect(std.mem.indexOf(u8, s, "command = \"sh -c \\\"dkde-session\\\"\"\n") != null);
    // tty1 stays on agetty
    try std.testing.expect(std.mem.indexOf(u8, s, "dktty1") == null);
}

test "an image's issue text is written to /etc/issue" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    var diag: Diagnostic = .{};
    const img = try parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\nissue = \"\"\"\nFenrirOS \\\\r (\\\\l)\nLog in as rescue\n\"\"\"\n", &diag);
    const s = try script(a, img);
    try std.testing.expect(std.mem.indexOf(u8, s, "cat > /target/etc/issue <<'DKISSUE_EOF'\nFenrirOS \\r (\\l)\nLog in as rescue\nDKISSUE_EOF\n") != null);
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\nissue = \"DKISSUE_EOF\"\n", &diag));
}

test "console = dkconsole swaps tty2-tty6 in boot.d for dktty2-dktty6, keeping tty1 on agetty" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    var diag: Diagnostic = .{};
    const head = "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\n";
    const s = try script(a, try parse(a, head ++ "console = \"dkconsole\"\n", &diag));
    try std.testing.expect(std.mem.indexOf(u8, s, " dkconsole") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "rm -f /target/etc/dinit.d/boot.d/tty2\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "ln -sfn /usr/lib/dinit.d/dktty2 /target/etc/dinit.d/boot.d/dktty2\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "ln -sfn /usr/lib/dinit.d/dktty6 /target/etc/dinit.d/boot.d/dktty6\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "dktty1") == null);
    // nothing rewrites a service file
    try std.testing.expect(std.mem.indexOf(u8, s, "command = /usr/bin/dkconsole") == null);
    const few = try script(a, try parse(a, head ++ "console = \"dkconsole\"\nconsole_vts = 3\n", &diag));
    try std.testing.expect(std.mem.indexOf(u8, few, "boot.d/dktty3") != null);
    try std.testing.expect(std.mem.indexOf(u8, few, "dktty4") == null);
    const agetty = try script(a, try parse(a, head, &diag));
    try std.testing.expect(std.mem.indexOf(u8, agetty, "dktty") == null);
    try std.testing.expectError(error.InvalidImage, parse(a, head ++ "console = \"dkconsole\"\nconsole_first = 1\n", &diag));
    try std.testing.expectError(error.InvalidImage, parse(a, head ++ "console = \"mingetty\"\n", &diag));
}

test "login = greetd writes initial_session and a nullok PAM file instead of the tty1 autologin" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    var diag: Diagnostic = .{};
    const base = "name = \"x\"\npackages = [\"a\"]\nservices = [\"seatd\"]\noutput = [\"tar\"]\nautologin = \"u\"\nsession = \"dkde-session\"\n";
    const img = try parse(a, base ++ "login = \"greetd\"\n[[users]]\nname = \"u\"\npassword = \"empty\"\n", &diag);
    const s = try script(a, img);
    try std.testing.expect(std.mem.indexOf(u8, s, "[initial_session]\ncommand = \"dkde-session\"\nuser = \"u\"\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "> /target/etc/pam.d/greetd") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "agetty --autologin") == null);
    try std.testing.expect(std.mem.indexOf(u8, s, ".profile") == null);
    // a locked user: no nullok file; the console login keeps working as before
    const locked = try script(a, try parse(a, base ++ "login = \"greetd\"\n[[users]]\nname = \"u\"\n", &diag));
    try std.testing.expect(std.mem.indexOf(u8, locked, "/target/etc/pam.d/greetd") == null);
    const con = try script(a, try parse(a, base ++ "[[users]]\nname = \"u\"\n", &diag));
    try std.testing.expect(std.mem.indexOf(u8, con, "agetty --autologin u") != null);
    try std.testing.expect(std.mem.indexOf(u8, con, "greetd") == null);
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\nlogin = \"gdm\"\n", &diag));
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\nlogin = \"greetd\"\nautologin = \"u\"\n[[users]]\nname = \"u\"\n", &diag));
}

test "seat = elogind: greetd's PAM file registers the session; the seat's service must be enabled" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    var diag: Diagnostic = .{};
    const base = "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\nlogin = \"greetd\"\n";
    const el = try script(a, try parse(a, base ++ "seat = \"elogind\"\nservices = [\"elogind\"]\n", &diag));
    try std.testing.expect(std.mem.indexOf(u8, el, "pam_elogind.so' >> /target/etc/pam.d/greetd") != null);
    // greetd's own service is left as the package has it (after: seatd, after: elogind)
    try std.testing.expect(std.mem.indexOf(u8, el, "/target/etc/dinit.d/greetd") == null);
    try std.testing.expectError(error.InvalidImage, parse(a, base ++ "seat = \"elogind\"\n", &diag));
    try std.testing.expectError(error.InvalidImage, parse(a, base ++ "seat = \"elogind\"\nservices = [\"seatd\"]\n", &diag));
    const sd = try script(a, try parse(a, base ++ "services = [\"seatd\"]\n", &diag));
    try std.testing.expect(std.mem.indexOf(u8, sd, "pam_elogind") == null);
    try std.testing.expectError(error.InvalidImage, parse(a, base ++ "seat = \"x\"\n", &diag));
}

test "unwanted packages are passed to apk as !name and may not also be asked for" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    var diag: Diagnostic = .{};
    const img = try parse(a, "name = \"x\"\npackages = [\"a\"]\nunwanted = [\"dhcpcd\"]\noutput = [\"tar\"]\n", &diag);
    const s = try script(a, img);
    try std.testing.expect(std.mem.indexOf(u8, s, " a '!dhcpcd'\n") != null);
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a\"]\nunwanted = [\"a\"]\noutput = [\"tar\"]\n", &diag));
}

test "docs = true keeps unwanted packages out of the documentation too" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    var diag: Diagnostic = .{};
    const on = try script(a, try parse(a, "name = \"x\"\npackages = [\"a\"]\nunwanted = [\"b-doc\"]\ndocs = true\noutput = [\"tar\"]\n", &diag));
    try std.testing.expect(std.mem.indexOf(u8, on, "echo 'b-doc' >> /tmp/dk-unwanted") != null);
    try std.testing.expect(std.mem.indexOf(u8, on, "grep -vxFf /tmp/dk-unwanted") != null);
}

test "docs = true adds the documentation packages of what is installed; it is off by default" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    var diag: Diagnostic = .{};
    const off = try script(a, try parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\n", &diag));
    try std.testing.expect(std.mem.indexOf(u8, off, "==> documentation") == null);
    const on = try script(a, try parse(a, "name = \"x\"\npackages = [\"a\"]\ndocs = true\noutput = [\"tar\"]\n", &diag));
    try std.testing.expect(std.mem.indexOf(u8, on, "==> documentation") != null);
    try std.testing.expect(std.mem.indexOf(u8, on, "'*-doc'") != null);
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a\"]\ndocs = \"yes\"\noutput = [\"tar\"]\n", &diag));
}

test "the image writes /etc/apk/repositories with the repository disc commented out" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    var diag: Diagnostic = .{};
    const img = try parse(a, "name = \"x\"\npackages = [\"a\"]\nrepositories = [\"https://example.org/x86_64/Packages.adb\"]\noutput = [\"tar\"]\n", &diag);
    const s = try script(a, img);
    try std.testing.expect(std.mem.indexOf(u8, s, "cat > /target/etc/apk/repositories <<'DKREPO_EOF'\nhttps://example.org/x86_64/Packages.adb\n# apk package repositories") != null);
    try std.testing.expect(std.mem.indexOf(u8, s, "\n#@cdrom /mnt/cdrom/data/apks/x86_64/Packages.adb\nDKREPO_EOF\n") != null);
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a\"]\nrepositories = [\"a\\nb\"]\noutput = [\"tar\"]\n", &diag));
}

test "target_issue and target_repositories are left in /etc/dkinstaller for the installer" {
    var arena_s = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_s.deinit();
    const a = arena_s.allocator();
    var diag: Diagnostic = .{};
    const img = try parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\ntarget_issue = \"Hi \\\\n\"\ntarget_repositories = [\"https://example.org/Packages.adb\"]\n", &diag);
    try std.testing.expectEqualStrings("https://example.org/Packages.adb", img.target_repositories[0]);
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\ntarget_repositories = [\"a\\nb\"]\n", &diag));
}

test "welcome: on the live user's desktop and in autostart, only with an autologin user" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    var d: Diagnostic = .{};
    const base = "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\nwelcome = \"run sudo dkinstall\"\n";
    const with = try script(a, try parse(a, base ++ "autologin = \"live\"\n[[users]]\nname = \"live\"\npassword = \"empty\"\n", &d));
    try std.testing.expect(std.mem.indexOf(u8, with, "How to install FenrirOS.txt") != null);
    try std.testing.expect(std.mem.indexOf(u8, with, "/home/live/.config/fenriros/welcome.sh") != null);
    const without = try script(a, try parse(a, base, &d));
    try std.testing.expect(std.mem.indexOf(u8, without, "welcome.sh") == null);
}

test "sources: local by default; other repositories are URLs, read from the cache with no network, fetched with it" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    var diag: Diagnostic = .{};
    // an image of this tree's repository alone is made exactly as before
    const plain = try parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\n", &diag);
    try std.testing.expect(!hasRemote(plain));
    const s0 = try script(a, plain);
    try std.testing.expect(std.mem.indexOf(u8, s0, "--repository /dkrepo/Packages.adb --no-network --no-cache a\n") != null);
    // local first, then the FenrirOS repository: both repositories, the cache, and never the network
    const spin = try parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\nsources = [\"local\", \"https://repo.fenriros.dev/x86_64/Packages.adb\"]\n", &diag);
    try std.testing.expect(hasRemote(spin));
    const s1 = try script(a, spin);
    try std.testing.expect(std.mem.indexOf(u8, s1, "--repository /dkrepo/Packages.adb --repository 'https://repo.fenriros.dev/x86_64/Packages.adb' --no-network --cache-dir /dkcache a\n") != null);
    // --fetch: the same resolution with the network, keeping what it downloads, running no package scripts
    const f = try fetchScript(a, spin);
    try std.testing.expect(std.mem.indexOf(u8, f, "--cache-dir /dkcache --cache-packages --update-cache --no-scripts a dktest\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, f, "--no-network") == null);
    try std.testing.expect(std.mem.indexOf(u8, f, "==> services") == null);
    // only remote repositories: no local one is named
    const remote_only = try parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\nsources = [\"https://repo.fenriros.dev/x86_64/Packages.adb\"]\n", &diag);
    try std.testing.expect(std.mem.indexOf(u8, try script(a, remote_only), "/dkrepo/") == null);
    // what apk would read as more than one word, or as something else, is refused
    for ([_][]const u8{ "sources = []", "sources = [\"ftp://x/Packages.adb\"]", "sources = [\"https://x/a b\"]", "sources = [\"https://x/'; rm -rf /'\"]", "sources = [\"local\", \"local\"]", "sources = [\"--allow-untrusted\"]" }) |bad| {
        const text = try std.fmt.allocPrint(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\n{s}\n", .{bad});
        try std.testing.expectError(error.InvalidImage, parse(a, text, &diag));
    }
}

test "overlay is copied over the root after the image's settings; customize is kept for its own run" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    var diag: Diagnostic = .{};
    const img = try parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\nissue = \"hi\"\noverlay = \"overlay\"\ncustomize = \"echo hi > /etc/motd\"\n", &diag);
    try std.testing.expectEqualStrings("overlay", img.overlay);
    try std.testing.expectEqualStrings("echo hi > /etc/motd", img.customize);
    const prep = try prepareScript(a, img);
    const cp = std.mem.indexOf(u8, prep, "cp -a --no-preserve=ownership /dkoverlay/. /target/").?;
    // after the image's own files, so the overlay can replace them
    try std.testing.expect(std.mem.indexOf(u8, prep, "cat > /target/etc/issue").? < cp);
    // the commands are not part of the scripts: they run in the root itself
    try std.testing.expect(std.mem.indexOf(u8, try script(a, img), "/etc/motd") == null);
    // the outputs list what a --chroot shell changed, when there was one
    try std.testing.expect(std.mem.indexOf(u8, try outputScript(a, img), "if [ -e /dkmark ]; then") != null);
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\ncustomize = \"  \\n\"\n", &diag));
    try std.testing.expectError(error.InvalidImage, parse(a, "name = \"x\"\npackages = [\"a\"]\noutput = [\"tar\"]\noverlay = \"\"\n", &diag));
}
