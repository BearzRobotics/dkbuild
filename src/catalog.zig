//! The package catalog: `catalog.json` next to Packages.adb, a JSON list of
//! {package, name, summary, categories, icon} for every package that ships a desktop entry
//! (usr/share/applications/*.desktop). dkde's Software app reads it to offer what the
//! repository has without unpacking a package.
//!
//! How it is made: when a package is published, its desktop entries are read from the
//! package's file tree and written to a record, `<repo>/.catalog/<package>.json` (one entry per
//! line). The catalog is every record whose package still has an apk in the repository, sorted,
//! so a removed package drops out and a rebuilt one replaces its record. A record exists even
//! for a package with no desktop entry (an empty list): that is how `catalog --rebuild` tells
//! "looked, found none" from "never looked". The catalog is signed with the repository key:
//! `catalog.json.sig` is the base64 of an RSA SHA-256 signature of the exact bytes (the key
//! is the one apk checks Packages.adb with; `openssl dgst -sha256 -verify KEY.pub -signature SIG
//! catalog.json` after `base64 -d`).
const std = @import("std");
const Allocator = std.mem.Allocator;
const Dir = std.Io.Dir;

pub const catalog_name = "catalog.json";
pub const record_dir = ".catalog";

pub const Entry = struct {
    package: []const u8,
    name: []const u8,
    summary: []const u8,
    categories: []const []const u8,
    icon: []const u8,
    /// An app: its desktop file's name without `.desktop` (what an AppStream add-on names in `<extends>`).
    /// An add-on: its AppStream component id.
    id: []const u8 = "",
    /// Set only for an add-on (AppStream `<component type="addon">`): the ids of the apps it extends.
    extends: []const []const u8 = &.{},
    /// Search words the entry gives for itself: a desktop entry's `Keywords` (plain key), an add-on's untranslated
    /// `<keyword>`s. A software centre matches a search against them as well as the name and summary.
    keywords: []const []const u8 = &.{},
};

/// The value of a desktop entry key with its escapes undone (`\s` space, `\n`, `\t`, `\r`, `\\`);
/// `\;` stays `\;` when `keep_semicolon` (a list is split on the plain ones first).
fn unescape(arena: Allocator, s: []const u8, keep_semicolon: bool) Allocator.Error![]const u8 {
    if (std.mem.indexOfScalar(u8, s, '\\') == null) return s;
    var out: std.ArrayList(u8) = .empty;
    var i: usize = 0;
    while (i < s.len) : (i += 1) {
        if (s[i] != '\\' or i + 1 == s.len) {
            try out.append(arena, s[i]);
            continue;
        }
        i += 1;
        switch (s[i]) {
            's' => try out.append(arena, ' '),
            'n' => try out.append(arena, '\n'),
            't' => try out.append(arena, '\t'),
            'r' => try out.append(arena, '\r'),
            '\\' => try out.append(arena, '\\'),
            ';' => {
                if (keep_semicolon) try out.append(arena, '\\');
                try out.append(arena, ';');
            },
            else => {
                try out.append(arena, '\\');
                try out.append(arena, s[i]);
            },
        }
    }
    return out.items;
}

/// "A;B;C;" into its items; `\;` does not split.
fn splitList(arena: Allocator, s: []const u8) Allocator.Error![]const []const u8 {
    var items: std.ArrayList([]const u8) = .empty;
    var start: usize = 0;
    var i: usize = 0;
    while (i <= s.len) : (i += 1) {
        const at_end = i == s.len;
        if (!at_end and s[i] == '\\') {
            i += 1; // the escaped character belongs to the item
            continue;
        }
        if (at_end or s[i] == ';') {
            const item = std.mem.trim(u8, s[start..@min(i, s.len)], " \t");
            if (item.len > 0) try items.append(arena, try unescape(arena, item, false));
            start = i + 1;
        }
    }
    return items.items;
}

fn isTrue(v: []const u8) bool {
    return std.mem.eql(u8, v, "true") or std.mem.eql(u8, v, "1");
}

/// One desktop entry file. Null when it is not one the catalog lists: no [Desktop Entry] group,
/// a Type other than Application, NoDisplay or Hidden set, or no Name. Only the plain keys are read
/// (Name, Comment, Categories, Icon, Keywords), never the localised ones (Name[de]). The summary is the
/// Comment, else `fallback_summary` (the package's own).
pub fn parseDesktop(arena: Allocator, package: []const u8, fallback_summary: []const u8, text: []const u8) Allocator.Error!?Entry {
    var in_group = false;
    var found_group = false;
    var name: []const u8 = "";
    var comment: []const u8 = "";
    var categories: []const u8 = "";
    var icon: []const u8 = "";
    var keywords: []const u8 = "";
    var typ: []const u8 = "";
    var no_display = false;
    var hidden = false;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \t\r");
        if (line.len == 0 or line[0] == '#') continue;
        if (line[0] == '[') {
            in_group = std.mem.eql(u8, line, "[Desktop Entry]");
            if (in_group) found_group = true;
            continue;
        }
        if (!in_group) continue;
        const eq = std.mem.indexOfScalar(u8, line, '=') orelse continue;
        const key = std.mem.trim(u8, line[0..eq], " \t");
        const val = std.mem.trim(u8, line[eq + 1 ..], " \t");
        if (std.mem.eql(u8, key, "Name")) name = val else if (std.mem.eql(u8, key, "Comment")) comment = val else if (std.mem.eql(u8, key, "Categories")) categories = val else if (std.mem.eql(u8, key, "Icon")) icon = val else if (std.mem.eql(u8, key, "Keywords")) keywords = val else if (std.mem.eql(u8, key, "Type")) typ = val else if (std.mem.eql(u8, key, "NoDisplay")) no_display = isTrue(val) else if (std.mem.eql(u8, key, "Hidden")) hidden = isTrue(val);
    }
    if (!found_group or !std.mem.eql(u8, typ, "Application") or no_display or hidden or name.len == 0) return null;
    return .{
        .package = package,
        .name = try unescape(arena, name, false),
        .summary = if (comment.len > 0) try unescape(arena, comment, false) else fallback_summary,
        .categories = try splitList(arena, categories),
        .icon = try unescape(arena, icon, false),
        .keywords = try splitList(arena, keywords),
    };
}

fn jsonString(arena: Allocator, out: *std.ArrayList(u8), s: []const u8) Allocator.Error!void {
    try out.append(arena, '"');
    for (s) |c| switch (c) {
        '"' => try out.appendSlice(arena, "\\\""),
        '\\' => try out.appendSlice(arena, "\\\\"),
        '\n' => try out.appendSlice(arena, "\\n"),
        '\r' => try out.appendSlice(arena, "\\r"),
        '\t' => try out.appendSlice(arena, "\\t"),
        0...8, 11, 12, 14...31 => try out.appendSlice(arena, try std.fmt.allocPrint(arena, "\\u{x:0>4}", .{c})),
        else => try out.append(arena, c),
    };
    try out.append(arena, '"');
}

/// One entry as one line, fixed key order: `  {"package":"x","name":"X",...}` (no comma).
pub fn entryLine(arena: Allocator, e: Entry) Allocator.Error![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    try out.appendSlice(arena, "  {\"package\":");
    try jsonString(arena, &out, e.package);
    try out.appendSlice(arena, ",\"name\":");
    try jsonString(arena, &out, e.name);
    try out.appendSlice(arena, ",\"summary\":");
    try jsonString(arena, &out, e.summary);
    try out.appendSlice(arena, ",\"categories\":[");
    for (e.categories, 0..) |c, i| {
        if (i > 0) try out.append(arena, ',');
        try jsonString(arena, &out, c);
    }
    try out.appendSlice(arena, "],\"icon\":");
    try jsonString(arena, &out, e.icon);
    if (e.id.len > 0) {
        try out.appendSlice(arena, ",\"id\":");
        try jsonString(arena, &out, e.id);
    }
    if (e.extends.len > 0) {
        try out.appendSlice(arena, ",\"kind\":\"addon\",\"extends\":[");
        for (e.extends, 0..) |x, i| {
            if (i > 0) try out.append(arena, ',');
            try jsonString(arena, &out, x);
        }
        try out.append(arena, ']');
    }
    if (e.keywords.len > 0) {
        try out.appendSlice(arena, ",\"keywords\":[");
        for (e.keywords, 0..) |k, i| {
            if (i > 0) try out.append(arena, ',');
            try jsonString(arena, &out, k);
        }
        try out.append(arena, ']');
    }
    try out.append(arena, '}');
    return out.items;
}

/// The XML escapes undone: `&amp;` `&lt;` `&gt;` `&quot;` `&apos;` (numeric ones are left as they are).
fn xmlUnescape(arena: Allocator, s: []const u8) Allocator.Error![]const u8 {
    if (std.mem.indexOfScalar(u8, s, '&') == null) return s;
    var out: std.ArrayList(u8) = .empty;
    var i: usize = 0;
    outer: while (i < s.len) {
        if (s[i] == '&') {
            const pairs = [_][2][]const u8{ .{ "&amp;", "&" }, .{ "&lt;", "<" }, .{ "&gt;", ">" }, .{ "&quot;", "\"" }, .{ "&apos;", "'" } };
            for (pairs) |pr| if (std.mem.startsWith(u8, s[i..], pr[0])) {
                try out.appendSlice(arena, pr[1]);
                i += pr[0].len;
                continue :outer;
            };
        }
        try out.append(arena, s[i]);
        i += 1;
    }
    return out.items;
}

/// The text of the first `<tag>...</tag>` (exactly that opening, so `<name xml:lang="de">` is not taken), trimmed.
fn xmlText(arena: Allocator, text: []const u8, comptime tag: []const u8) Allocator.Error!?[]const u8 {
    const open = "<" ++ tag ++ ">";
    const start = (std.mem.indexOf(u8, text, open) orelse return null) + open.len;
    const end = std.mem.indexOfPos(u8, text, start, "</" ++ tag ++ ">") orelse return null;
    return try xmlUnescape(arena, std.mem.trim(u8, text[start..end], " \t\r\n"));
}

/// An AppStream metainfo file that describes an add-on (`<component type="addon">` with at least one `<extends>`
/// and a `<name>`), else null. Only the untranslated `<name>` and `<summary>` are read; the summary falls back to
/// the package's own. An add-on is listed so that a software centre can offer it on the page of the app it extends.
pub fn parseAddon(arena: Allocator, package: []const u8, fallback_summary: []const u8, text: []const u8) Allocator.Error!?Entry {
    const c = std.mem.indexOf(u8, text, "<component") orelse return null;
    const tag_end = std.mem.indexOfScalarPos(u8, text, c, '>') orelse return null;
    const tag = text[c..tag_end];
    if (std.mem.indexOf(u8, tag, "type=\"addon\"") == null and std.mem.indexOf(u8, tag, "type='addon'") == null) return null;
    const name = (try xmlText(arena, text, "name")) orelse return null;
    if (name.len == 0) return null;
    var extends: std.ArrayList([]const u8) = .empty;
    var pos: usize = 0;
    while (std.mem.indexOfPos(u8, text, pos, "<extends>")) |s| {
        const start = s + "<extends>".len;
        const end = std.mem.indexOfPos(u8, text, start, "</extends>") orelse break;
        const x = try xmlUnescape(arena, std.mem.trim(u8, text[start..end], " \t\r\n"));
        if (x.len > 0) try extends.append(arena, x);
        pos = end;
    }
    if (extends.items.len == 0) return null;
    // the untranslated keywords only: `<keyword>` exactly (a `<keyword xml:lang="de">` is not taken)
    var keywords: std.ArrayList([]const u8) = .empty;
    pos = 0;
    while (std.mem.indexOfPos(u8, text, pos, "<keyword>")) |s| {
        const start = s + "<keyword>".len;
        const end = std.mem.indexOfPos(u8, text, start, "</keyword>") orelse break;
        const k = try xmlUnescape(arena, std.mem.trim(u8, text[start..end], " \t\r\n"));
        if (k.len > 0) try keywords.append(arena, k);
        pos = end;
    }
    const summary = (try xmlText(arena, text, "summary")) orelse "";
    return .{
        .package = package,
        .name = name,
        .summary = if (summary.len > 0) summary else fallback_summary,
        .categories = &.{},
        .icon = "",
        .id = (try xmlText(arena, text, "id")) orelse "",
        .extends = extends.items,
        .keywords = keywords.items,
    };
}

/// A JSON list from entry lines (sorted by the caller or here), one entry per line.
pub fn joinLines(arena: Allocator, lines: []const []const u8) Allocator.Error![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    try out.appendSlice(arena, "[\n");
    for (lines, 0..) |l, i| {
        try out.appendSlice(arena, l);
        try out.appendSlice(arena, if (i + 1 < lines.len) ",\n" else "\n");
    }
    try out.appendSlice(arena, "]\n");
    return out.items;
}

/// The regular files of `dir` whose names end in `suffix`, sorted; none when there is no such folder.
fn filesEnding(arena: Allocator, io: std.Io, dir: []const u8, suffix: []const u8) ![]const []const u8 {
    var names: std.ArrayList([]const u8) = .empty;
    var d = Dir.cwd().openDir(io, dir, .{ .iterate = true }) catch return names.items;
    defer d.close(io);
    var it = d.iterate();
    while (it.next(io) catch null) |e| {
        if (e.kind == .file and std.mem.endsWith(u8, e.name, suffix)) try names.append(arena, try arena.dupe(u8, e.name));
    }
    std.mem.sort([]const u8, names.items, {}, lessThan);
    return names.items;
}

/// The entries of one package's file tree: the apps of usr/share/applications/*.desktop (regular files only),
/// each with its desktop file's name as its id, and the add-ons of usr/share/metainfo/*.xml (parseAddon).
pub fn scanPackage(arena: Allocator, io: std.Io, package: []const u8, summary: []const u8, files_dir: []const u8) ![]const Entry {
    var entries: std.ArrayList(Entry) = .empty;
    const apps = try std.fs.path.join(arena, &.{ files_dir, "usr/share/applications" });
    for (try filesEnding(arena, io, apps, ".desktop")) |n| {
        const text = Dir.cwd().readFileAlloc(io, try std.fs.path.join(arena, &.{ apps, n }), arena, .limited(1 << 20)) catch continue;
        if (try parseDesktop(arena, package, summary, text)) |entry| {
            var e = entry;
            e.id = n[0 .. n.len - ".desktop".len];
            try entries.append(arena, e);
        }
    }
    const meta = try std.fs.path.join(arena, &.{ files_dir, "usr/share/metainfo" });
    for (try filesEnding(arena, io, meta, ".xml")) |n| {
        const text = Dir.cwd().readFileAlloc(io, try std.fs.path.join(arena, &.{ meta, n }), arena, .limited(1 << 20)) catch continue;
        if (try parseAddon(arena, package, summary, text)) |entry| try entries.append(arena, entry);
    }
    return entries.items;
}

fn lessThan(_: void, a: []const u8, b: []const u8) bool {
    return std.mem.lessThan(u8, a, b);
}

/// Writes `<repo>/.catalog/<package>.json`: its entry lines, or an empty list. Replaced atomically.
pub fn writeRecord(arena: Allocator, io: std.Io, repo_dir: []const u8, package: []const u8, entries: []const Entry) !void {
    const dir = try std.fs.path.join(arena, &.{ repo_dir, record_dir });
    try Dir.cwd().createDirPath(io, dir);
    var lines: std.ArrayList([]const u8) = .empty;
    for (entries) |e| try lines.append(arena, try entryLine(arena, e));
    std.mem.sort([]const u8, lines.items, {}, lessThan);
    const final = try std.fmt.allocPrint(arena, "{s}/{s}.json", .{ dir, package });
    const part = try std.fmt.allocPrint(arena, "{s}.part", .{final});
    try Dir.cwd().writeFile(io, .{ .sub_path = part, .data = try joinLines(arena, lines.items) });
    try Dir.cwd().rename(part, Dir.cwd(), final, io);
}

/// The package name of an apk file name `<package>-<version>-r<N>.apk`, or null.
pub fn packageOfFile(file: []const u8) ?[]const u8 {
    if (!std.mem.endsWith(u8, file, ".apk")) return null;
    const stem = file[0 .. file.len - ".apk".len];
    const rdash = std.mem.lastIndexOf(u8, stem, "-r") orelse return null;
    for (stem[rdash + 2 ..]) |c| if (!std.ascii.isDigit(c)) return null;
    if (stem.len == rdash + 2) return null;
    const vdash = std.mem.lastIndexOfScalar(u8, stem[0..rdash], '-') orelse return null;
    return stem[0..vdash];
}

/// The catalog: the entry lines of every record whose package has an apk in `repo_dir`, sorted.
pub fn assemble(arena: Allocator, io: std.Io, repo_dir: []const u8) ![]const u8 {
    var have: std.StringHashMapUnmanaged(void) = .empty;
    {
        var d = try Dir.cwd().openDir(io, repo_dir, .{ .iterate = true });
        defer d.close(io);
        var it = d.iterate();
        while (it.next(io) catch null) |e| {
            if (packageOfFile(e.name)) |p| try have.put(arena, try arena.dupe(u8, p), {});
        }
    }
    var lines: std.ArrayList([]const u8) = .empty;
    const dir = try std.fs.path.join(arena, &.{ repo_dir, record_dir });
    var rd = Dir.cwd().openDir(io, dir, .{ .iterate = true }) catch return joinLines(arena, &.{});
    defer rd.close(io);
    var names: std.ArrayList([]const u8) = .empty;
    var it = rd.iterate();
    while (it.next(io) catch null) |e| {
        if (e.kind == .file and std.mem.endsWith(u8, e.name, ".json")) try names.append(arena, try arena.dupe(u8, e.name));
    }
    for (names.items) |n| {
        if (!have.contains(n[0 .. n.len - ".json".len])) continue;
        const text = Dir.cwd().readFileAlloc(io, try std.fs.path.join(arena, &.{ dir, n }), arena, .limited(16 << 20)) catch continue;
        var ls = std.mem.splitScalar(u8, text, '\n');
        while (ls.next()) |l| {
            if (!std.mem.startsWith(u8, l, "  {")) continue;
            try lines.append(arena, std.mem.trimEnd(u8, l, ","));
        }
    }
    std.mem.sort([]const u8, lines.items, {}, lessThan);
    return joinLines(arena, lines.items);
}

/// Packages in `repo_dir` that have no record yet (for `catalog --rebuild`): their apk file names.
pub fn unrecorded(arena: Allocator, io: std.Io, repo_dir: []const u8) ![]const []const u8 {
    var out: std.ArrayList([]const u8) = .empty;
    var d = try Dir.cwd().openDir(io, repo_dir, .{ .iterate = true });
    defer d.close(io);
    var it = d.iterate();
    while (it.next(io) catch null) |e| {
        const p = packageOfFile(e.name) orelse continue;
        const rec = try std.fmt.allocPrint(arena, "{s}/{s}/{s}.json", .{ repo_dir, record_dir, p });
        if (Dir.cwd().access(io, rec, .{})) |_| continue else |_| {}
        try out.append(arena, try arena.dupe(u8, e.name));
    }
    std.mem.sort([]const u8, out.items, {}, lessThan);
    return out.items;
}

/// Writes the catalog (atomically) and its signature: `<repo>/catalog.json` and `.sig`. `key` is the
/// repository's private key; openssl does the signing (the key is read by openssl only).
pub fn publish(arena: Allocator, io: std.Io, repo_dir: []const u8, key: []const u8) !void {
    try publishBytes(arena, io, repo_dir, key, catalog_name, try assemble(arena, io, repo_dir));
}

/// `<repo>/<name>` and `<name>.sig` from `data`, signed like Packages.adb (RSA SHA-256, base64): written beside the final names and
/// renamed, the signature first, so a reader that sees the new file finds a signature that matches it.
pub fn publishBytes(arena: Allocator, io: std.Io, repo_dir: []const u8, key: []const u8, name: []const u8, data: []const u8) !void {
    const final = try std.fs.path.join(arena, &.{ repo_dir, name });
    const part = try std.fmt.allocPrint(arena, "{s}.part", .{final});
    try Dir.cwd().writeFile(io, .{ .sub_path = part, .data = data });
    errdefer Dir.cwd().deleteFile(io, part) catch {};
    const sig_bin = try std.fmt.allocPrint(arena, "{s}.sigbin", .{final});
    defer Dir.cwd().deleteFile(io, sig_bin) catch {};
    const sign = try std.process.run(arena, io, .{ .argv = &.{ "openssl", "dgst", "-sha256", "-sign", key, "-out", sig_bin, part } });
    if (sign.term != .exited or sign.term.exited != 0) return error.SigningFailed;
    const b64 = try std.process.run(arena, io, .{ .argv = &.{ "openssl", "base64", "-A", "-in", sig_bin } });
    if (b64.term != .exited or b64.term.exited != 0 or b64.stdout.len == 0) return error.SigningFailed;
    const sig_part = try std.fmt.allocPrint(arena, "{s}.sig.part", .{final});
    try Dir.cwd().writeFile(io, .{ .sub_path = sig_part, .data = try std.fmt.allocPrint(arena, "{s}\n", .{std.mem.trim(u8, b64.stdout, " \r\n")}) });
    try Dir.cwd().rename(sig_part, Dir.cwd(), try std.fmt.allocPrint(arena, "{s}.sig", .{final}), io);
    try Dir.cwd().rename(part, Dir.cwd(), final, io);
}

/// `licenses.json` next to the catalog: which packages are free software (`dkbuild licenses --json`; src/scripts/licenses.py),
/// for every recipe and its declared subpackages, signed like the catalog. Unlike the catalog it also covers packages with no desktop entry.
pub const licenses_name = "licenses.json";

/// True when `<repo>/licenses.json` exists, is not older than the tree's licenses.toml, and names every package in `names`
/// (a package published since it was written makes it stale).
pub fn licensesCurrent(arena: Allocator, io: std.Io, root: []const u8, repo_dir: []const u8, names: []const []const u8) bool {
    const path = std.fs.path.join(arena, &.{ repo_dir, licenses_name }) catch return false;
    const st = Dir.cwd().statFile(io, path, .{}) catch return false;
    const toml = std.fs.path.join(arena, &.{ root, "licenses.toml" }) catch return false;
    if (Dir.cwd().statFile(io, toml, .{})) |t| {
        if (t.mtime.nanoseconds > st.mtime.nanoseconds) return false;
    } else |_| {}
    const text = Dir.cwd().readFileAlloc(io, path, arena, .limited(64 << 20)) catch return false;
    for (names) |n| {
        const needle = std.fmt.allocPrint(arena, "\"package\": \"{s}\"", .{n}) catch return false;
        if (std.mem.indexOf(u8, text, needle) == null) return false;
    }
    return true;
}

/// Runs the embedded licenses script over the tree's recipes and publishes its JSON (signed) in `repo_dir`.
pub fn publishLicenses(arena: Allocator, io: std.Io, root: []const u8, repo_dir: []const u8, key: []const u8) !void {
    const dir = try std.fs.path.join(arena, &.{ root, "work", "licenses" });
    try Dir.cwd().createDirPath(io, dir);
    const script = try std.fs.path.join(arena, &.{ dir, "licenses.py" });
    const json_path = try std.fs.path.join(arena, &.{ dir, "licenses.json" });
    try Dir.cwd().writeFile(io, .{ .sub_path = script, .data = @embedFile("scripts/licenses.py") });
    const run = try std.process.run(arena, io, .{ .argv = &.{ "python3", "-I", script, root, "--json", json_path } });
    if (run.term != .exited or run.term.exited != 0) return error.LicensesFailed;
    const data = try Dir.cwd().readFileAlloc(io, json_path, arena, .limited(64 << 20));
    try publishBytes(arena, io, repo_dir, key, licenses_name, data);
}

// ---- tests ---------------------------------------------------------------------------------------------------

fn testArena() std.heap.ArenaAllocator {
    return std.heap.ArenaAllocator.init(std.testing.allocator);
}

test "a desktop entry: the plain keys, categories split, escapes undone" {
    var st = testArena();
    defer st.deinit();
    const a = st.allocator();
    const text =
        \\# a comment
        \\[Desktop Entry]
        \\Type=Application
        \\Name=Image \sEditor
        \\Name[de]=Bildbearbeitung
        \\Comment=Edit pictures; "quickly"
        \\Comment[de]=Bilder
        \\Categories=Graphics;RasterGraphics;GTK;
        \\Icon=pinta
        \\
        \\[Desktop Action new]
        \\Name=New image
    ;
    const e = (try parseDesktop(a, "pinta", "Fallback", text)).?;
    try std.testing.expectEqualStrings("pinta", e.package);
    try std.testing.expectEqualStrings("Image  Editor", e.name);
    try std.testing.expectEqualStrings("Edit pictures; \"quickly\"", e.summary);
    try std.testing.expectEqual(@as(usize, 3), e.categories.len);
    try std.testing.expectEqualStrings("Graphics", e.categories[0]);
    try std.testing.expectEqualStrings("GTK", e.categories[2]);
    try std.testing.expectEqualStrings("pinta", e.icon);
}

test "a desktop entry that is not listed: NoDisplay, Hidden, another Type, no group, no Name" {
    var st = testArena();
    defer st.deinit();
    const a = st.allocator();
    try std.testing.expect((try parseDesktop(a, "p", "s", "[Desktop Entry]\nType=Application\nName=X\nNoDisplay=true\n")) == null);
    try std.testing.expect((try parseDesktop(a, "p", "s", "[Desktop Entry]\nType=Application\nName=X\nHidden=true\n")) == null);
    try std.testing.expect((try parseDesktop(a, "p", "s", "[Desktop Entry]\nType=Link\nName=X\nURL=x\n")) == null);
    try std.testing.expect((try parseDesktop(a, "p", "s", "[Desktop Entry]\nName=X\n")) == null);
    try std.testing.expect((try parseDesktop(a, "p", "s", "Type=Application\nName=X\n")) == null);
    try std.testing.expect((try parseDesktop(a, "p", "s", "[Desktop Entry]\nType=Application\nName=\n")) == null);
    // NoDisplay=false is fine
    try std.testing.expect((try parseDesktop(a, "p", "s", "[Desktop Entry]\nType=Application\nName=X\nNoDisplay=false\n")) != null);
}

test "no Comment: the package's summary; no Categories or Icon: empty" {
    var st = testArena();
    defer st.deinit();
    const e = (try parseDesktop(st.allocator(), "htop", "Interactive process viewer", "[Desktop Entry]\nType=Application\nName=htop\n")).?;
    try std.testing.expectEqualStrings("Interactive process viewer", e.summary);
    try std.testing.expectEqual(@as(usize, 0), e.categories.len);
    try std.testing.expectEqualStrings("", e.icon);
}

test "an escaped semicolon stays inside a category" {
    var st = testArena();
    defer st.deinit();
    const e = (try parseDesktop(st.allocator(), "p", "s", "[Desktop Entry]\nType=Application\nName=X\nCategories=A\\;B;C;\n")).?;
    try std.testing.expectEqual(@as(usize, 2), e.categories.len);
    try std.testing.expectEqualStrings("A;B", e.categories[0]);
    try std.testing.expectEqualStrings("C", e.categories[1]);
}

test "an entry line is valid JSON with the keys in a fixed order, and escapes" {
    var st = testArena();
    defer st.deinit();
    const a = st.allocator();
    const line = try entryLine(a, .{ .package = "p", .name = "A \"b\"\\c", .summary = "tab\there\nnew \x01", .categories = &.{ "X", "Y" }, .icon = "i" });
    try std.testing.expectEqualStrings("  {\"package\":\"p\",\"name\":\"A \\\"b\\\"\\\\c\",\"summary\":\"tab\\there\\nnew \\u0001\",\"categories\":[\"X\",\"Y\"],\"icon\":\"i\"}", line);
    // and it parses
    const parsed = try std.json.parseFromSliceLeaky(std.json.Value, a, line, .{});
    try std.testing.expectEqualStrings("A \"b\"\\c", parsed.object.get("name").?.string);
    try std.testing.expectEqual(@as(usize, 2), parsed.object.get("categories").?.array.items.len);
}

test "an AppStream add-on: id, untranslated name and summary, every extends; escapes undone" {
    var st = testArena();
    defer st.deinit();
    const a = st.allocator();
    const text =
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<component type="addon">
        \\  <id>org.fenriros.soundfont.Fluid</id>
        \\  <extends>org.musescore.MuseScore</extends>
        \\  <extends> fluidsynth </extends>
        \\  <name xml:lang="de">Fluid-Klangbank</name>
        \\  <name>Fluid &amp; GS soundfonts</name>
        \\  <summary>General MIDI sounds</summary>
        \\</component>
    ;
    const e = (try parseAddon(a, "soundfont-fluid", "Fallback", text)).?;
    try std.testing.expectEqualStrings("soundfont-fluid", e.package);
    try std.testing.expectEqualStrings("org.fenriros.soundfont.Fluid", e.id);
    try std.testing.expectEqualStrings("Fluid & GS soundfonts", e.name);
    try std.testing.expectEqualStrings("General MIDI sounds", e.summary);
    try std.testing.expectEqual(@as(usize, 2), e.extends.len);
    try std.testing.expectEqualStrings("org.musescore.MuseScore", e.extends[0]);
    try std.testing.expectEqualStrings("fluidsynth", e.extends[1]);
    const line = try entryLine(a, e);
    try std.testing.expect(std.mem.endsWith(u8, line, ",\"icon\":\"\",\"id\":\"org.fenriros.soundfont.Fluid\",\"kind\":\"addon\",\"extends\":[\"org.musescore.MuseScore\",\"fluidsynth\"]}"));
    _ = try std.json.parseFromSliceLeaky(std.json.Value, a, line, .{});
}

test "not an add-on: an app's metainfo, no extends, no name" {
    var st = testArena();
    defer st.deinit();
    const a = st.allocator();
    try std.testing.expect((try parseAddon(a, "p", "s", "<component type=\"desktop-application\"><id>x</id><name>X</name></component>")) == null);
    try std.testing.expect((try parseAddon(a, "p", "s", "<component type=\"addon\"><id>x</id><name>X</name></component>")) == null);
    try std.testing.expect((try parseAddon(a, "p", "s", "<component type=\"addon\"><id>x</id><extends>y</extends></component>")) == null);
    // no summary: the package's
    const e = (try parseAddon(a, "p", "Pkg summary", "<component type='addon'><name>X</name><extends>y</extends></component>")).?;
    try std.testing.expectEqualStrings("Pkg summary", e.summary);
}

test "the catalog is a JSON list; empty is a list" {
    var st = testArena();
    defer st.deinit();
    const a = st.allocator();
    try std.testing.expectEqualStrings("[\n]\n", try joinLines(a, &.{}));
    const two = try joinLines(a, &.{ "  {\"a\":1}", "  {\"a\":2}" });
    try std.testing.expectEqualStrings("[\n  {\"a\":1},\n  {\"a\":2}\n]\n", two);
    const v = try std.json.parseFromSliceLeaky(std.json.Value, a, two, .{});
    try std.testing.expectEqual(@as(usize, 2), v.array.items.len);
}

test "packageOfFile" {
    try std.testing.expectEqualStrings("htop", packageOfFile("htop-3.5.3-r3.apk").?);
    try std.testing.expectEqualStrings("llvm-libcxx-devel", packageOfFile("llvm-libcxx-devel-23.1.5-r11.apk").?);
    try std.testing.expectEqualStrings("gtk+3", packageOfFile("gtk+3-3.24.43-r13.apk").?);
    try std.testing.expect(packageOfFile("Packages.adb") == null);
    try std.testing.expect(packageOfFile("htop-3.5.3.apk") == null);
    try std.testing.expect(packageOfFile("x-1-r.apk") == null);
}

test "scanPackage reads usr/share/applications, assemble merges the records of packages that are there" {
    const io = std.testing.io;
    var st = testArena();
    defer st.deinit();
    const a = st.allocator();
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const base = try tmp.dir.realPathFileAlloc(io, ".", a);
    try tmp.dir.createDirPath(io, "files/usr/share/applications");
    try tmp.dir.writeFile(io, .{ .sub_path = "files/usr/share/applications/b.desktop", .data = "[Desktop Entry]\nType=Application\nName=Beta\nComment=The second\nCategories=Utility;\nIcon=beta\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "files/usr/share/applications/a.desktop", .data = "[Desktop Entry]\nType=Application\nName=Alpha\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "files/usr/share/applications/hidden.desktop", .data = "[Desktop Entry]\nType=Application\nName=H\nNoDisplay=true\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "files/usr/share/applications/not-an-entry.txt", .data = "x" });
    try tmp.dir.createDirPath(io, "files/usr/share/metainfo");
    try tmp.dir.writeFile(io, .{ .sub_path = "files/usr/share/metainfo/tool.metainfo.xml", .data = "<component type=\"desktop-application\"><id>tool</id><name>Tool</name></component>" });
    const files = try std.fs.path.join(a, &.{ base, "files" });
    const got = try scanPackage(a, io, "tool", "A tool", files);
    try std.testing.expectEqual(@as(usize, 2), got.len);
    try std.testing.expectEqualStrings("Alpha", got[0].name);
    try std.testing.expectEqualStrings("A tool", got[0].summary);
    try std.testing.expectEqualStrings("a", got[0].id); // the desktop file's name

    // a repository with two packages that have apks and one record whose apk is gone
    try tmp.dir.createDirPath(io, "repo");
    const repo = try std.fs.path.join(a, &.{ base, "repo" });
    try tmp.dir.writeFile(io, .{ .sub_path = "repo/tool-1-r1.apk", .data = "x" });
    try tmp.dir.writeFile(io, .{ .sub_path = "repo/other-2-r3.apk", .data = "x" });
    try tmp.dir.writeFile(io, .{ .sub_path = "repo/nothing-1-r1.apk", .data = "x" });
    try writeRecord(a, io, repo, "tool", got);
    try writeRecord(a, io, repo, "other", &.{.{ .package = "other", .name = "Zed", .summary = "z", .categories = &.{}, .icon = "" }});
    try writeRecord(a, io, repo, "nothing", &.{});
    try writeRecord(a, io, repo, "removed", &.{.{ .package = "removed", .name = "Gone", .summary = "g", .categories = &.{}, .icon = "" }});
    const json = try assemble(a, io, repo);
    const v = try std.json.parseFromSliceLeaky(std.json.Value, a, json, .{});
    try std.testing.expectEqual(@as(usize, 3), v.array.items.len); // Alpha, Beta, Zed: not Gone, not the empty one
    try std.testing.expectEqualStrings("other", v.array.items[0].object.get("package").?.string); // sorted by package, then name
    try std.testing.expectEqualStrings("Zed", v.array.items[0].object.get("name").?.string);
    try std.testing.expectEqualStrings("Alpha", v.array.items[1].object.get("name").?.string);
    // the same input gives the same bytes
    try std.testing.expectEqualStrings(json, try assemble(a, io, repo));
    // nothing is "unrecorded" once all three apks have a record; a new apk is
    try std.testing.expectEqual(@as(usize, 0), (try unrecorded(a, io, repo)).len);
    try tmp.dir.writeFile(io, .{ .sub_path = "repo/newcomer-1-r1.apk", .data = "x" });
    const un = try unrecorded(a, io, repo);
    try std.testing.expectEqual(@as(usize, 1), un.len);
    try std.testing.expectEqualStrings("newcomer-1-r1.apk", un[0]);
}

test "a record is replaced, not appended to (a rebuilt package)" {
    const io = std.testing.io;
    var st = testArena();
    defer st.deinit();
    const a = st.allocator();
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const repo = try tmp.dir.realPathFileAlloc(io, ".", a);
    try tmp.dir.writeFile(io, .{ .sub_path = "p-1-r1.apk", .data = "x" });
    try writeRecord(a, io, repo, "p", &.{.{ .package = "p", .name = "Old", .summary = "", .categories = &.{}, .icon = "" }});
    try writeRecord(a, io, repo, "p", &.{.{ .package = "p", .name = "New", .summary = "", .categories = &.{}, .icon = "" }});
    const v = try std.json.parseFromSliceLeaky(std.json.Value, a, try assemble(a, io, repo), .{});
    try std.testing.expectEqual(@as(usize, 1), v.array.items.len);
    try std.testing.expectEqualStrings("New", v.array.items[0].object.get("name").?.string);
}

test "licensesCurrent: missing, stale (a package it lacks), and current" {
    const io = std.testing.io;
    var st = testArena();
    defer st.deinit();
    const a = st.allocator();
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const base = try tmp.dir.realPathFileAlloc(io, ".", a);
    try std.testing.expect(!licensesCurrent(a, io, base, base, &.{"htop"}));
    try tmp.dir.writeFile(io, .{ .sub_path = licenses_name, .data = "[\n {\n  \"package\": \"htop\",\n  \"status\": \"free\"\n }\n]\n" });
    try std.testing.expect(licensesCurrent(a, io, base, base, &.{"htop"}));
    try std.testing.expect(!licensesCurrent(a, io, base, base, &.{ "htop", "reticulum" }));
}

test "keywords: a desktop entry's plain Keywords, an add-on's untranslated <keyword>s, in the JSON line" {
    var st = testArena();
    defer st.deinit();
    const a = st.allocator();
    const desktop =
        \\[Desktop Entry]
        \\Type=Application
        \\Name=Performous
        \\Comment=Karaoke game
        \\Keywords=singing;karaoke;voice\;pitch;
        \\Keywords[de]=Singen;
    ;
    const e = (try parseDesktop(a, "performous", "", desktop)).?;
    try std.testing.expectEqual(@as(usize, 3), e.keywords.len);
    try std.testing.expectEqualStrings("singing", e.keywords[0]);
    try std.testing.expectEqualStrings("voice;pitch", e.keywords[2]);
    const line = try entryLine(a, e);
    const v = try std.json.parseFromSliceLeaky(std.json.Value, a, line, .{});
    try std.testing.expectEqualStrings("karaoke", v.object.get("keywords").?.array.items[1].string);
    // no Keywords: no key in the line (older readers and records are unchanged)
    const plain = (try parseDesktop(a, "x", "", "[Desktop Entry]\nType=Application\nName=X\n")).?;
    try std.testing.expect(std.mem.indexOf(u8, try entryLine(a, plain), "keywords") == null);

    const addon =
        \\<component type="addon"><id>org.example.Songs</id><name>Songs</name><extends>org.example.App</extends>
        \\<keywords><keyword>songs</keyword><keyword xml:lang="de">Lieder</keyword><keyword>R&amp;B</keyword></keywords></component>
    ;
    const d = (try parseAddon(a, "songs", "", addon)).?;
    try std.testing.expectEqual(@as(usize, 2), d.keywords.len);
    try std.testing.expectEqualStrings("songs", d.keywords[0]);
    try std.testing.expectEqualStrings("R&B", d.keywords[1]);
}
