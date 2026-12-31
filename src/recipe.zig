//! Recipe model, reader and validation (SPEC.md section 5).
//!
//! The TOML is parsed by toml-zig (`cfg.parse`); this file checks the types
//! and rejects everything section 5 does not define. Unknown keys are errors
//! (5.1).

const std = @import("std");
const toml = @import("toml");
const cfg = @import("cfg.zig");
const Allocator = std.mem.Allocator;

pub const Source = union(enum) {
    /// `{ url, sha256 }`, and `unpack = false` for an archive the build wants
    /// as a file (copied to /build/sources/<name>, like any non-tar source).
    tarball: struct { url: []const u8, sha256: []const u8, unpack: bool = true, name: ?[]const u8 = null },
    /// `{ git, tag }` or `{ git, commit }`; `ref` is whichever was given.
    git: struct { url: []const u8, ref: []const u8 },
};

pub const Subpackage = struct {
    name: []const u8,
    summary: []const u8,
    paths: []const []const u8,
    /// Packages this one needs, besides what the scan finds.
    depends: []const []const u8 = &.{},
    /// apk's install_if: installed automatically once all of these are.
    install_if: []const []const u8 = &.{},
    /// Names this subpackage provides besides what the scan finds (`so:libgccjit.so.0` for a library kept in a
    /// directory the scanner does not read, where the programs linked to it have a RUNPATH).
    provides: []const []const u8 = &.{},
    /// Made even when no file matches `paths` (a group that only depends).
    empty: bool = false,
    /// A part of what the package is to those who build against it (one library per toolkit, split out for installed
    /// systems): a build root that takes the package takes this too, and -devel depends on it (SPEC 5.7).
    with_main: bool = false,
};

pub const Recipe = struct {
    name: []const u8,
    version: []const u8,
    /// The release this architecture's packages get: the recipe's `release` plus its table's `release_extra`.
    release: u32,
    /// The part of `release` from [arch.<arch>] release_extra (0 without one). Raised for a change to one
    /// architecture, which must leave the others' numbers alone. Never lower or remove it: a number would repeat.
    release_extra: u32 = 0,
    summary: []const u8,
    description: ?[]const u8 = null,
    license: []const u8,
    homepage: ?[]const u8 = null,
    source: []const Source,
    patches: []const []const u8 = &.{},
    archs: []const []const u8 = &.{},
    hostdeps: []const []const u8 = &.{},
    builddeps: []const []const u8 = &.{},
    checkdeps: []const []const u8 = &.{},
    rundeps: []const []const u8 = &.{},
    /// selfhost: what the build needs instead of its own earlier package when
    /// repo/ has none yet (the first, "stage 0" build: dotnet from Microsoft's
    /// SDK). Never used again once one build exists.
    stage0deps: []const []const u8 = &.{},
    /// Names the main package provides besides what the scan finds
    /// (`so:libgcc_s.so.1` for a link the scanner cannot see through).
    provides: []const []const u8 = &.{},
    /// Paths the dependency scan skips (globs from the package root, `*`
    /// inside one component, a trailing `/**` for a whole tree): files built
    /// for other systems that the package carries as data (metasploit's
    /// payloads), whose needs are not this system's.
    noscan: []const []const u8 = &.{},
    /// Packages whose files the main package may take over (apk `replaces`):
    /// for a package that supersedes another.
    replaces: []const []const u8 = &.{},
    /// Directories whose changes run the main package's `scripts/trigger`
    /// (apk triggers: sd-tools applies /usr/lib/sysusers.d and tmpfiles.d).
    triggers: []const []const u8 = &.{},
    options: []const []const u8 = &.{},
    environment: ?[]const u8 = null,
    /// nugetdeps and mavendeps: the commands that restore the source's NuGet packages. Run
    /// once per source with the network, to fill the shared store (SPEC.md 7.4).
    restore: ?[]const u8 = null,
    setup: ?[]const u8 = null,
    build: ?[]const u8 = null,
    check: ?[]const u8 = null,
    install: []const u8,
    subpackages: []const Subpackage = &.{},
};

/// Whether `arch` is an architecture dkbuild knows.
pub fn known(arch: []const u8) bool {
    return contains(&known_archs, arch);
}

/// Whether `archs` lets the package be built for `arch`: no list means every architecture; names list the only ones;
/// "!name" excludes one (a list of exclusions alone allows all others).
pub fn supportsArch(archs: []const []const u8, arch: []const u8) bool {
    var named_any = false;
    var named = false;
    for (archs) |a| {
        if (a.len > 0 and a[0] == '!') {
            if (std.mem.eql(u8, a[1..], arch)) return false;
            continue;
        }
        named_any = true;
        if (std.mem.eql(u8, a, arch)) named = true;
    }
    return named or !named_any;
}

test "[arch.x] adds to the recipe for x alone, and every table is checked" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const head = "name = \"x\"\nversion = \"1\"\nrelease = 1\nsummary = \"s\"\nlicense = \"MIT\"\nbuilddeps = [\"zlib-devel\"]\npatches = [\"all.patch\"]\nsource = [{ url = \"u\", sha256 = \"0000000000000000000000000000000000000000000000000000000000000000\" }]\nenvironment = \"A=1\"\ninstall = \"true\"\n";
    const text = head ++ "\n[arch.x86_64]\nhostdeps = [\"nasm\"]\n\n[arch.aarch64]\npatches = [\"neon.patch\"]\nenvironment = \"B=2\"\n";
    var diag: Diagnostic = .{};
    const x = try parseFor(a, text, "x86_64", &diag);
    try std.testing.expectEqual(@as(usize, 1), x.hostdeps.len);
    try std.testing.expectEqual(@as(usize, 1), x.patches.len);
    try std.testing.expectEqualStrings("A=1", x.environment.?);
    const arm = try parseFor(a, text, "aarch64", &diag);
    try std.testing.expectEqual(@as(usize, 0), arm.hostdeps.len);
    try std.testing.expectEqualStrings("neon.patch", arm.patches[1]);
    try std.testing.expectEqualStrings("A=1\nB=2", arm.environment.?);
    const none = try parseFor(a, text, "riscv64", &diag);
    try std.testing.expectEqualStrings("zlib-devel", none.builddeps[0]);
    try std.testing.expectEqual(@as(usize, 0), none.hostdeps.len);
    // mistakes in another architecture's table are found too
    for ([_][]const u8{ "[arch.arm]\n", "[arch.aarch64]\nversion = \"2\"\n", "[arch.aarch64]\noptions = [\"nonsense\"]\n", "[arch.aarch64]\npatches = [\"../x\"]\n" }) |bad|
        try std.testing.expectError(error.InvalidRecipe, parseFor(a, try std.mem.concat(a, u8, &.{ head, bad }), "x86_64", &diag));
    const foreign = try foreignPatches(a, text, "x86_64");
    try std.testing.expectEqual(@as(usize, 1), foreign.len);
    try std.testing.expectEqualStrings("neon.patch", foreign[0]);
}

test "release_extra raises one architecture's release and nothing of another's" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    const text = "name = \"x\"\nversion = \"1\"\nrelease = 3\nsummary = \"s\"\nlicense = \"MIT\"\nsource = [{ url = \"u\", sha256 = \"0000000000000000000000000000000000000000000000000000000000000000\" }]\ninstall = \"true\"\n\n[arch.aarch64]\nrelease_extra = 2\n";
    var diag: Diagnostic = .{};
    const x = try parseFor(a, text, "x86_64", &diag);
    try std.testing.expectEqual(@as(u32, 3), x.release);
    try std.testing.expectEqual(@as(u32, 0), x.release_extra);
    const arm = try parseFor(a, text, "aarch64", &diag);
    try std.testing.expectEqual(@as(u32, 5), arm.release);
    try std.testing.expectEqual(@as(u32, 2), arm.release_extra);
    for ([_][]const u8{ "0", "-1", "\"1\"", "4294967295" }) |bad| {
        const t = try std.mem.replaceOwned(u8, a, text, "release_extra = 2", try std.fmt.allocPrint(a, "release_extra = {s}", .{bad}));
        try std.testing.expectError(error.InvalidRecipe, parseFor(a, t, "aarch64", &diag));
    }
}

test "archs: none means all, names limit, ! excludes" {
    try std.testing.expect(supportsArch(&.{}, "aarch64"));
    try std.testing.expect(supportsArch(&.{ "x86_64", "aarch64" }, "aarch64"));
    try std.testing.expect(!supportsArch(&.{"x86_64"}, "aarch64"));
    try std.testing.expect(!supportsArch(&.{"!riscv64"}, "riscv64"));
    try std.testing.expect(supportsArch(&.{"!riscv64"}, "aarch64"));
}

/// What went wrong, in words a recipe author can act on.
pub const Diagnostic = cfg.Diagnostic;

pub const Error = error{InvalidRecipe} || Allocator.Error;

const known_keys = [_][]const u8{
    "name",      "version",   "release",     "summary",     "description", "license",
    "homepage",  "source",    "patches",     "archs",       "hostdeps",    "builddeps",
    "checkdeps", "rundeps",   "options",     "environment", "restore",     "setup",       "build",
    "check",     "install",   "subpackages", "provides",    "triggers",    "replaces",    "stage0deps",
    "noscan",    "arch",
};

/// What an [arch.<name>] table may add to for that architecture (SPEC 6.1). Lists are added after the recipe's own;
/// `environment` is added after the recipe's. Nothing replaces or removes.
const arch_lists = [_][]const u8{ "hostdeps", "builddeps", "checkdeps", "rundeps", "patches", "options" };
const arch_keys = arch_lists ++ [_][]const u8{ "environment", "release_extra" };

const known_options = [_][]const u8{ "check", "cross", "strip", "lto", "static", "bootstrap", "zigdeps", "godeps", "cargodeps", "npmdeps", "yarnberry", "gradledeps", "mavendeps", "nugetdeps", "gemdeps", "pubdeps", "hackagedeps", "pydeps", "meta", "rootlayout", "repo-iso", "selfhost", "gcc", "libs-main", "hardening", "recipetests" };
const known_archs = [_][]const u8{ "x86_64", "aarch64", "riscv64" };

/// Parse and validate `text`. All returned memory lives in `arena`.
/// The directory that holds a package's recipe, relative to the project root:
/// `packages/<first letter>/<name>`. The letter keeps `packages/` small enough
/// to browse once the tree has hundreds of recipes.
pub fn dirPath(arena: Allocator, root: []const u8, name: []const u8) ![]const u8 {
    return std.fs.path.join(arena, &.{ root, "packages", name[0..1], name });
}

/// The recipe as the machine dkbuild runs on sees it (parseFor).
pub fn parse(arena: Allocator, text: []const u8, diag: *Diagnostic) Error!Recipe {
    return parseFor(arena, text, @tagName(@import("builtin").cpu.arch), diag);
}

/// The recipe as it is for `arch`: its own settings plus those of its [arch.<arch>] table. Every other
/// architecture's table is checked too, so that a mistake in one is found on any machine.
pub fn parseFor(arena: Allocator, text: []const u8, arch: []const u8, diag: *Diagnostic) Error!Recipe {
    for (known_archs) |other| {
        if (std.mem.eql(u8, other, arch) or !try hasArchTable(arena, text, other)) continue;
        _ = parseChecked(arena, text, other, diag) catch |err| return mapError(err);
    }
    return parseChecked(arena, text, arch, diag) catch |err| mapError(err);
}

fn mapError(err: cfg.Error) Error {
    return switch (err) {
        error.Invalid => error.InvalidRecipe,
        error.OutOfMemory => error.OutOfMemory,
    };
}

/// Whether `text` has a table for `arch` (false for text that is not TOML: parsing it says why).
fn hasArchTable(arena: Allocator, text: []const u8, arch: []const u8) Allocator.Error!bool {
    var ignored: Diagnostic = .{};
    const root = cfg.parse(arena, text, &ignored) catch |err| switch (err) {
        error.Invalid => return false,
        error.OutOfMemory => return error.OutOfMemory,
    };
    const v = root.get("arch") orelse return false;
    return switch (v) {
        .table => |t| t.get(arch) != null,
        else => false,
    };
}

/// The patches named only by the tables of other architectures than `arch`: not part of what `arch` builds, so not
/// of its hash either (inputs.zig). Empty for text that does not parse.
/// The name of a recipe's tests for dktest: `packages/<letter>/<name>/test.toml` (SPEC.md 5.10).
pub const test_file = "test.toml";

/// The recipes under `root` that have a test file, by name and sorted: what a recipe with the option `recipetests` (dktest) is
/// given at /dkbuild/tests, and hashes with its own inputs.
pub fn testRecipes(arena: Allocator, io: std.Io, root: []const u8) ![]const []const u8 {
    const Dir = std.Io.Dir;
    var names: std.ArrayList([]const u8) = .empty;
    var top = Dir.cwd().openDir(io, try std.fs.path.join(arena, &.{ root, "packages" }), .{ .iterate = true }) catch return &.{};
    defer top.close(io);
    var letters = top.iterate();
    while (try letters.next(io)) |letter| {
        if (letter.kind != .directory) continue;
        var ld = top.openDir(io, letter.name, .{ .iterate = true }) catch continue;
        defer ld.close(io);
        var recipes = ld.iterate();
        while (try recipes.next(io)) |e| {
            if (e.kind != .directory) continue;
            ld.access(io, try std.fs.path.join(arena, &.{ e.name, test_file }), .{}) catch continue;
            try names.append(arena, try arena.dupe(u8, e.name));
        }
    }
    std.mem.sort([]const u8, names.items, {}, struct {
        fn lt(_: void, a: []const u8, b: []const u8) bool {
            return std.mem.lessThan(u8, a, b);
        }
    }.lt);
    return names.toOwnedSlice(arena);
}

/// Whether the recipe text names `option` in its top-level `options` (false for text that does not parse: validation reports that).
pub fn textHasOption(arena: Allocator, text: []const u8, option: []const u8) Allocator.Error!bool {
    var diag: Diagnostic = .{};
    const root = cfg.parse(arena, text, &diag) catch |err| switch (err) {
        error.Invalid => return false,
        error.OutOfMemory => return error.OutOfMemory,
    };
    const list = cfg.optStrings(arena, &diag, root, "options") catch return false;
    return contains(list, option);
}

test "textHasOption reads the top-level options" {
    var st = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer st.deinit();
    const a = st.allocator();
    try std.testing.expect(try textHasOption(a, "name = \"dktest\"\noptions = [\"!check\", \"recipetests\"]\n", "recipetests"));
    try std.testing.expect(!try textHasOption(a, "name = \"x\"\noptions = [\"!check\"]\n", "recipetests"));
    try std.testing.expect(!try textHasOption(a, "name = \"x\"\n", "recipetests"));
}

pub fn foreignPatches(arena: Allocator, text: []const u8, arch: []const u8) Allocator.Error![]const []const u8 {
    var diag: Diagnostic = .{};
    const root = cfg.parse(arena, text, &diag) catch |err| switch (err) {
        error.Invalid => return &.{},
        error.OutOfMemory => return error.OutOfMemory,
    };
    const tables = switch (root.get("arch") orelse return &.{}) {
        .table => |t| t,
        else => return &.{},
    };
    var mine: std.ArrayList([]const u8) = .empty;
    var theirs: std.ArrayList([]const u8) = .empty;
    mine.appendSlice(arena, cfg.optStrings(arena, &diag, root, "patches") catch return &.{}) catch return error.OutOfMemory;
    for (tables.entries.keys(), tables.entries.values()) |name, v| {
        const t = switch (v) {
            .table => |x| x,
            else => continue,
        };
        const list = cfg.optStrings(arena, &diag, t, "patches") catch continue;
        try (if (std.mem.eql(u8, name, arch)) &mine else &theirs).appendSlice(arena, list);
    }
    var out: std.ArrayList([]const u8) = .empty;
    for (theirs.items) |p| if (!contains(mine.items, p)) try out.append(arena, p);
    return out.toOwnedSlice(arena);
}

/// The [arch.*] tables: checked as a whole, and the one for `arch` returned.
fn archTable(arena: Allocator, diag: *Diagnostic, root: *const toml.Table, arch: []const u8) cfg.Error!?*const toml.Table {
    const v = root.get("arch") orelse return null;
    const tables = switch (v) {
        .table => |t| t,
        else => return cfg.fail(arena, diag, "'arch' must be tables: [arch.<name>]", .{}),
    };
    var mine: ?*const toml.Table = null;
    for (tables.entries.keys(), tables.entries.values()) |name, val| {
        if (!known(name)) return cfg.fail(arena, diag, "[arch.{s}]: unknown arch", .{name});
        const t = switch (val) {
            .table => |x| x,
            else => return cfg.fail(arena, diag, "[arch.{s}] must be a table", .{name}),
        };
        const what = try std.fmt.allocPrint(arena, "[arch.{s}]", .{name});
        try cfg.onlyKeys(arena, diag, t, &arch_keys, what);
        for (arch_lists) |key| _ = try cfg.optStrings(arena, diag, t, key);
        _ = try cfg.optString(arena, diag, t, "environment");
        if (t.get("release_extra") != null) _ = try cfg.reqPositive(arena, diag, t, "release_extra", u32);
        if (std.mem.eql(u8, name, arch)) mine = t;
    }
    return mine;
}

fn join(arena: Allocator, a: []const []const u8, b: []const []const u8) Allocator.Error![]const []const u8 {
    if (b.len == 0) return a;
    return std.mem.concat(arena, []const u8, &.{ a, b });
}

fn parseChecked(arena: Allocator, text: []const u8, arch: []const u8, diag: *Diagnostic) cfg.Error!Recipe {
    const root = try cfg.parse(arena, text, diag);
    try cfg.onlyKeys(arena, diag, root, &known_keys, "");

    var r: Recipe = undefined;
    r.name = try cfg.reqString(arena, diag, root, "name");
    if (!validName(r.name)) return cfg.fail(arena, diag, "name '{s}': only lowercase letters, digits, '-', '+', '.'", .{r.name});
    r.version = try cfg.reqString(arena, diag, root, "version");
    r.release = try cfg.reqPositive(arena, diag, root, "release", u32);
    r.release_extra = 0;
    r.summary = try cfg.reqString(arena, diag, root, "summary");
    r.license = try cfg.reqString(arena, diag, root, "license");
    r.description = try cfg.optString(arena, diag, root, "description");
    r.homepage = try cfg.optString(arena, diag, root, "homepage");
    r.environment = try cfg.optString(arena, diag, root, "environment");
    r.restore = try cfg.optString(arena, diag, root, "restore");
    r.setup = try cfg.optString(arena, diag, root, "setup");
    r.build = try cfg.optString(arena, diag, root, "build");
    r.check = try cfg.optString(arena, diag, root, "check");
    r.install = (try cfg.optString(arena, diag, root, "install")) orelse "";
    r.patches = try cfg.optStrings(arena, diag, root, "patches");
    r.archs = try cfg.optStrings(arena, diag, root, "archs");
    r.hostdeps = try cfg.optStrings(arena, diag, root, "hostdeps");
    r.builddeps = try cfg.optStrings(arena, diag, root, "builddeps");
    r.checkdeps = try cfg.optStrings(arena, diag, root, "checkdeps");
    r.rundeps = try cfg.optStrings(arena, diag, root, "rundeps");
    r.stage0deps = try cfg.optStrings(arena, diag, root, "stage0deps");
    r.provides = try cfg.optStrings(arena, diag, root, "provides");
    r.noscan = try cfg.optStrings(arena, diag, root, "noscan");
    r.replaces = try cfg.optStrings(arena, diag, root, "replaces");
    r.triggers = try cfg.optStrings(arena, diag, root, "triggers");
    r.options = try cfg.optStrings(arena, diag, root, "options");
    // Before anything below looks at these lists, so that a table's entries are checked like the recipe's own.
    if (try archTable(arena, diag, root, arch)) |t| {
        r.hostdeps = try join(arena, r.hostdeps, try cfg.optStrings(arena, diag, t, "hostdeps"));
        r.builddeps = try join(arena, r.builddeps, try cfg.optStrings(arena, diag, t, "builddeps"));
        r.checkdeps = try join(arena, r.checkdeps, try cfg.optStrings(arena, diag, t, "checkdeps"));
        r.rundeps = try join(arena, r.rundeps, try cfg.optStrings(arena, diag, t, "rundeps"));
        r.patches = try join(arena, r.patches, try cfg.optStrings(arena, diag, t, "patches"));
        r.options = try join(arena, r.options, try cfg.optStrings(arena, diag, t, "options"));
        if (t.get("release_extra") != null) {
            r.release_extra = try cfg.reqPositive(arena, diag, t, "release_extra", u32);
            r.release = std.math.add(u32, r.release, r.release_extra) catch
                return cfg.fail(arena, diag, "[arch.{s}]: release plus release_extra is too large", .{arch});
        }
        if (try cfg.optString(arena, diag, t, "environment")) |extra|
            r.environment = if (r.environment) |e| try std.mem.concat(arena, u8, &.{ e, "\n", extra }) else extra;
    }

    for (r.archs) |a| {
        const bare = if (a.len > 0 and a[0] == '!') a[1..] else a;
        if (!contains(&known_archs, bare)) return cfg.fail(arena, diag, "unknown arch '{s}'", .{a});
    }
    for (r.options) |o| {
        const bare = if (o.len > 0 and o[0] == '!') o[1..] else o;
        const key = if (std.mem.startsWith(u8, bare, "jobs:")) "jobs" else bare;
        // cargolock=<dir>: a Cargo.lock in files/ for the Rust project at <dir>
        if (std.mem.startsWith(u8, bare, "cargolock=")) {
            if (bare.len > "cargolock=".len and !safeRelativeDir(bare["cargolock=".len..]))
                return cfg.fail(arena, diag, "option '{s}': cargolock=<dir> is a directory inside the source, with no '..' and only letters, digits, '-', '_', '+', '.', '/'", .{o});
            if (bare.len == "cargolock=".len or !contains(r.options, "cargodeps"))
                return cfg.fail(arena, diag, "option '{s}': cargolock=<dir> needs a directory and the cargodeps option", .{o});
            continue;
        }
        // cargopath=vendor/<name>=<sha256>: a path dependency the build downloads into vendor/<name> before cargo runs;
        // the sha256 is that of one of the recipe's sources (an archive with one top directory)
        if (std.mem.startsWith(u8, bare, "cargopath=")) {
            const v = bare["cargopath=".len..];
            const eq = std.mem.lastIndexOfScalar(u8, v, '=') orelse
                return cfg.fail(arena, diag, "option '{s}': cargopath=vendor/<name>=<sha256 of one of the sources>", .{o});
            const dir = v[0..eq];
            const want = v[eq + 1 ..];
            if (!std.mem.startsWith(u8, dir, "vendor/") or std.mem.indexOfScalarPos(u8, dir, "vendor/".len, '/') != null or !safeRelativeDir(dir) or dir.len == "vendor/".len)
                return cfg.fail(arena, diag, "option '{s}': cargopath wants a directory vendor/<name> (one level, only letters, digits, '-', '_', '+', '.')", .{o});
            if (!contains(r.options, "cargodeps"))
                return cfg.fail(arena, diag, "option '{s}': cargopath needs the cargodeps option", .{o});
            if (!validSha256(want)) return cfg.fail(arena, diag, "option '{s}': cargopath wants the sha256 of one of the sources after the second '='", .{o});
            continue;
        }
        // npmskip=<glob>: a lockfile whose path matches is not read by npmdeps (test fixtures)
        if (std.mem.startsWith(u8, bare, "npmskip=")) {
            const g = bare["npmskip=".len..];
            if (g.len == 0 or !contains(r.options, "npmdeps"))
                return cfg.fail(arena, diag, "option '{s}': npmskip=<glob> needs a pattern and the npmdeps option", .{o});
            for (g) |c| if (!(std.ascii.isAlphanumeric(c) or c == '.' or c == '_' or c == '-' or c == '+' or c == '/' or c == '*'))
                return cfg.fail(arena, diag, "option '{s}': npmskip=<glob> takes only letters, digits, '.', '_', '-', '+', '/' and '*'", .{o});
            continue;
        }
        if (!std.mem.eql(u8, key, "jobs") and !contains(&known_options, key))
            return cfg.fail(arena, diag, "unknown option '{s}'", .{o});
        if (std.mem.eql(u8, key, "jobs") and
            (!std.mem.startsWith(u8, bare, "jobs:") or (std.fmt.parseInt(u32, bare["jobs:".len..], 10) catch 0) == 0))
            return cfg.fail(arena, diag, "option '{s}': jobs:N needs a positive number", .{o});
    }

    // options = ["gcc"] (SPEC 3): the build uses GCC (profile.gccEnv), so the recipe
    // needs the compiler and GNU binutils in its build root whether it lists them or not.
    if (contains(r.options, "gcc")) {
        var extra: std.ArrayList([]const u8) = .empty;
        try extra.appendSlice(arena, r.hostdeps);
        for ([_][]const u8{ "gcc", "binutils" }) |d| if (!contains(r.hostdeps, d)) try extra.append(arena, d);
        r.hostdeps = try extra.toOwnedSlice(arena);
    }

    // A meta-package (`meta`) only depends on others: no source, no steps.
    if (r.stage0deps.len > 0 and !contains(r.options, "selfhost"))
        return cfg.fail(arena, diag, "'stage0deps' is only for a 'selfhost' recipe", .{});
    const meta = contains(r.options, "meta");
    if (meta) {
        if (root.get("source") != null or r.setup != null or r.build != null or r.install.len > 0)
            return cfg.fail(arena, diag, "a 'meta' package has no source, setup, build or install", .{});
        r.source = &.{};
    } else {
        if (root.get("install") == null) return cfg.fail(arena, diag, "missing required key 'install'", .{});
        r.source = try parseSources(arena, diag, root);
    }
    r.subpackages = try parseSubpackages(arena, diag, root);
    // These become file names on the host (logs/, work/, repo/, a subpackage's own directory) and are pasted into
    // shell lines, so none may hold a path or quoting.
    if (!safeVersion(r.version)) return cfg.fail(arena, diag, "version '{s}': a letter or digit first, then letters, digits, '.', '_', '+', '~'", .{r.version});
    for (r.subpackages) |sp| if (!safeFileName(sp.name))
        return cfg.fail(arena, diag, "subpackage '{s}': only letters, digits, '-', '_', '+', '.', and not starting with '.' or '-'", .{sp.name});
    // cargopath=<dir>=<sha256>: the sha256 is one of the sources (read above, before the sources were)
    for (r.options) |o| if (std.mem.startsWith(u8, o, "cargopath=")) {
        const want = o[std.mem.lastIndexOfScalar(u8, o, '=').? + 1 ..];
        var found = false;
        for (r.source) |src| if (src == .tarball and std.mem.eql(u8, src.tarball.sha256, want)) {
            found = true;
        };
        if (!found) return cfg.fail(arena, diag, "option '{s}': no source of the recipe has that sha256", .{o});
    };
    for (r.source) |src| if (src == .tarball) if (src.tarball.name) |n| if (!safeFileName(n))
        return cfg.fail(arena, diag, "source name '{s}' must be a plain file name", .{n});
    for (r.patches) |pt| if (!safeFileName(pt))
        return cfg.fail(arena, diag, "patch '{s}' must be a plain file name in patches/", .{pt});
    // gradledeps (SPEC.md 7.4): the Gradle used is a source of the recipe, kept
    // as a file, and unzip unpacks it (the build image has none).
    if (contains(r.options, "gradledeps")) {
        var dist = false;
        for (r.source) |src| if (src == .tarball) {
            const base = std.fs.path.basename(src.tarball.url);
            if (std.mem.startsWith(u8, base, "gradle-") and std.mem.endsWith(u8, base, "-bin.zip")) dist = true;
        };
        if (!dist) return cfg.fail(arena, diag, "option 'gradledeps' needs a Gradle distribution (gradle-<version>-bin.zip) among the sources", .{});
        if (!contains(r.hostdeps, "unzip")) return cfg.fail(arena, diag, "option 'gradledeps' needs 'unzip' in hostdeps", .{});
    }
    // mavendeps (SPEC.md 7.4): like gradledeps, the Maven used is a source of the recipe; its `restore` step (the mvn commands that fetch
    // everything the build needs) runs once with the network.
    if (contains(r.options, "mavendeps")) {
        var dist = false;
        for (r.source) |src| if (src == .tarball) {
            const base = std.fs.path.basename(src.tarball.url);
            if (std.mem.startsWith(u8, base, "apache-maven-") and std.mem.endsWith(u8, base, "-bin.tar.gz")) dist = true;
        };
        if (!dist) return cfg.fail(arena, diag, "option 'mavendeps' needs a Maven distribution (apache-maven-<version>-bin.tar.gz, unpack = false) among the sources", .{});
        if (r.restore == null) return cfg.fail(arena, diag, "option 'mavendeps' needs a 'restore' step (the mvn commands that fetch the build's dependencies)", .{});
    }
    if (contains(r.options, "nugetdeps") and r.restore == null)
        return cfg.fail(arena, diag, "option 'nugetdeps' needs a 'restore' step (the dotnet restore commands)", .{});
    return r;
}

/// A version in a source's `name` that its URL does not have: the name was left behind when the URL moved to a newer
/// version (apache-tika's `name = "tika-server-standard-4.2.0.zip"` with a 4.3.0 URL; install then finds no such file).
/// A version is digits with at least one dot (`4.2.0`), as a whole: not part of a longer run of digits and dots.
/// Returns that version, or null. A name with its own version that the URL has too (heatshrink-0.4.1.zip) is fine.
pub fn staleNameVersion(src: Source) ?[]const u8 {
    if (src != .tarball) return null;
    const n = src.tarball.name orelse return null;
    var i: usize = 0;
    while (i < n.len) {
        if (!std.ascii.isDigit(n[i]) or (i > 0 and (std.ascii.isDigit(n[i - 1]) or n[i - 1] == '.'))) {
            i += 1;
            continue;
        }
        var j = i;
        var dots: usize = 0;
        while (j < n.len and (std.ascii.isDigit(n[j]) or (n[j] == '.' and j + 1 < n.len and std.ascii.isDigit(n[j + 1])))) : (j += 1) {
            if (n[j] == '.') dots += 1;
        }
        if (dots > 0 and !hasVersion(src.tarball.url, n[i..j])) return n[i..j];
        i = j;
    }
    return null;
}

/// Whether `s` has the version `v` as a whole: not inside a longer run of digits and dots (1.2.3 is not in 11.2.3).
fn hasVersion(s: []const u8, v: []const u8) bool {
    var from: usize = 0;
    while (std.mem.indexOfPos(u8, s, from, v)) |at| : (from = at + 1) {
        const before_ok = at == 0 or !(std.ascii.isDigit(s[at - 1]) or s[at - 1] == '.');
        const end = at + v.len;
        const after_ok = end == s.len or !(std.ascii.isDigit(s[end]) or (s[end] == '.' and end + 1 < s.len and std.ascii.isDigit(s[end + 1])));
        if (before_ok and after_ok) return true;
    }
    return false;
}

test "staleNameVersion: a version in a source's name that its URL does not have" {
    const tika: Source = .{ .tarball = .{ .url = "https://archive.apache.org/dist/tika/4.3.0/tika-server-standard-4.3.0.zip", .sha256 = "", .name = "tika-server-standard-4.2.0.zip" } };
    try std.testing.expectEqualStrings("4.2.0", staleNameVersion(tika).?);
    // a second source with its own version, in its URL too; a name without a version; no name
    const hs: Source = .{ .tarball = .{ .url = "https://github.com/atomicobject/heatshrink/archive/refs/tags/v0.4.1.zip", .sha256 = "", .name = "heatshrink-0.4.1.zip" } };
    try std.testing.expect(staleNameVersion(hs) == null);
    const plain: Source = .{ .tarball = .{ .url = "https://example.org/x/1.2/x.zip", .sha256 = "", .name = "libbgcode.zip" } };
    try std.testing.expect(staleNameVersion(plain) == null);
    const none: Source = .{ .tarball = .{ .url = "https://example.org/x-1.2.tar.gz", .sha256 = "" } };
    try std.testing.expect(staleNameVersion(none) == null);
    // the whole run of digits and dots counts: 1.2 inside a URL's 11.2.3 is not 1.2.3
    const part: Source = .{ .tarball = .{ .url = "https://example.org/x-11.2.3.tar.gz", .sha256 = "", .name = "x-1.2.3.tar.gz" } };
    try std.testing.expectEqualStrings("1.2.3", staleNameVersion(part).?);
}

const source_shape = "'source' entries must look like { url = \"...\", sha256 = \"...\" } or { git = \"...\", tag = \"...\" }";

fn parseSources(arena: Allocator, diag: *Diagnostic, root: *const toml.Table) cfg.Error![]const Source {
    // No `source` at all: the recipe's own files/ are everything (base-files).
    const v = root.get("source") orelse return &.{};
    const list = switch (v) {
        .array => |a| a.items.items,
        else => return cfg.fail(arena, diag, "'source' must be a list", .{}),
    };
    if (list.len == 0) return cfg.fail(arena, diag, "'source' is empty", .{});
    const out = try arena.alloc(Source, list.len);
    for (list, out) |item, *dst| {
        const t = switch (item) {
            .table => |t| t,
            else => return cfg.fail(arena, diag, "{s}", .{source_shape}),
        };
        try cfg.onlyKeys(arena, diag, t, &.{ "url", "sha256", "unpack", "name", "git", "tag", "commit" }, "source");
        if (t.get("url") != null) {
            // A tarball: url + sha256, nothing for git.
            if (t.get("git") != null or t.get("tag") != null or t.get("commit") != null)
                return cfg.fail(arena, diag, "{s}", .{source_shape});
            const url = try cfg.reqString(arena, diag, t, "url");
            const checksum = (try cfg.optString(arena, diag, t, "sha256")) orelse
                return cfg.fail(arena, diag, "source '{s}' has no checksum", .{url});
            if (!validSha256(checksum)) return cfg.fail(arena, diag, "source '{s}': checksum is not 64 hex digits", .{url});
            const unpack = if (t.get("unpack")) |uv| switch (uv) {
                .boolean => |b| b,
                else => return cfg.fail(arena, diag, "source '{s}': unpack must be true or false", .{url}),
            } else true;
            // `name`: the file name the source is copied as (crates.io URLs all end in /download).
            const fname = try cfg.optString(arena, diag, t, "name");
            if (fname) |f| if (f.len == 0 or std.mem.indexOfScalar(u8, f, '/') != null)
                return cfg.fail(arena, diag, "source '{s}': name must be a plain file name", .{url});
            dst.* = .{ .tarball = .{ .url = url, .sha256 = checksum, .unpack = unpack, .name = fname } };
        } else if (t.get("git") != null) {
            if (t.get("sha256") != null) return cfg.fail(arena, diag, "{s}", .{source_shape});
            const url = try cfg.reqString(arena, diag, t, "git");
            const tag = try cfg.optString(arena, diag, t, "tag");
            const commit = try cfg.optString(arena, diag, t, "commit");
            if ((tag == null) == (commit == null))
                return cfg.fail(arena, diag, "git source '{s}': give exactly one of 'tag' and 'commit'", .{url});
            dst.* = .{ .git = .{ .url = url, .ref = tag orelse commit.? } };
        } else {
            return cfg.fail(arena, diag, "{s}", .{source_shape});
        }
    }
    return out;
}

fn parseSubpackages(arena: Allocator, diag: *Diagnostic, root: *const toml.Table) cfg.Error![]const Subpackage {
    const v = root.get("subpackages") orelse return &.{};
    const m = switch (v) {
        .table => |t| t,
        else => return cfg.fail(arena, diag, "'subpackages' must be a table", .{}),
    };
    const out = try arena.alloc(Subpackage, m.count());
    for (m.entries.keys(), m.entries.values(), out) |k, val, *dst| {
        const sm = switch (val) {
            .table => |t| t,
            else => return cfg.fail(arena, diag, "subpackage '{s}' must be a table", .{k}),
        };
        try cfg.onlyKeys(arena, diag, sm, &.{ "summary", "paths", "depends", "install_if", "provides", "empty", "with_main" }, try std.fmt.allocPrint(arena, "subpackage '{s}'", .{k}));
        const empty = if (sm.get("empty")) |e| switch (e) {
            .boolean => |b| b,
            else => return cfg.fail(arena, diag, "subpackage '{s}': 'empty' must be true or false", .{k}),
        } else false;
        const with_main = if (sm.get("with_main")) |w| switch (w) {
            .boolean => |b| b,
            else => return cfg.fail(arena, diag, "subpackage '{s}': 'with_main' must be true or false", .{k}),
        } else false;
        dst.* = .{
            .name = try arena.dupe(u8, k),
            .summary = try cfg.reqString(arena, diag, sm, "summary"),
            .paths = try cfg.optStrings(arena, diag, sm, "paths"),
            .depends = try cfg.optStrings(arena, diag, sm, "depends"),
            .install_if = try cfg.optStrings(arena, diag, sm, "install_if"),
            .provides = try cfg.optStrings(arena, diag, sm, "provides"),
            .empty = empty,
            .with_main = with_main,
        };
    }
    return out;
}

fn contains(haystack: []const []const u8, needle: []const u8) bool {
    for (haystack) |h| if (std.mem.eql(u8, h, needle)) return true;
    return false;
}

/// A single file or directory name that is safe in a path and inside shell quotes.
pub fn safeFileName(n: []const u8) bool {
    if (n.len == 0 or n[0] == '.' or n[0] == '-') return false;
    for (n) |c| if (!(std.ascii.isAlphanumeric(c) or c == '-' or c == '_' or c == '+' or c == '.' or c == '~')) return false;
    return true;
}

/// As apk writes versions. No '-': it separates the release in a package's file name.
fn safeVersion(v: []const u8) bool {
    if (v.len == 0 or !std.ascii.isAlphanumeric(v[0])) return false;
    for (v) |c| if (!(std.ascii.isAlphanumeric(c) or c == '.' or c == '_' or c == '+' or c == '~')) return false;
    return true;
}

fn safeRelativeDir(d: []const u8) bool {
    if (std.mem.eql(u8, d, ".")) return true;
    var parts = std.mem.splitScalar(u8, d, '/');
    while (parts.next()) |p| if (!safeFileName(p)) return false;
    return true;
}

/// A recipe's name, as `parse` requires it.
pub fn validPackageName(n: []const u8) bool {
    return validName(n);
}

fn validName(n: []const u8) bool {
    if (n.len == 0 or n[0] == '.' or n[0] == '-') return false;
    for (n) |c| switch (c) {
        'a'...'z', '0'...'9', '-', '+', '.' => {},
        else => return false,
    };
    return true;
}

fn validSha256(s: []const u8) bool {
    if (s.len != 64) return false;
    for (s) |c| if (!std.ascii.isHex(c)) return false;
    return true;
}

// ---- tests ----

const sha = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";

const minimal = "name = \"zstd\"\nversion = \"1.5.7\"\nrelease = 1\nsummary = \"Compressor\"\nlicense = \"BSD-3-Clause\"\n" ++
    "install = \'\'\'\n%make_install\n\'\'\'\n" ++
    "source = [{ url = \"https://example.org/zstd-1.5.7.tar.gz\", sha256 = \"" ++ sha ++ "\" }]\n";

fn expectInvalid(text: []const u8, message: []const u8) !void {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    var diag: Diagnostic = .{};
    try std.testing.expectError(error.InvalidRecipe, parse(arena_state.allocator(), text, &diag));
    try std.testing.expectEqualStrings(message, diag.message);
}

test "minimal recipe" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    var diag: Diagnostic = .{};
    const r = try parse(arena_state.allocator(), minimal, &diag);
    try std.testing.expectEqualStrings("zstd", r.name);
    try std.testing.expectEqual(@as(u32, 1), r.release);
    try std.testing.expectEqualStrings(sha, r.source[0].tarball.sha256);
    try std.testing.expectEqualStrings("%make_install\n", r.install);
}

test "shell steps are literal: backslashes and dollars survive" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    var diag: Diagnostic = .{};
    const r = try parse(arena_state.allocator(), minimal ++
        "build = \'\'\'\n%configure --a \\\n    --b=$pkgdir\n\'\'\'\n", &diag);
    try std.testing.expectEqualStrings("%configure --a \\\n    --b=$pkgdir\n", r.build.?);
}

test "git sources, lists, subpackages and [[source]] tables" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    var diag: Diagnostic = .{};
    const r = try parse(arena_state.allocator(),
        "name = \"a\"\nversion = \"1\"\nrelease = 2\nsummary = \"s\"\nlicense = \"MIT\"\n" ++
            "install = \"x\"\noptions = [\"static\", \"!check\", \"jobs:2\"]\nbuilddeps = [\"zlib\", \"xz\"]\n" ++
            "[[source]]\ngit = \"https://example.org/a.git\"\ntag = \"v1\"\n" ++
            "[[source]]\nurl = \"https://example.org/b.tgz\"\nsha256 = \"" ++ sha ++ "\"\n" ++
            "[subpackages.tools]\nsummary = \"Tools\"\npaths = [\"/usr/bin\"]\n", &diag);
    try std.testing.expectEqual(@as(u32, 2), r.release);
    try std.testing.expectEqualStrings("v1", r.source[0].git.ref);
    try std.testing.expectEqualStrings("https://example.org/b.tgz", r.source[1].tarball.url);
    try std.testing.expectEqual(@as(usize, 3), r.options.len);
    try std.testing.expectEqualStrings("xz", r.builddeps[1]);
    try std.testing.expectEqualStrings("tools", r.subpackages[0].name);
    try std.testing.expectEqualStrings("/usr/bin", r.subpackages[0].paths[0]);
}

test "unknown key is an error" {
    try expectInvalid("name = \"a\"\nversoin = 1\n", "unknown key 'versoin'");
}

test "a bare 'jobs' option is an error, not a crash (SS-20)" {
    try expectInvalid(minimal ++ "options = [\"jobs\"]\n", "option 'jobs': jobs:N needs a positive number");
}

test "types are checked" {
    try expectInvalid(minimal ++ "check = 5\n", "'check' must be a string, not integer");
    try expectInvalid(minimal ++ "builddeps = \"zlib\"\n", "'builddeps' must be a list, not string");
    try expectInvalid(minimal ++ "patches = [1]\n", "'patches' entries must be strings, not integer");
}

test "release is an integer starting at 1" {
    const head = "name = \"a\"\nversion = \"1\"\nsummary = \"s\"\nlicense = \"MIT\"\ninstall = \"x\"\n" ++
        "source = [{ url = \"u\", sha256 = \"" ++ sha ++ "\" }]\n";
    try expectInvalid(head ++ "release = \"1\"\n", "'release' must be an integer, not string");
    try expectInvalid(head ++ "release = 0\n", "'release' starts at 1");
    try expectInvalid(head, "missing required key 'release'");
}

test "version must be a string" {
    try expectInvalid("name = \"a\"\nversion = 1.5\n", "'version' must be a string, not float");
}

test "bad checksum and bad source shapes are errors" {
    const head = "name = \"a\"\nversion = \"1\"\nrelease = 1\nsummary = \"s\"\nlicense = \"MIT\"\ninstall = \"x\"\n";
    try expectInvalid(head ++ "source = [{ url = \"https://example.org/a.tar.gz\", sha256 = \"abc\" }]\n", "source 'https://example.org/a.tar.gz': checksum is not 64 hex digits");
    try expectInvalid(head ++ "source = [{ url = \"u\" }]\n", "source 'u' has no checksum");
    try expectInvalid(head ++ "source = [{ git = \"g\" }]\n", "git source 'g': give exactly one of 'tag' and 'commit'");
    try expectInvalid(head ++ "source = [{ git = \"g\", tag = \"t\", commit = \"c\" }]\n", "git source 'g': give exactly one of 'tag' and 'commit'");
    try expectInvalid(head ++ "source = [{ url = \"u\", sha256 = \"" ++ sha ++ "\", tag = \"t\" }]\n", source_shape);
    try expectInvalid(head ++ "source = [{ urll = \"u\" }]\n", "source: unknown key 'urll'");
    try expectInvalid(head ++ "source = []\n", "'source' is empty");
    try expectInvalid(head ++ "source = [\"u\"]\n", source_shape);
}

test "a TOML syntax error reports line and column" {
    try expectInvalid("name = \"a\"\nversion = \n", "line 2, column 11: expected value");
}

test "names that become paths or shell words are checked (SS-06, BC-20)" {
    const head = "name = \"a\"\nrelease = 1\nsummary = \"s\"\nlicense = \"MIT\"\ninstall = \"x\"\nsource = [{ url = \"u\", sha256 = \"" ++ sha ++ "\" }]\n";
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    var diag: Diagnostic = .{};
    for ([_][]const u8{ "1.0", "2.12_p1", "20260101+git", "1.4.363.0", "10.6_p2", "1.0~rc1" }) |v|
        _ = try parse(arena_state.allocator(), try std.fmt.allocPrint(arena_state.allocator(), "{s}version = \"{s}\"\n", .{ head, v }), &diag);
    for ([_][]const u8{ "../../x", "1/2", "1-2", "1 2", "1'; touch p #", "", ".1", "$(x)" }) |v|
        try std.testing.expectError(error.InvalidRecipe, parse(arena_state.allocator(), try std.fmt.allocPrint(arena_state.allocator(), "{s}version = \"{s}\"\n", .{ head, v }), &diag));
    const v1 = head ++ "version = \"1\"\n";
    try std.testing.expectError(error.InvalidRecipe, parse(arena_state.allocator(), v1 ++ "[subpackages.\"../../../tmp/evil\"]\nsummary = \"s\"\n", &diag));
    try std.testing.expectError(error.InvalidRecipe, parse(arena_state.allocator(), v1 ++ "[subpackages.\"..\"]\nsummary = \"s\"\n", &diag));
    try std.testing.expectError(error.InvalidRecipe, parse(arena_state.allocator(), v1 ++ "patches = [\"../x.patch\"]\n", &diag));
    try std.testing.expectError(error.InvalidRecipe, parse(arena_state.allocator(), v1 ++ "options = [\"cargodeps\", \"cargolock=../x\"]\n", &diag));
    try std.testing.expectError(error.InvalidRecipe, parse(arena_state.allocator(), v1 ++ "options = [\"cargodeps\", \"cargolock=$(x)\"]\n", &diag));
    _ = try parse(arena_state.allocator(), v1 ++ "options = [\"cargodeps\", \"cargolock=tools/crates/gnrt\"]\n[subpackages.gtk_4-dev]\nsummary = \"s\"\n", &diag);
}

test "cargopath and npmskip: a vendor/<name> filled from one of the sources; a pattern of safe characters" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    var diag: Diagnostic = .{};
    const other = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb";
    const head = "name = \"a\"\nversion = \"1\"\nrelease = 1\nsummary = \"s\"\nlicense = \"MIT\"\ninstall = \"x\"\n" ++
        "source = [{ url = \"u\", sha256 = \"" ++ sha ++ "\" }, { url = \"https://example.org/lib.tar.gz\", sha256 = \"" ++ other ++ "\", unpack = false }]\n";
    const ok = "cargopath=vendor/lib=" ++ other;
    const r = try parse(arena, head ++ "options = [\"cargodeps\", \"" ++ ok ++ "\"]\n", &diag);
    try std.testing.expectEqualStrings(ok, r.options[1]);
    // not under vendor/, deeper than one level, a link out, no cargodeps, a sha256 no source has
    for ([_][]const u8{ "cargopath=src/lib=" ++ other, "cargopath=vendor/a/b=" ++ other, "cargopath=vendor/../x=" ++ other, "cargopath=vendor/=" ++ other, "cargopath=vendor/lib", "cargopath=vendor/lib=" ++ "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc" }) |o|
        try std.testing.expectError(error.InvalidRecipe, parse(arena, try std.fmt.allocPrint(arena, "{s}options = [\"cargodeps\", \"{s}\"]\n", .{ head, o }), &diag));
    try std.testing.expectError(error.InvalidRecipe, parse(arena, head ++ "options = [\"" ++ ok ++ "\"]\n", &diag));
    _ = try parse(arena, head ++ "options = [\"npmdeps\", \"npmskip=*/test/*\"]\n", &diag);
    for ([_][]const u8{ "npmskip=", "npmskip=a'b", "npmskip=$(x)", "npmskip=a b" }) |o|
        try std.testing.expectError(error.InvalidRecipe, parse(arena, try std.fmt.allocPrint(arena, "{s}options = [\"npmdeps\", \"{s}\"]\n", .{ head, o }), &diag));
    try std.testing.expectError(error.InvalidRecipe, parse(arena, head ++ "options = [\"npmskip=*/test/*\"]\n", &diag));
}

test "meta packages have no source or steps; subpackages take depends, install_if, empty" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    var diag: Diagnostic = .{};
    const head = "name = \"a\"\nversion = \"1\"\nrelease = 1\nsummary = \"s\"\nlicense = \"MIT\"\n";
    const m = try parse(arena_state.allocator(), head ++ "options = [\"meta\"]\nrundeps = [\"b\", \"c\"]\n", &diag);
    try std.testing.expectEqual(@as(usize, 0), m.source.len);
    try std.testing.expectEqualStrings("", m.install);
    try expectInvalid(head ++ "options = [\"meta\"]\ninstall = \"x\"\n", "a 'meta' package has no source, setup, build or install");
    try expectInvalid(head ++ "source = []\n", "missing required key 'install'");
    const f = try parse(arena_state.allocator(), head ++ "options = [\"meta\"]\n" ++
        "[subpackages.gpu]\nsummary = \"GPU\"\nempty = true\ndepends = [\"a-amdgpu\"]\n" ++
        "[subpackages.amdgpu]\nsummary = \"AMD\"\npaths = [\"/usr/lib/firmware/amdgpu\"]\ninstall_if = [\"a-gpu\"]\n", &diag);
    try std.testing.expect(f.subpackages[0].empty);
    try std.testing.expectEqualStrings("a-amdgpu", f.subpackages[0].depends[0]);
    try std.testing.expectEqualStrings("a-gpu", f.subpackages[1].install_if[0]);
    try std.testing.expect(!f.subpackages[1].empty);
    const g = try parse(arena_state.allocator(), head ++ "options = [\"meta\"]\n[subpackages.jit]\nsummary = \"J\"\nprovides = [\"so:libx.so.0\"]\n", &diag);
    try std.testing.expectEqualStrings("so:libx.so.0", g.subpackages[0].provides[0]);
}
