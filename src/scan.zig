//! Automatic dependencies and provides (SPEC.md 5.6): ELF `DT_NEEDED` and
//! `DT_SONAME`, pkg-config files, and commands in /usr/bin.

const std = @import("std");
const split = @import("split.zig");
const Allocator = std.mem.Allocator;
const Dir = std.Io.Dir;

pub const Result = struct {
    /// `so:<soname>`, `pc:<name>`, `cmd:<name>` this package supplies.
    provides: []const []const u8,
    /// What it needs, minus whatever it supplies itself.
    depends: []const []const u8,
    /// `so:<soname>` of the private libraries it ships (outside /usr/lib),
    /// which it does not provide. A sibling package of the same recipe that
    /// needs one depends on this package instead (build.zig).
    private: []const []const u8 = &.{},
};

pub const Elf = struct {
    soname: ?[]const u8 = null,
    needed: []const []const u8 = &.{},
};

const pt_load = 1;
const pt_dynamic = 2;
const dt_null = 0;
const dt_needed = 1;
const dt_strtab = 5;
const dt_soname = 14;

fn rd(comptime T: type, b: []const u8, off: usize) T {
    return std.mem.readInt(T, b[off..][0..@sizeOf(T)], .little);
}

/// Parses the dynamic section of a 64-bit little-endian ELF file. `src` needs
/// `fn readAt(src, buf: []u8, offset: u64) usize` (a short read at the end of
/// the file is fine). Returns null for anything that isn't such an ELF file or
/// has no dynamic section (static executables).
pub fn parseElf(arena: Allocator, src: anytype) Allocator.Error!?Elf {
    var eh: [64]u8 = undefined;
    if (src.readAt(&eh, 0) < 64) return null;
    if (!std.mem.eql(u8, eh[0..4], "\x7fELF") or eh[4] != 2 or eh[5] != 1) return null;
    const phoff = rd(u64, &eh, 32);
    const phentsize = rd(u16, &eh, 54);
    const phnum = rd(u16, &eh, 56);
    if (phentsize < 56 or phnum == 0 or phnum > 512) return null;

    const Seg = struct { offset: u64, vaddr: u64, filesz: u64 };
    var loads: std.ArrayList(Seg) = .empty;
    var dynamic: ?Seg = null;
    var i: usize = 0;
    while (i < phnum) : (i += 1) {
        var ph: [56]u8 = undefined;
        if (src.readAt(&ph, phoff +| @as(u64, i) * phentsize) < 56) return null;
        const seg: Seg = .{ .offset = rd(u64, &ph, 8), .vaddr = rd(u64, &ph, 16), .filesz = rd(u64, &ph, 32) };
        switch (rd(u32, &ph, 0)) {
            pt_load => try loads.append(arena, seg),
            pt_dynamic => dynamic = seg,
            else => {},
        }
    }
    const dyn = dynamic orelse return null;

    // Collect tags first; names need DT_STRTAB, which can come after them.
    var needed_offs: std.ArrayList(u64) = .empty;
    var soname_off: ?u64 = null;
    var strtab_addr: ?u64 = null;
    var n: usize = 0;
    while (n < dyn.filesz / 16 and n < 4096) : (n += 1) {
        var d: [16]u8 = undefined;
        if (src.readAt(&d, dyn.offset +| n * 16) < 16) return null;
        const tag = rd(i64, &d, 0);
        const val = rd(u64, &d, 8);
        if (tag == dt_null) break;
        switch (tag) {
            dt_needed => try needed_offs.append(arena, val),
            dt_soname => soname_off = val,
            dt_strtab => strtab_addr = val,
            else => {},
        }
    }
    const saddr = strtab_addr orelse return null;
    const strtab_file = for (loads.items) |l| {
        if (saddr >= l.vaddr and saddr - l.vaddr < l.filesz) break l.offset +| (saddr - l.vaddr);
    } else return null;

    const names = struct {
        fn at(a: Allocator, s: anytype, off: u64) Allocator.Error!?[]const u8 {
            var buf: [256]u8 = undefined;
            const got = s.readAt(&buf, off);
            const end = std.mem.indexOfScalar(u8, buf[0..got], 0) orelse return null;
            return try a.dupe(u8, buf[0..end]);
        }
    };
    var out: Elf = .{};
    var list: std.ArrayList([]const u8) = .empty;
    for (needed_offs.items) |o| if (try names.at(arena, src, strtab_file +| o)) |nm| try list.append(arena, nm);
    out.needed = list.items;
    if (soname_off) |o| out.soname = try names.at(arena, src, strtab_file +| o);
    return out;
}

/// The `name=value` lines of a .pc file: its variables, as pkg-config reads them.
fn pcVariables(arena: Allocator, text: []const u8) Allocator.Error!std.StringHashMapUnmanaged([]const u8) {
    var vars: std.StringHashMapUnmanaged([]const u8) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        const eq = std.mem.indexOfScalar(u8, line, '=') orelse continue;
        const name = std.mem.trim(u8, line[0..eq], " \t");
        if (name.len == 0) continue;
        for (name) |c| if (!(std.ascii.isAlphanumeric(c) or c == '_' or c == '.')) break else {
            try vars.put(arena, name, std.mem.trim(u8, line[eq + 1 ..], " \t\r"));
        };
    }
    return vars;
}

/// `s` with each `${name}` the file defines replaced by its value (values may use other variables, a few levels deep);
/// a variable the file does not define stays as it is.
fn pcExpand(arena: Allocator, vars: *const std.StringHashMapUnmanaged([]const u8), s: []const u8, depth: u8) Allocator.Error![]const u8 {
    if (depth == 0 or std.mem.indexOf(u8, s, "${") == null) return s;
    var out: std.ArrayList(u8) = .empty;
    var i: usize = 0;
    while (i < s.len) {
        if (std.mem.startsWith(u8, s[i..], "${")) {
            if (std.mem.indexOfScalarPos(u8, s, i + 2, '}')) |end| {
                if (vars.get(s[i + 2 .. end])) |v| {
                    try out.appendSlice(arena, try pcExpand(arena, vars, v, depth - 1));
                    i = end + 1;
                    continue;
                }
            }
        }
        try out.append(arena, s[i]);
        i += 1;
    }
    return out.items;
}

/// `Requires:` and `Requires.private:` package names of a .pc file. Variables the file defines are expanded, as
/// pkg-config does (gnumeric's libspreadsheet.pc: "Requires: ... ${libgoffice}" with "libgoffice=libgoffice-0.10");
/// a variable it does not define is dropped.
pub fn pcRequires(arena: Allocator, text_in: []const u8) Allocator.Error![]const []const u8 {
    var out: std.ArrayList([]const u8) = .empty;
    // A line ending in a backslash continues on the next (poppler's
    // "Requires.private: \" with the names below it).
    const text = try std.mem.replaceOwned(u8, arena, text_in, "\\\n", " ");
    const vars = try pcVariables(arena, text);
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        const rest_line = if (std.mem.startsWith(u8, line, "Requires.private:"))
            line["Requires.private:".len..]
        else if (std.mem.startsWith(u8, line, "Requires:"))
            line["Requires:".len..]
        else
            continue;
        // '#' starts a comment, as for pkg-config: nettle's hogweed.pc has
        // "Requires: # nettle" when built shared (@IF_NOT_SHARED@ is "#").
        const unexpanded = if (std.mem.indexOfScalar(u8, rest_line, '#')) |h| rest_line[0..h] else rest_line;
        const rest = try pcExpand(arena, &vars, unexpanded, 8);
        // "a >= 1.0, b c" -> a, b, c. A token made only of operator characters
        // swallows the version after it; "name=1.0" keeps just the name.
        var toks = std.mem.tokenizeAny(u8, rest, ", \t\r");
        var skip_next = false;
        while (toks.next()) |t| {
            if (skip_next) {
                skip_next = false;
                continue;
            }
            const op = std.mem.indexOfAny(u8, t, "<>=!");
            if (op) |at| {
                if (at == 0) {
                    skip_next = std.mem.indexOfNone(u8, t, "<>=!") == null;
                    continue;
                }
                try out.append(arena, try arena.dupe(u8, t[0..at]));
                // "foo>= 1.0": the version is the next word, not a package
                skip_next = std.mem.indexOfNone(u8, t[at..], "<>=!") == null;
                continue;
            }
            if (t[0] == '$') continue;
            try out.append(arena, try arena.dupe(u8, t));
        }
    }
    return out.items;
}

const FileSource = struct {
    file: std.Io.File,
    io: std.Io,
    pub fn readAt(s: FileSource, buf: []u8, off: u64) usize {
        // The file chose the offset. Past what the kernel takes (a negative off_t), the read would panic.
        if (off > std.math.maxInt(i64) - buf.len) return 0;
        return s.file.readPositionalAll(s.io, buf, off) catch 0;
    }
};

/// These entries come from the names of files a build made and from inside them, and are given to apk as one
/// space-separated list with versions added: a name with white space or a version operator would become other
/// entries (a file `usr/bin/x musl` made its package provide musl). Such a name is left out.
fn entryName(item: []const u8) bool {
    for (item) |c| if (c <= ' ' or c == 0x7f or c == '<' or c == '>' or c == '=' or c == '~' or c == '!') return false;
    return true;
}

fn addUnique(arena: Allocator, list: *std.ArrayList([]const u8), item: []const u8) Allocator.Error!void {
    if (!entryName(item)) {
        std.debug.print("    warning: not a usable dependency name, left out: '{f}'\n", .{std.zig.fmtString(item)});
        return;
    }
    for (list.items) |x| if (std.mem.eql(u8, x, item)) return;
    try list.append(arena, try arena.dupe(u8, item));
}

/// Scans one package's file tree (`root` is a host directory path).
pub fn scanTree(arena: Allocator, io: std.Io, root: []const u8) !Result {
    return scanTreeExcept(arena, io, root, &.{});
}

/// Is `path` (relative to the package root) one of the recipe's `noscan`
/// patterns? A pattern is a glob from the root (a leading '/' is ignored),
/// or ends in "/**" for everything under a directory.
pub fn excluded(patterns: []const []const u8, path: []const u8) bool {
    for (patterns) |raw| {
        const pat = std.mem.trimStart(u8, raw, "/");
        if (std.mem.endsWith(u8, pat, "/**")) {
            // the path's first components (as many as the directory has)
            // match the directory, and there is more after them
            const dir = pat[0 .. pat.len - 3];
            const n = std.mem.count(u8, dir, "/") + 1;
            var i: usize = 0;
            var seen: usize = 0;
            while (i < path.len) : (i += 1) {
                if (path[i] == '/') {
                    seen += 1;
                    if (seen == n) break;
                }
            }
            if (seen == n and split.glob(dir, path[0..i])) return true;
        } else if (split.glob(pat, path)) return true;
    }
    return false;
}

pub fn scanTreeExcept(arena: Allocator, io: std.Io, root: []const u8, noscan: []const []const u8) !Result {
    var provides: std.ArrayList([]const u8) = .empty;
    var needs: std.ArrayList([]const u8) = .empty;
    // Libraries outside /usr/lib itself (ollama's /usr/lib/ollama, perl's CORE)
    // are private: found through an rpath, not by the loader's search path. They
    // are not provided to other packages, and a need they meet is not a
    // dependency. Without this, two packages that each carry a private ggml
    // would conflict over so:libggml-base.so.0.
    var private: std.ArrayList([]const u8) = .empty;

    var d = try Dir.cwd().openDir(io, root, .{ .iterate = true });
    defer d.close(io);
    var w = try d.walk(arena);
    defer w.deinit();
    while (try w.next(io)) |e| {
        if (noscan.len > 0 and excluded(noscan, e.path)) continue;
        const dirname = std.fs.path.dirname(e.path) orelse "";
        if (e.kind == .sym_link or e.kind == .file) {
            if (std.mem.eql(u8, dirname, "usr/bin") or std.mem.eql(u8, dirname, "usr/sbin") or std.mem.eql(u8, dirname, "bin"))
                try addUnique(arena, &provides, try std.fmt.allocPrint(arena, "cmd:{s}", .{e.basename}));
        }
        // Alpine names musl libc.musl-<arch>.so.1, and programs built there
        // need that name; musl-alpine-compat links it to libc.so.
        if (e.kind == .sym_link and (std.mem.eql(u8, dirname, "usr/lib") or std.mem.eql(u8, dirname, "lib")) and
            std.mem.startsWith(u8, e.basename, "libc.musl-") and std.mem.endsWith(u8, e.basename, ".so.1"))
            try addUnique(arena, &provides, try std.fmt.allocPrint(arena, "so:{s}", .{e.basename}));
        // A .pc file's name is a name pkg-config finds, whether the file is a link or not (libpng.pc is a link
        // to libpng16.pc, libsystemd.pc to elogind's).
        // Only directly in the directories pkg-config searches: .pc files elsewhere (test samples, examples, a
        // private prefix such as /usr/lib/llvm22) are not this system's, and made packages claim to provide
        // glib-2.0 or zlib, or to need packages that do not exist.
        const is_pc = std.mem.endsWith(u8, e.path, ".pc") and
            (std.mem.eql(u8, dirname, "usr/lib/pkgconfig") or std.mem.eql(u8, dirname, "usr/share/pkgconfig"));
        if (is_pc and e.kind == .sym_link)
            try addUnique(arena, &provides, try std.fmt.allocPrint(arena, "pc:{s}", .{e.basename[0 .. e.basename.len - 3]}));
        if (e.kind != .file) continue;

        if (is_pc) {
            const name = e.basename[0 .. e.basename.len - 3];
            try addUnique(arena, &provides, try std.fmt.allocPrint(arena, "pc:{s}", .{name}));
            const text = d.readFileAlloc(io, e.path, arena, .limited(1 << 20)) catch continue;
            for (try pcRequires(arena, text)) |r| try addUnique(arena, &needs, try std.fmt.allocPrint(arena, "pc:{s}", .{r}));
            continue;
        }

        const f = d.openFile(io, e.path, .{}) catch continue;
        defer f.close(io);
        const info = (try parseElf(arena, FileSource{ .file = f, .io = io })) orelse continue;
        const public = std.mem.eql(u8, dirname, "usr/lib") or std.mem.eql(u8, dirname, "lib");
        if (info.soname) |so| {
            try addUnique(arena, if (public) &provides else &private, try std.fmt.allocPrint(arena, "so:{s}", .{so}));
        } else if (public and std.mem.indexOf(u8, e.basename, ".so") != null and
            !std.mem.eql(u8, e.basename, "libc.so"))
        {
            // A library in /usr/lib without a soname (tcl's libtcl8.6.so) is
            // linked by its file name: provide that name.
            try addUnique(arena, &provides, try std.fmt.allocPrint(arena, "so:{s}", .{e.basename}));
        } else if (!public and std.mem.indexOf(u8, e.basename, ".so") != null) {
            // A private library without a soname (perl's CORE/libperl.so) is
            // linked, and so needed, by its file name.
            try addUnique(arena, &private, try std.fmt.allocPrint(arena, "so:{s}", .{e.basename}));
        }
        // musl's libc.so is the C library, the dynamic loader and the thing every
        // program links as `libc.so`, but it has no SONAME. Provide the name the
        // programs ask for.
        if (info.soname == null and (std.mem.eql(u8, e.path, "usr/lib/libc.so") or std.mem.eql(u8, e.path, "lib/libc.so")))
            try addUnique(arena, &provides, "so:libc.so");
        for (info.needed) |nd| try addUnique(arena, &needs, try std.fmt.allocPrint(arena, "so:{s}", .{neededName(nd)}));
    }

    var deps: std.ArrayList([]const u8) = .empty;
    outer: for (needs.items) |n| {
        for (provides.items) |p| if (std.mem.eql(u8, n, p)) continue :outer;
        for (private.items) |p| if (std.mem.eql(u8, n, p)) continue :outer;
        try deps.append(arena, n);
    }
    std.mem.sort([]const u8, deps.items, {}, lessThan);
    std.mem.sort([]const u8, provides.items, {}, lessThan);
    return .{ .provides = provides.items, .depends = deps.items, .private = private.items };
}

/// The name a DT_NEEDED entry is provided by. A library without a soname that was linked by its full path is
/// needed as that path (in any directory), but provided by its file name; the musl loader is the C library.
fn neededName(nd: []const u8) []const u8 {
    // a name with a directory (/usr/lib/lib.so, /usr/lib/<dir>/lib.so) is a path on disk, which no package provides as it
    // stands: it is matched by the file name, as the library's own package (or another that holds it) provides it
    if (std.mem.indexOfScalar(u8, nd, '/') == null) return nd;
    const base = std.fs.path.basenamePosix(nd);
    if (std.mem.startsWith(u8, base, "ld-musl-")) return "libc.so";
    return base;
}

fn lessThan(_: void, a: []const u8, b: []const u8) bool {
    return std.mem.lessThan(u8, a, b);
}

// ---- tests ----

const SliceSource = struct {
    bytes: []const u8,
    pub fn readAt(s: SliceSource, buf: []u8, off: u64) usize {
        if (off >= s.bytes.len) return 0;
        const n = @min(buf.len, s.bytes.len - @as(usize, @intCast(off)));
        @memcpy(buf[0..n], s.bytes[@intCast(off)..][0..n]);
        return n;
    }
};

test "broken ELF files are rejected, not a crash (BC-14, SS-21)" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const huge = std.math.maxInt(u64);
    var buf: [512]u8 = undefined;
    // each offset and size that is added or multiplied: phoff, the load segment's address and size,
    // the dynamic segment's offset, and a name's offset past the string table
    for ([_][2]u64{ .{ 32, huge - 8 }, .{ 64 + 16, huge - 4 }, .{ 64 + 32, huge }, .{ 120 + 8, huge - 2 }, .{ 64 + 8, huge - 2 }, .{ 176 + 16 + 8, huge - 2 }, .{ 32, 1 << 63 } }) |at| {
        _ = fixtureElf(&buf);
        std.mem.writeInt(u64, buf[at[0]..][0..8], at[1], .little);
        _ = try parseElf(a, SliceSource{ .bytes = &buf });
        // and from a real file, where a read at such an offset must not be attempted
        var tmp = std.testing.tmpDir(.{});
        defer tmp.cleanup();
        try tmp.dir.writeFile(std.testing.io, .{ .sub_path = "x", .data = &buf });
        var f = try tmp.dir.openFile(std.testing.io, "x", .{});
        defer f.close(std.testing.io);
        _ = try parseElf(a, FileSource{ .file = f, .io = std.testing.io });
    }
}

test "a .pc that is a link is provided too (BC-07, PKG-04)" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.createDirPath(io, "usr/lib/pkgconfig");
    try tmp.dir.createDirPath(io, "usr/share/pkgconfig");
    try tmp.dir.writeFile(io, .{ .sub_path = "usr/lib/pkgconfig/libpng16.pc", .data = "Name: png\nRequires: zlib\n" });
    try tmp.dir.symLink(io, "libpng16.pc", "usr/lib/pkgconfig/libpng.pc", .{});
    const r = try scanTreeExcept(a, io, try tmp.dir.realPathFileAlloc(io, ".", a), &.{});
    try std.testing.expectEqual(@as(usize, 2), r.provides.len);
    try std.testing.expectEqualStrings("pc:libpng", r.provides[0]);
    try std.testing.expectEqualStrings("pc:libpng16", r.provides[1]);
    try std.testing.expectEqual(@as(usize, 1), r.depends.len);
}

test "only .pc files where pkg-config looks are provided or required (BC-08)" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    for ([_][]const u8{ "usr/lib/pkgconfig", "usr/share/pkgconfig", "usr/lib/llvm22/lib/pkgconfig", "usr/lib/vlang/pkgconfig/test_samples", "usr/share/doc/x/examples/pkgconfig" }) |d| try tmp.dir.createDirPath(io, d);
    try tmp.dir.writeFile(io, .{ .sub_path = "usr/lib/pkgconfig/real.pc", .data = "Requires: zlib\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "usr/share/pkgconfig/data.pc", .data = "Name: d\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "usr/lib/llvm22/lib/pkgconfig/private.pc", .data = "Requires: private-thing\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "usr/lib/vlang/pkgconfig/test_samples/glib-2.0.pc", .data = "Requires: xyz-unknown-package\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "usr/share/doc/x/examples/pkgconfig/zlib.pc", .data = "Name: e\n" });
    const r = try scanTreeExcept(a, io, try tmp.dir.realPathFileAlloc(io, ".", a), &.{});
    try std.testing.expectEqual(@as(usize, 2), r.provides.len);
    try std.testing.expectEqualStrings("pc:data", r.provides[0]);
    try std.testing.expectEqualStrings("pc:real", r.provides[1]);
    try std.testing.expectEqual(@as(usize, 1), r.depends.len);
    try std.testing.expectEqualStrings("pc:zlib", r.depends[0]);
}

test "a library linked by its full path is needed by name (BC-09)" {
    try std.testing.expectEqualStrings("libmujs.so", neededName("/usr/lib/libmujs.so"));
    try std.testing.expectEqualStrings("libz.so.1", neededName("/lib/libz.so.1"));
    try std.testing.expectEqualStrings("libc.so", neededName("/lib/ld-musl-x86_64.so.1"));
    try std.testing.expectEqualStrings("libc.so", neededName("/usr/lib/ld-musl-aarch64.so.1"));
    // in a directory off the loader's path too: the package that holds it provides (or keeps private) its file name
    try std.testing.expectEqualStrings("libx.so", neededName("/usr/lib/private/libx.so"));
    try std.testing.expectEqualStrings("libz.so.1", neededName("libz.so.1"));
}

test "pcRequires: a version after an operator stuck to the name is not a name (BC-18)" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const r = try pcRequires(st.allocator(), "Requires: foo>= 1.0, bar >=2 baz=3 qux < 4 end\n");
    try std.testing.expectEqual(@as(usize, 5), r.len);
    for ([_][]const u8{ "foo", "bar", "baz", "qux", "end" }, r) |want, got| try std.testing.expectEqualStrings(want, got);
}

test "a file name cannot add a dependency or provide entry of its own (BC-19)" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.createDirPath(io, "usr/bin");
    try tmp.dir.createDirPath(io, "usr/lib/pkgconfig");
    for ([_][]const u8{ "usr/bin/x musl", "usr/bin/y=9", "usr/bin/[", "usr/bin/g++", "usr/bin/z\tcmd:sh" }) |f| try tmp.dir.writeFile(io, .{ .sub_path = f, .data = "#!/bin/sh\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "usr/lib/pkgconfig/a b.pc", .data = "Requires: ok-1.0\n" });
    const r = try scanTreeExcept(a, io, try tmp.dir.realPathFileAlloc(io, ".", a), &.{});
    try std.testing.expectEqual(@as(usize, 2), r.provides.len);
    try std.testing.expectEqualStrings("cmd:[", r.provides[0]);
    try std.testing.expectEqualStrings("cmd:g++", r.provides[1]);
    try std.testing.expectEqual(@as(usize, 1), r.depends.len);
}

/// A minimal ELF64 shared object: one PT_LOAD covering the file, one
/// PT_DYNAMIC, a string table "\0libc.so\0libz.so.1\0libfoo.so.2\0".
fn fixtureElf(buf: *[512]u8) []const u8 {
    @memset(buf, 0);
    const strtab = "\x00libc.so\x00libz.so.1\x00libfoo.so.2\x00";
    const dyn_off = 64 + 2 * 56; // 176
    const str_off = dyn_off + 5 * 16; // 256
    @memcpy(buf[0..4], "\x7fELF");
    buf[4] = 2;
    buf[5] = 1;
    std.mem.writeInt(u64, buf[32..40], 64, .little); // phoff
    std.mem.writeInt(u16, buf[54..56], 56, .little); // phentsize
    std.mem.writeInt(u16, buf[56..58], 2, .little); // phnum
    // PT_LOAD: offset 0, vaddr 0x1000, filesz whole file
    std.mem.writeInt(u32, buf[64..68], 1, .little);
    std.mem.writeInt(u64, buf[64 + 8 ..][0..8], 0, .little);
    std.mem.writeInt(u64, buf[64 + 16 ..][0..8], 0x1000, .little);
    std.mem.writeInt(u64, buf[64 + 32 ..][0..8], 512, .little);
    // PT_DYNAMIC
    std.mem.writeInt(u32, buf[120..124], 2, .little);
    std.mem.writeInt(u64, buf[120 + 8 ..][0..8], dyn_off, .little);
    std.mem.writeInt(u64, buf[120 + 32 ..][0..8], 5 * 16, .little);
    const entries = [_][2]u64{
        .{ 5, 0x1000 + str_off }, // STRTAB (listed before NEEDED on purpose elsewhere is fine)
        .{ 1, 1 }, // NEEDED libc.so
        .{ 1, 9 }, // NEEDED libz.so.1
        .{ 14, 19 }, // SONAME libfoo.so.2
        .{ 0, 0 },
    };
    for (entries, 0..) |e, k| {
        std.mem.writeInt(u64, buf[dyn_off + k * 16 ..][0..8], e[0], .little);
        std.mem.writeInt(u64, buf[dyn_off + k * 16 + 8 ..][0..8], e[1], .little);
    }
    @memcpy(buf[str_off..][0..strtab.len], strtab);
    return buf;
}

test "parseElf reads DT_NEEDED and DT_SONAME through the string table" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    var buf: [512]u8 = undefined;
    const elf = (try parseElf(st.allocator(), SliceSource{ .bytes = fixtureElf(&buf) })).?;
    try std.testing.expectEqual(@as(usize, 2), elf.needed.len);
    try std.testing.expectEqualStrings("libc.so", elf.needed[0]);
    try std.testing.expectEqualStrings("libz.so.1", elf.needed[1]);
    try std.testing.expectEqualStrings("libfoo.so.2", elf.soname.?);
}

test "parseElf ignores files that are not 64-bit little-endian ELF" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    try std.testing.expect((try parseElf(st.allocator(), SliceSource{ .bytes = "#!/bin/sh\necho this is a script, not an ELF file, but long enough to hold a header read\n" })) == null);
    var buf: [512]u8 = undefined;
    _ = fixtureElf(&buf);
    buf[4] = 1; // 32-bit
    try std.testing.expect((try parseElf(st.allocator(), SliceSource{ .bytes = &buf })) == null);
}

test "excluded matches globs and whole trees" {
    const pats = [_][]const u8{ "/usr/lib/foo/data/**", "usr/share/x/*.so" };
    try std.testing.expect(excluded(&pats, "usr/lib/foo/data/a/b/c.elf"));
    try std.testing.expect(!excluded(&pats, "usr/lib/foo/data"));
    try std.testing.expect(!excluded(&pats, "usr/lib/foo/database/x"));
    try std.testing.expect(excluded(&pats, "usr/share/x/lib.so"));
    try std.testing.expect(!excluded(&pats, "usr/share/x/y/lib.so"));
    const gems = [_][]const u8{"usr/lib/m/ruby/*/gems/payloads-*/**"};
    try std.testing.expect(excluded(&gems, "usr/lib/m/ruby/3.4.0/gems/payloads-1.0/build/bin/x"));
    try std.testing.expect(!excluded(&gems, "usr/lib/m/ruby/3.4.0/gems/json-2/x.so"));
}

test "pcRequires drops versions and variables" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const r = try pcRequires(st.allocator(),
        \\Name: x
        \\Requires: glib-2.0 >= 2.50, zlib
        \\Requires.private: libpng=1.6 ${extra} freetype2
        \\Libs: -lx
        \\
    );
    try std.testing.expectEqual(@as(usize, 4), r.len);
    try std.testing.expectEqualStrings("glib-2.0", r[0]);
    try std.testing.expectEqualStrings("zlib", r[1]);
    try std.testing.expectEqualStrings("libpng", r[2]);
    try std.testing.expectEqualStrings("freetype2", r[3]);
}

test "pcRequires expands the variables the file defines" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const r = try pcRequires(st.allocator(),
        \\prefix=/usr
        \\GOFFICE_API_VER=0.10
        \\libgoffice=libgoffice-${GOFFICE_API_VER}
        \\Name: libspreadsheet
        \\Requires: glib-2.0 ${libgoffice} ${undefined}
        \\
    );
    try std.testing.expectEqual(@as(usize, 2), r.len);
    try std.testing.expectEqualStrings("glib-2.0", r[0]);
    try std.testing.expectEqualStrings("libgoffice-0.10", r[1]);
}

test "pcRequires joins continued lines" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const r = try pcRequires(st.allocator(), "Requires.private: \\\n  cairo \\\n  zlib\nLibs: -lp\n");
    try std.testing.expectEqual(@as(usize, 2), r.len);
    try std.testing.expectEqualStrings("cairo", r[0]);
    try std.testing.expectEqualStrings("zlib", r[1]);
}

test "pcRequires stops at a comment" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const r = try pcRequires(st.allocator(),
        \\Requires: # nettle
        \\Requires.private:  nettle
        \\
    );
    try std.testing.expectEqual(@as(usize, 1), r.len);
    try std.testing.expectEqualStrings("nettle", r[0]);
}
