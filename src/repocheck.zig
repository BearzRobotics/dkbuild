//! `dkbuild check --repo`: packages in repo/<arch> that need a library (or another name) no package there provides.
//! A package records the sonames it was linked against (`so:libicuuc.so.78`); when a library moves to a new soname
//! (ICU 78 to 79) every package built against the old one needs a rebuild, and nothing in a recipe says so: the world
//! rebuilds what changed, not what links to it. Until then apk cannot install such a package, and an image with it
//! fails at "unable to select packages". This lists them, by recipe, with the `dkbuild enqueue` line that rebuilds them.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Dir = std.Io.Dir;
const build = @import("build.zig");
const sandbox = @import("sandbox.zig");
const tree = @import("tree.zig");

/// Reads repo/<arch>/Packages.adb (apk adbdump, in the build machine's root) and prints what needs a rebuild, by
/// recipe. True when nothing does.
pub fn run(arena: Allocator, io: std.Io, root: []const u8, arch: []const u8) !bool {
    const repo = try std.fs.path.join(arena, &.{ root, "repo", arch });
    const repo_abs = Dir.cwd().realPathFileAlloc(io, repo, arena) catch {
        std.debug.print("error: {s} is not there: nothing is built yet\n", .{repo});
        return error.NoRepo;
    };
    const base_root = Dir.cwd().realPathFileAlloc(io, try std.fs.path.join(arena, &.{ root, "rootfs", "dkrescue" }), arena) catch {
        std.debug.print("error: {s}/rootfs/dkrescue is not there (dkbuild bootstrap-root): its apk reads the index\n", .{root});
        return error.NoBuildRoot;
    };
    const work = try std.fs.path.join(arena, &.{ root, "work", "repocheck" });
    if (!build.removeBuildDir(arena, io, work)) {
        std.debug.print("error: cannot remove the old directory {s}; remove it by hand\n", .{work});
        return error.CannotRemove;
    }
    defer _ = build.removeBuildDir(arena, io, work);
    const out_rel = try std.fs.path.join(arena, &.{ work, "out" });
    try Dir.cwd().createDirPath(io, out_rel);
    const out_abs = try Dir.cwd().realPathFileAlloc(io, out_rel, arena);
    const sb = try build.sbDirs(arena, io, work, "sb");
    const binds = [_]sandbox.Bind{
        .{ .src = repo_abs, .dst = "/tmp/repo", .read_only = true },
        .{ .src = out_abs, .dst = "/tmp/out" },
    };
    var log: std.ArrayList(u8) = .empty;
    const ok = build.runTool(arena, io, base_root, sb, &binds, &.{ "/bin/sh", "-c", "/usr/bin/apk adbdump /tmp/repo/Packages.adb > /tmp/out/index.txt" }, &log) catch false;
    if (!ok) {
        std.debug.print("{s}\nerror: cannot read {s}/Packages.adb\n", .{ log.items, repo });
        return error.ReadFailed;
    }
    const text = try Dir.cwd().readFileAlloc(io, try std.fs.path.join(arena, &.{ out_rel, "index.txt" }), arena, .limited(1 << 30));
    const pkgs = try parseIndex(arena, text);
    const broken = try missing(arena, pkgs);
    if (broken.len == 0) {
        std.debug.print("repo/{s}: {d} package file(s); every package's needs are provided\n", .{ arch, pkgs.len });
        return true;
    }
    var problems: std.ArrayList(tree.Problem) = .empty;
    var t = try tree.load(arena, io, root, &problems);
    t = try t.withIndex(arena);
    // A missing library (so:) means the package was built against one that is gone: rebuild the package. Any other
    // missing name is a package not built (yet): build that one; rebuilding this package would not help.
    var rebuild: std.StringArrayHashMapUnmanaged(void) = .empty;
    var lines_lib: std.ArrayList([]const u8) = .empty;
    var lines_other: std.ArrayList([]const u8) = .empty;
    for (broken) |b| {
        const recipe_name = if (t.provider(b.name)) |i| t.recipes[i].name else "(no recipe)";
        var libs: std.ArrayList(u8) = .empty;
        var others: std.ArrayList(u8) = .empty;
        for (b.missing) |m| {
            // a library that is gone, or a pin to a version that is not the newest: rebuild this package
            const dst = if (std.mem.startsWith(u8, m, "so:") or std.mem.indexOfScalar(u8, m, '=') != null) &libs else &others;
            try dst.append(arena, ' ');
            try dst.appendSlice(arena, m);
        }
        if (libs.items.len > 0) {
            try lines_lib.append(arena, try std.fmt.allocPrint(arena, "{s}: {s}-{s} needs{s}", .{ recipe_name, b.name, b.version, libs.items }));
            if (t.provider(b.name) != null) try rebuild.put(arena, recipe_name, {});
        }
        if (others.items.len > 0)
            try lines_other.append(arena, try std.fmt.allocPrint(arena, "{s}: {s}-{s} needs{s}", .{ recipe_name, b.name, b.version, others.items }));
    }
    std.mem.sort([]const u8, lines_lib.items, {}, lessStr);
    std.mem.sort([]const u8, lines_other.items, {}, lessStr);
    if (lines_lib.items.len > 0) {
        std.debug.print("Built against a library, or pinned to a package version, that repo/ no longer has as its newest (rebuild them):\n", .{});
        for (lines_lib.items) |l| std.debug.print("  {s}\n", .{l});
    }
    if (lines_other.items.len > 0) {
        std.debug.print("{s}Needing packages that are not in repo/ (not built yet, or failed; build those):\n", .{if (lines_lib.items.len > 0) "\n" else ""});
        for (lines_other.items) |l| std.debug.print("  {s}\n", .{l});
    }
    if (rebuild.count() > 0) {
        const keys = rebuild.keys();
        std.mem.sort([]const u8, keys, {}, lessStr);
        std.debug.print("\n{d} recipe(s) to rebuild for a library that moved on:\n  dkbuild enqueue", .{keys.len});
        for (keys) |r| std.debug.print(" {s}", .{r});
        std.debug.print("\n", .{});
    }
    return false;
}

fn lessStr(_: void, x: []const u8, y: []const u8) bool {
    return std.mem.order(u8, x, y) == .lt;
}

pub const Pkg = struct {
    name: []const u8,
    version: []const u8,
    depends: []const []const u8,
    provides: []const []const u8,
};

pub const Broken = struct {
    name: []const u8,
    version: []const u8,
    /// what it needs that no package provides
    missing: []const []const u8,
};

/// The packages of `apk adbdump Packages.adb` output (its `packages:` list; only the fields used here).
pub fn parseIndex(arena: Allocator, text: []const u8) Allocator.Error![]Pkg {
    var out: std.ArrayList(Pkg) = .empty;
    var deps: std.ArrayList([]const u8) = .empty;
    var provs: std.ArrayList([]const u8) = .empty;
    var cur: ?Pkg = null;
    const Sect = enum { none, depends, provides };
    var sect: Sect = .none;
    var it = std.mem.splitScalar(u8, text, '\n');
    while (it.next()) |line| {
        if (std.mem.startsWith(u8, line, "  - name: ")) {
            if (cur) |*c| {
                c.depends = try deps.toOwnedSlice(arena);
                c.provides = try provs.toOwnedSlice(arena);
                try out.append(arena, c.*);
            }
            cur = .{ .name = std.mem.trim(u8, line["  - name: ".len..], " \r"), .version = "", .depends = &.{}, .provides = &.{} };
            sect = .none;
            continue;
        }
        if (cur == null) continue;
        if (std.mem.startsWith(u8, line, "    version: ")) {
            cur.?.version = std.mem.trim(u8, line["    version: ".len..], " \r");
            sect = .none;
        } else if (std.mem.startsWith(u8, line, "    depends:")) {
            sect = .depends;
        } else if (std.mem.startsWith(u8, line, "    provides:")) {
            sect = .provides;
        } else if (std.mem.startsWith(u8, line, "      - ")) {
            var v = std.mem.trim(u8, line["      - ".len..], " \r");
            // adbdump quotes a value YAML would read otherwise: '!cdrtools'
            if (v.len >= 2 and (v[0] == '\'' or v[0] == '"') and v[v.len - 1] == v[0]) v = v[1 .. v.len - 1];
            switch (sect) {
                .depends => try deps.append(arena, v),
                .provides => try provs.append(arena, v),
                .none => {},
            }
        } else if (std.mem.startsWith(u8, line, "    ") and line.len > 4 and line[4] != ' ') {
            sect = .none;
        } else if (line.len > 0 and line[0] != ' ') {
            // the end of the packages list (a top-level key)
            sect = .none;
        }
    }
    if (cur) |*c| {
        c.depends = try deps.toOwnedSlice(arena);
        c.provides = try provs.toOwnedSlice(arena);
        try out.append(arena, c.*);
    }
    return out.items;
}

/// The name of a dependency or provided name: what comes before a version constraint (`so:libc.so`, `cmd:ls=1-r0`).
fn baseName(s: []const u8) []const u8 {
    const i = std.mem.indexOfAny(u8, s, "=<>~") orelse return s;
    return s[0..i];
}

/// The newest package of each name (apk installs only that one), then those needing something no newest package
/// provides, or pinned (`name=version`) to a version of a package that is not its newest. Conflicts (`!name`) are
/// not needs.
pub fn missing(arena: Allocator, pkgs: []const Pkg) Allocator.Error![]Broken {
    var newest: std.StringArrayHashMapUnmanaged(Pkg) = .empty;
    for (pkgs) |p| {
        const g = try newest.getOrPut(arena, p.name);
        if (!g.found_existing or compareVersions(p.version, g.value_ptr.version) == .gt) g.value_ptr.* = p;
    }
    var provided: std.StringHashMapUnmanaged(void) = .empty;
    for (newest.values()) |p| {
        try provided.put(arena, p.name, {});
        for (p.provides) |x| try provided.put(arena, baseName(x), {});
    }
    var out: std.ArrayList(Broken) = .empty;
    for (newest.values()) |p| {
        var miss: std.ArrayList([]const u8) = .empty;
        for (p.depends) |d| {
            if (d.len == 0 or d[0] == '!') continue;
            const n = baseName(d);
            if (!provided.contains(n)) {
                try miss.append(arena, n);
                continue;
            }
            // An exact pin (`linux=7.3.9-r2`, what `=@built` makes) on a package whose newest version is another:
            // apk installs the newest and leaves this package out (zfs-kmod without its modules, found by dktest).
            if (n.len < d.len and d[n.len] == '=') {
                const want = d[n.len + 1 ..];
                if (newest.get(n)) |q| if (!std.mem.eql(u8, q.version, want)) try miss.append(arena, d);
            }
        }
        if (miss.items.len > 0) try out.append(arena, .{ .name = p.name, .version = p.version, .missing = miss.items });
    }
    return out.items;
}

/// apk's order of versions, for the versions this tree makes: numbers separated by dots, an optional letter, suffixes
/// (`_alpha` < `_beta` < `_pre` < `_rc` < none < `_cvs` < `_svn` < `_git` < `_hg` < `_p`, each with an optional
/// number), then `-rN`.
pub fn compareVersions(a: []const u8, b: []const u8) std.math.Order {
    var x = Tok{ .s = a };
    var y = Tok{ .s = b };
    while (true) {
        const ta = x.next();
        const tb = y.next();
        if (ta.kind == .end and tb.kind == .end) return .eq;
        if (ta.kind != tb.kind) return kindOrder(ta, tb);
        switch (ta.kind) {
            .number => {
                const o = numCmp(ta.text, tb.text);
                if (o != .eq) return o;
            },
            .letter, .suffix => {
                const o = if (ta.kind == .suffix) std.math.order(suffixRank(ta.text), suffixRank(tb.text)) else std.mem.order(u8, ta.text, tb.text);
                if (o != .eq) return o;
            },
            .release => {
                const o = numCmp(ta.text, tb.text);
                if (o != .eq) return o;
            },
            .end => return .eq,
        }
    }
}

const Kind = enum { number, letter, suffix, release, end };
const Token = struct { kind: Kind, text: []const u8 = "" };

const Tok = struct {
    s: []const u8,
    i: usize = 0,
    fn next(t: *Tok) Token {
        while (t.i < t.s.len and t.s[t.i] == '.') t.i += 1;
        if (t.i >= t.s.len) return .{ .kind = .end };
        const c = t.s[t.i];
        if (std.ascii.isDigit(c)) {
            const st = t.i;
            while (t.i < t.s.len and std.ascii.isDigit(t.s[t.i])) t.i += 1;
            return .{ .kind = .number, .text = t.s[st..t.i] };
        }
        if (c == '_') {
            t.i += 1;
            const st = t.i;
            while (t.i < t.s.len and std.ascii.isAlphabetic(t.s[t.i])) t.i += 1;
            return .{ .kind = .suffix, .text = t.s[st..t.i] };
        }
        if (c == '-' and t.i + 1 < t.s.len and t.s[t.i + 1] == 'r') {
            t.i += 2;
            const st = t.i;
            while (t.i < t.s.len and std.ascii.isDigit(t.s[t.i])) t.i += 1;
            return .{ .kind = .release, .text = t.s[st..t.i] };
        }
        t.i += 1;
        return .{ .kind = .letter, .text = t.s[t.i - 1 .. t.i] };
    }
};

fn numCmp(a: []const u8, b: []const u8) std.math.Order {
    const x = std.mem.trimStart(u8, a, "0");
    const y = std.mem.trimStart(u8, b, "0");
    if (x.len != y.len) return std.math.order(x.len, y.len);
    return std.mem.order(u8, x, y);
}

fn suffixRank(s: []const u8) u8 {
    const names = [_][]const u8{ "alpha", "beta", "pre", "rc", "", "cvs", "svn", "git", "hg", "p" };
    for (names, 0..) |n, i| if (std.mem.eql(u8, s, n)) return @intCast(i);
    return 4;
}

/// Two different kinds of token at the same place. A pre-release suffix ends below the plain version (1.0_rc1 < 1.0),
/// any other suffix above it (1.0_p1 > 1.0); a longer version is newer (1.0.1 > 1.0); a letter is newer than none.
fn kindOrder(a: Token, b: Token) std.math.Order {
    const ra = kindRank(a);
    const rb = kindRank(b);
    return std.math.order(ra, rb);
}

fn kindRank(t: Token) u8 {
    return switch (t.kind) {
        .suffix => if (suffixRank(t.text) < 4) 0 else 4,
        .end, .release => 1,
        .letter => 2,
        .number => 3,
    };
}

test "compareVersions: the versions of this tree" {
    const lt = std.math.Order.lt;
    const gt = std.math.Order.gt;
    try std.testing.expectEqual(lt, compareVersions("3.100-r3", "4.1-r1"));
    try std.testing.expectEqual(lt, compareVersions("0.28.0-r5", "0.28.0-r6"));
    try std.testing.expectEqual(lt, compareVersions("0.28.0-r9", "0.28.0-r10"));
    try std.testing.expectEqual(gt, compareVersions("1.0.1-r1", "1.0-r1"));
    try std.testing.expectEqual(lt, compareVersions("1.0_rc1-r1", "1.0-r1"));
    try std.testing.expectEqual(gt, compareVersions("1.0_p1-r1", "1.0-r1"));
    try std.testing.expectEqual(lt, compareVersions("2.1.0_git20261223-r1", "2.1.0_git20261223-r2"));
    try std.testing.expectEqual(lt, compareVersions("2026e-r1", "2026f-r1"));
    try std.testing.expectEqual(gt, compareVersions("2026f-r1", "2026-r1"));
    try std.testing.expectEqual(std.math.Order.eq, compareVersions("1.2.3-r1", "1.2.3-r1"));
    try std.testing.expectEqual(lt, compareVersions("1.9-r1", "1.10-r1"));
}

test "missing: only the newest of each package counts, and only what nothing provides" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    const text =
        \\#%SCHEMA: 78646E69
        \\packages: # 4 items
        \\  - name: icu-libs
        \\    version: 79.1-r3
        \\    arch: x86_64
        \\    provides: # 1 items
        \\      - so:libicuuc.so.79=79.1-r3
        \\  - name: prosody
        \\    version: 13.0.8-r4
        \\    depends: # 2 items
        \\      - so:libicuuc.so.78
        \\      - lua5.4
        \\  - name: lilv
        \\    version: 0.28.0-r5
        \\    depends: # 1 items
        \\      - so:libgone.so.1
        \\  - name: lilv
        \\    version: 0.28.0-r6
        \\    depends: # 2 items
        \\      - so:libicuuc.so.79
        \\      - '!lilv-old'
        \\  - name: zfs-kmod
        \\    version: 2.4.5-r8
        \\    depends: # 1 items
        \\      - linux=7.3.9-r2
        \\  - name: linux
        \\    version: 7.3.9-r2
        \\  - name: linux
        \\    version: 7.3.9-r3
        \\  - name: lua5.4
        \\    version: 5.4.8-r1
        \\    installed-size: 1
        \\protected_paths: # 0 items
        \\
    ;
    const pkgs = try parseIndex(a, text);
    try std.testing.expectEqual(@as(usize, 8), pkgs.len);
    try std.testing.expectEqualStrings("so:libicuuc.so.79=79.1-r3", pkgs[0].provides[0]);
    const b = try missing(a, pkgs);
    try std.testing.expectEqual(@as(usize, 2), b.len);
    try std.testing.expectEqualStrings("prosody", b[0].name);
    try std.testing.expectEqual(@as(usize, 1), b[0].missing.len);
    try std.testing.expectEqualStrings("so:libicuuc.so.78", b[0].missing[0]);
    // pinned to a linux that is not the newest: apk would leave it out
    try std.testing.expectEqualStrings("zfs-kmod", b[1].name);
    try std.testing.expectEqualStrings("linux=7.3.9-r2", b[1].missing[0]);
}
