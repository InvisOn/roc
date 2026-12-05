//! Build-time copy of the C runtime files Zig links for a target.
//!
//! Test platforms list the C runtime their executables link against: musl's
//! `libc.a` and Zig's `libzigc.a` (the part of the C library Zig builds from
//! its own sources rather than musl's), or glibc's `Scrt1.o`. The pinned Zig
//! builds these files from the libc sources it ships, but no `std.Build` API
//! hands them out, so this tool asks for them the one way Zig offers: it links
//! an empty C program for the target with `--verbose-link` and copies the
//! files the final link line names. Nothing is committed, and a Zig upgrade
//! brings its own files with it.
//!
//! A link line that names a requested file other than exactly once fails the
//! tool, printing Zig's output, rather than copying a wrong file.
//!
//! Usage: zig_libc_runtime <zig executable> <target triple> <output directory> <file name>...

const std = @import("std");

const MainError = std.process.Args.ToSliceError || std.process.RunError || std.Io.Dir.CreateDirPathError ||
    std.Io.Dir.WriteFileError || std.Io.Dir.CopyFileError || error{
    ExpectedZigTargetOutputAndFiles,
    ZigLinkFailed,
    LinkLineMissing,
    RuntimeFileNotNamedOnce,
    OutOfMemory,
};

/// Link an empty C program for the target and copy the named runtime files
/// from its link line into the output directory.
pub fn main(init: std.process.Init) MainError!void {
    const arena = init.arena.allocator();
    const io = init.io;
    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 5) return error.ExpectedZigTargetOutputAndFiles;
    const zig = args[1];
    const triple = args[2];
    const output = args[3];
    const wanted = args[4..];

    const cwd = std.Io.Dir.cwd();
    const work = try std.fs.path.join(arena, &.{ output, "link" });
    // The empty program links inside the step's own output directory.
    try cwd.createDirPath(io, work);
    try cwd.writeFile(io, .{ .sub_path = try std.fs.path.join(arena, &.{ work, "main.c" }), .data = "int main(void) { return 0; }\n" });

    // PIE, so a glibc target links `Scrt1.o`, the start file a platform's
    // position-independent executable needs.
    const result = try std.process.run(arena, io, .{
        .argv = &.{ zig, "build-exe", "-target", triple, "-lc", "-fPIE", "main.c", "-femit-bin=main", "--verbose-link" },
        .cwd = .{ .path = work },
        .environ_map = init.environ_map,
        .stdout_limit = .limited(16 * 1024 * 1024),
        .stderr_limit = .limited(16 * 1024 * 1024),
    });
    const linked = switch (result.term) {
        .exited => |code| code == 0,
        .signal, .stopped, .unknown => false,
    };
    if (!linked) {
        std.debug.print("{s}\n{s}\n", .{ result.stdout, result.stderr });
        return error.ZigLinkFailed;
    }

    const link_line = finalLinkLine(result.stderr) orelse {
        std.debug.print("zig build-exe --verbose-link printed no ld.lld line:\n{s}\n", .{result.stderr});
        return error.LinkLineMissing;
    };
    for (wanted) |name| {
        const path = namedOnce(link_line, name) orelse {
            std.debug.print("the link line names {s} other than exactly once:\n{s}\n", .{ name, link_line });
            return error.RuntimeFileNotNamedOnce;
        };
        try std.Io.Dir.copyFile(cwd, path, cwd, try std.fs.path.join(arena, &.{ output, name }), io, .{});
    }
}

/// The last `ld.lld` command in Zig's verbose output. Zig may first partially
/// link a start file (`ld.lld -r`); the last command links the executable.
fn finalLinkLine(stderr: []const u8) ?[]const u8 {
    var last: ?[]const u8 = null;
    var lines = std.mem.splitScalar(u8, stderr, '\n');
    while (lines.next()) |line| {
        if (std.mem.find(u8, line, "ld.lld") != null) last = line;
    }
    return last;
}

/// The one argument of `line` whose file name is `name`, or null when none or
/// several are.
fn namedOnce(line: []const u8, name: []const u8) ?[]const u8 {
    var found: ?[]const u8 = null;
    var words = std.mem.tokenizeScalar(u8, line, ' ');
    while (words.next()) |word| {
        if (!std.mem.eql(u8, std.fs.path.basename(word), name)) continue;
        if (found != null) return null;
        found = word;
    }
    return found;
}

test "the final link line is the last ld.lld command" {
    const stderr =
        \\ld.lld -r -o /c/o/1/crt1.o /c/o/0/crt1.o
        \\ld.lld -o main /c/o/1/crt1.o main.o /c/o/2/libc.a /c/o/3/libzigc.a
        \\
    ;
    const line = finalLinkLine(stderr).?;
    try std.testing.expectEqualStrings("/c/o/2/libc.a", namedOnce(line, "libc.a").?);
    try std.testing.expectEqualStrings("/c/o/1/crt1.o", namedOnce(line, "crt1.o").?);
    try std.testing.expectEqual(@as(?[]const u8, null), namedOnce(line, "Scrt1.o"));
    try std.testing.expectEqual(@as(?[]const u8, null), namedOnce("ld.lld /a/libc.a /b/libc.a", "libc.a"));
    try std.testing.expectEqual(@as(?[]const u8, null), finalLinkLine("info: nothing linked\n"));
}
