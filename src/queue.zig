//! Packages queued for a running `pkg` or `world` (docs/known-issues.md). `dkbuild enqueue [NAME...]` writes one file per name into
//! work/queue/ (a temporary name first, then a rename, so a half-written file is never read); with no name it writes `_replan`, which only asks
//! for a new plan (to pick up recipes edited since the run began). The run looks in the directory (src/sched.zig), starts nothing new,
//! lets the running builds end, and src/main.zig then builds the queued names first and starts the original command again.
//! No lock is needed to enqueue: the directory is the whole interface.

const std = @import("std");
const Io = std.Io;
const Dir = Io.Dir;
const Allocator = std.mem.Allocator;

pub const replan_name = "_replan";

pub fn dirPath(arena: Allocator, root: []const u8) Allocator.Error![]const u8 {
    return std.fs.path.join(arena, &.{ root, "work", "queue" });
}

/// A package name as the recipes spell them: letters, digits and . _ + -, not starting with - or ., or the re-plan marker.
pub fn validName(name: []const u8) bool {
    if (std.mem.eql(u8, name, replan_name)) return true;
    if (name.len == 0 or name.len > 120) return false;
    if (name[0] == '-' or name[0] == '.') return false;
    for (name) |c| switch (c) {
        'a'...'z', 'A'...'Z', '0'...'9', '.', '_', '+', '-' => {},
        else => return false,
    };
    return true;
}

/// Writes the names (or the re-plan marker, with none) into the queue directory.
pub fn enqueue(arena: Allocator, io: Io, root: []const u8, names: []const []const u8) !void {
    const dir = try dirPath(arena, root);
    try Dir.cwd().createDirPath(io, dir);
    if (names.len == 0) return put(arena, io, dir, replan_name);
    for (names) |n| if (!validName(n) or std.mem.eql(u8, n, replan_name)) {
        std.debug.print("error: '{s}' is not a package name\n", .{n});
        return error.InvalidName;
    };
    for (names) |n| try put(arena, io, dir, n);
}

fn put(arena: Allocator, io: Io, dir: []const u8, name: []const u8) !void {
    const tmp = try std.fmt.allocPrint(arena, "{s}/.tmp-{s}", .{ dir, name });
    const dest = try std.fmt.allocPrint(arena, "{s}/{s}", .{ dir, name });
    try Dir.cwd().writeFile(io, .{ .sub_path = tmp, .data = "" });
    try Dir.cwd().rename(tmp, Dir.cwd(), dest, io);
}

/// Is anything waiting? Files whose names start with a dot are being written and do not count.
pub fn pending(io: Io, dir: []const u8) bool {
    var d = Dir.cwd().openDir(io, dir, .{ .iterate = true }) catch return false;
    defer d.close(io);
    var it = d.iterate();
    while (it.next(io) catch return false) |e| {
        if (e.name.len > 0 and e.name[0] != '.') return true;
    }
    return false;
}

/// The queued package names, in name order; the files (and the re-plan marker) are removed.
pub fn take(arena: Allocator, io: Io, dir: []const u8) Allocator.Error![]const []const u8 {
    var names: std.ArrayList([]const u8) = .empty;
    var all: std.ArrayList([]const u8) = .empty;
    var d = Dir.cwd().openDir(io, dir, .{ .iterate = true }) catch return names.items;
    defer d.close(io);
    var it = d.iterate();
    while (it.next(io) catch null) |e| {
        if (e.name.len == 0 or e.name[0] == '.') continue;
        const copy = try arena.dupe(u8, e.name);
        try all.append(arena, copy);
        if (!std.mem.eql(u8, copy, replan_name)) try names.append(arena, copy);
    }
    for (all.items) |n| d.deleteFile(io, n) catch {};
    std.mem.sort([]const u8, names.items, {}, struct {
        fn lt(_: void, a: []const u8, b: []const u8) bool {
            return std.mem.order(u8, a, b) == .lt;
        }
    }.lt);
    return names.items;
}

test "package names" {
    try std.testing.expect(validName("gcc"));
    try std.testing.expect(validName("lua5.1"));
    try std.testing.expect(validName("gtk+3"));
    try std.testing.expect(validName(replan_name));
    try std.testing.expect(!validName(""));
    try std.testing.expect(!validName("-rf"));
    try std.testing.expect(!validName(".hidden"));
    try std.testing.expect(!validName("a/b"));
    try std.testing.expect(!validName("../x"));
    try std.testing.expect(!validName("a b"));
}

test "enqueue, pending and take" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const a = arena_state.allocator();
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    const root = try tmp.dir.realPathFileAlloc(io, ".", a);
    const dir = try dirPath(a, root);
    try std.testing.expect(!pending(io, dir));
    try enqueue(a, io, root, &.{ "zlib", "abc" });
    try std.testing.expect(pending(io, dir));
    try enqueue(a, io, root, &.{});
    const got = try take(a, io, dir);
    try std.testing.expectEqual(@as(usize, 2), got.len);
    try std.testing.expectEqualStrings("abc", got[0]);
    try std.testing.expectEqualStrings("zlib", got[1]);
    try std.testing.expect(!pending(io, dir));
    try std.testing.expectError(error.InvalidName, enqueue(a, io, root, &.{"../evil"}));
}
