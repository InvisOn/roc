//! Run small Roc programs that the arm32 dev backend compiled, under qemu.
//!
//! Each case is a Roc expression. The tool checks it and lowers it for a
//! 4-byte word with the eval helpers, once with each specialization strategy
//! (lambda-set specialization, and Boxy, which `roc build --opt=dev` uses),
//! inspect-wrapped so its main procedure returns a `Str`. It compiles that to
//! an arm32 object through `ObjectFileCompiler` for `arm32musl`, links the
//! object with a C host, the arm32 builtins object and the arm32 Boxy runtime
//! object (the `roc_desc_*` entry points a Boxy program calls) through
//! `zig cc -target arm-linux-musleabihf`, runs the executable under
//! `qemu-arm-static -cpu cortex-a9`, on the arm32 CPU floor, and compares
//! what it prints with the case's expected text.
//!
//! Never a module: compile-time evaluation computes a module's constant
//! `main` on the host, so its arm32 object would only print a stored value.
//! An expression's procedures are compiled for arm32 and run there.
//!
//! It also runs the executable the arm32 link smoke tool linked
//! (ci/arm32_link_smoke.zig), whatever the filter, and compares what it
//! prints with the smoke's `expected_stdout`.
//!
//! The cases cover what a 4-byte word changes: list and string fields,
//! lengths and copies, small and big strings, three-word arguments and
//! results, heap pointers, integer arithmetic, compares and conversions at
//! each width, 64-bit and 128-bit values, SIMD vectors, switches on wide
//! conditions, tail calls, and closures that capture values, which Boxy may
//! build in the frame of the procedure that packs them.
//!
//!     zig build run-check-arm32-linked
//!
//! Usage: arm32-linked-tests <zig executable> <arm32 builtins object> <arm32 Boxy runtime object> <arm32 link smoke executable> <work directory> [filter]

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const eval = @import("eval");
const backend = @import("backend");
const base = @import("base");

const link_smoke = @import("arm32_link_smoke.zig");

const usage = "usage: arm32-linked-tests <zig executable> <arm32 builtins object> <arm32 Boxy runtime object> <arm32 link smoke executable> <work directory> [filter]";

const Case = struct {
    name: []const u8,
    source: []const u8,
    /// What `Str.inspect` of the result prints.
    expected: []const u8,
};

const cases = [_]Case{
    // Integers at each width: arithmetic wraps at the width, and compares
    // and conversions read only its bytes.
    .{ .name = "an integer literal", .source = "42.I64", .expected = "42" },
    .{ .name = "U8 arithmetic wraps", .source = "(250.U8).plus_wrap(10)", .expected = "4" },
    .{ .name = "I8 arithmetic wraps", .source = "(127.I8).plus_wrap(1)", .expected = "-128" },
    .{ .name = "U16 and I16 arithmetic", .source = "((65535.U16).plus_wrap(2), (-32768.I16).minus_wrap(1))", .expected = "(1, 32767)" },
    .{ .name = "I32 compares by sign", .source = "(-1.I32 < 1.I32, 4_000_000_000.U32 > 1.U32)", .expected = "(True, True)" },
    // 64-bit values take two words.
    .{ .name = "U64 arithmetic carries between words", .source = "4_294_967_295.U64 + 1", .expected = "4294967296" },
    .{ .name = "U64 multiply and divide", .source = "(123_456_789.U64 * 1_000_000_007, 10_000_000_000.U64 // 3, 10_000_000_000.U64 % 7)", .expected = "(123456789864197523, 3333333333, 4)" },
    .{ .name = "I64 negative values", .source = "(-5_000_000_000.I64 * 3, -7.I64 // 2)", .expected = "(-15000000000, -3)" },
    .{ .name = "U64 compares the high words", .source = "(4_294_967_296.U64 > 4_294_967_295.U64, 8_589_934_592.U64 == 8_589_934_592.U64)", .expected = "(True, True)" },
    .{ .name = "64-bit conversions", .source = "((5_000_000_001.U64).to_u32_wrap(), (-1.I32).to_i64(), (4_000_000_000.U32).to_u64())", .expected = "(705032705, -1, 4000000000)" },
    // 128-bit values and Dec take four words.
    .{ .name = "U128 arithmetic", .source = "18_446_744_073_709_551_615.U128 * 3 + 1", .expected = "55340232221128654846" },
    .{ .name = "I128 negative values", .source = "-170_141_183_460_469_231_731_687_303_715_884_105_727.I128 + 5", .expected = "-170141183460469231731687303715884105722" },
    .{ .name = "Dec arithmetic", .source = "1.5.Dec * 4 - 0.25", .expected = "5.75" },
    .{ .name = "F64 and F32 arithmetic", .source = "(1.5.F64 * 2.5, 0.5.F32 + 0.25)", .expected = "(3.75, 0.75)" },
    // A switch on a condition wider than the word compares both words.
    .{
        .name = "a switch on a U64 compares both words",
        .source =
        \\{
        \\    pick = |n| match n {
        \\        5_000_000_000.U64 => "big"
        \\        705_032_704 => "low word only"
        \\        _ => "other"
        \\    }
        \\    (pick(5_000_000_000), pick(705_032_704), pick(5))
        \\}
        ,
        .expected = "(\"big\", \"low word only\", \"other\")",
    },
    // Wrapping 128-bit multiplies at the boundaries.
    .{
        .name = "U128 times_wrap at the boundaries",
        .source =
        \\{
        \\    m = |a, b| U128.times_wrap(a, b)
        \\    (m(0.U128, 340_282_366_920_938_463_463_374_607_431_768_211_455), m(340_282_366_920_938_463_463_374_607_431_768_211_455, 340_282_366_920_938_463_463_374_607_431_768_211_455), m(18_446_744_073_709_551_617, 18_446_744_073_709_551_615), m(340_282_366_920_938_463_463_374_607_431_768_211_455, 2))
        \\}
        ,
        .expected = "(0, 1, 340282366920938463463374607431768211455, 340282366920938463463374607431768211454)",
    },
    .{
        .name = "I128 times_wrap at the boundaries",
        .source =
        \\{
        \\    m = |a, b| I128.times_wrap(a, b)
        \\    (m(-170_141_183_460_469_231_731_687_303_715_884_105_728.I128, -1), m(170_141_183_460_469_231_731_687_303_715_884_105_727, 170_141_183_460_469_231_731_687_303_715_884_105_727), m(-3, 170_141_183_460_469_231_731_687_303_715_884_105_727), m(-170_141_183_460_469_231_731_687_303_715_884_105_728, -170_141_183_460_469_231_731_687_303_715_884_105_728))
        \\}
        ,
        .expected = "(-170141183460469231731687303715884105728, 1, -170141183460469231731687303715884105725, 0)",
    },
    // A checked negate or abs reads every word of an I128.
    .{
        .name = "I128 negate and abs next to the lowest value",
        .source = "((-170_141_183_460_469_231_731_687_303_715_884_105_727.I128).negate(), (170_141_183_460_469_231_731_687_303_715_884_105_727.I128).negate(), (-170_141_183_460_469_231_713_240_559_642_174_554_112.I128).negate(), (-170_141_183_460_469_231_731_687_303_715_884_105_727.I128).abs(), (-79_228_162_514_264_337_593_543_950_336.I128).abs(), 0.I128.negate())",
        .expected = "(170141183460469231731687303715884105727, -170141183460469231731687303715884105727, 170141183460469231713240559642174554112, 170141183460469231731687303715884105727, 79228162514264337593543950336, 0)",
    },
    // Narrow integers widened to 128 bits, and printed.
    .{
        .name = "narrow integers to I128 at the boundaries",
        .source = "((-128.I8).to_i128(), (255.U8).to_i128(), (-32768.I16).to_i128(), (65535.U16).to_i128(), (-2_147_483_648.I32).to_i128(), (4_294_967_295.U32).to_i128(), 0.I32.to_i128(), (-1.I32).to_i128())",
        .expected = "(-128, 255, -32768, 65535, -2147483648, 4294967295, 0, -1)",
    },
    .{
        .name = "narrow integers to Str at the boundaries",
        .source = "(List.map([-128.I8, 127], |x| x.to_str()), List.map([0.U8, 255], |x| x.to_str()), List.map([-32768.I16, 32767], |x| x.to_str()), List.map([0.U16, 65535], |x| x.to_str()), List.map([-2_147_483_648.I32, 2_147_483_647, 0], |x| x.to_str()), List.map([0.U32, 4_294_967_295], |x| x.to_str()))",
        .expected = "([\"-128\", \"127\"], [\"0\", \"255\"], [\"-32768\", \"32767\"], [\"0\", \"65535\"], [\"-2147483648\", \"2147483647\", \"0\"], [\"0\", \"4294967295\"])",
    },
    // interleave_hi takes the high lanes of both vectors, in turn.
    .{
        .name = "interleave_hi with distinct lanes",
        .source = "(U8x16.interleave_hi(U8x16.from_u128_bits(0x0f0e0d0c0b0a09080706050403020100), U8x16.from_u128_bits(0x737271706f6e6d6c6b6a696867666564)).to_list(), U16x8.interleave_hi(U16x8.from_u128_bits(0x0007_0006_0005_0004_0003_0002_0001_0000), U16x8.from_u128_bits(0x03ef_03ee_03ed_03ec_03eb_03ea_03e9_03e8)).to_list(), U32x4.interleave_hi(U32x4.from_u128_bits(0x00000003_00000002_00000001_00000000), U32x4.from_u128_bits(0xee6b2803_ee6b2802_ee6b2801_ee6b2800)).to_list())",
        .expected = "([8, 108, 9, 109, 10, 110, 11, 111, 12, 112, 13, 113, 14, 114, 15, 115], [4, 1004, 5, 1005, 6, 1006, 7, 1007], [2, 4000000002, 3, 4000000003])",
    },
    // A string pattern on the longest small string and the shortest heap one.
    .{
        .name = "string patterns at the small-string boundary",
        .source =
        \\{
        \\    pick = |s| match s {
        \\        "ab${x}yz" => x
        \\        _ => "miss"
        \\    }
        \\    (pick("ab1234567yz"), pick("ab12345678yz"), pick("ab"))
        \\}
        ,
        .expected = "(\"1234567\", \"12345678\", \"miss\")",
    },
    // Strings: small ones fit three words, bigger ones live on the heap.
    .{ .name = "a small string", .source = "\"hi\"", .expected = "\"hi\"" },
    .{ .name = "the longest small string", .source = "\"elevenchars\"", .expected = "\"elevenchars\"" },
    .{ .name = "a heap string", .source = "\"a string longer than three words\"", .expected = "\"a string longer than three words\"" },
    .{ .name = "Str.concat splits its arguments over registers and the stack", .source = "Str.concat(\"Hello, \", Str.repeat(\"world\", 3))", .expected = "\"Hello, worldworldworld\"" },
    .{ .name = "a string's byte count", .source = "Str.count_utf8_bytes(\"naïve café\")", .expected = "12" },
    // Lists: three words, with the length and capacity a word each.
    .{ .name = "a list length", .source = "List.len([1, 2, 3])", .expected = "3" },
    .{ .name = "a list grows on the heap", .source = "List.append(List.append([1.U8, 2], 3), 4)", .expected = "[1, 2, 3, 4]" },
    .{ .name = "a list of U64s", .source = "List.map([1.U64, 4_294_967_296, 3], |x| x * 2)", .expected = "[2, 8589934592, 6]" },
    .{ .name = "a list of strings", .source = "List.map([\"x\", Str.repeat(\"y\", 20)], |s| Str.concat(s, \"!\"))", .expected = "[\"x!\", \"yyyyyyyyyyyyyyyyyyyy!\"]" },
    // The host gives a block of 64 KiB or more a guard page right after
    // it, so growing a list past that faults if roc_realloc copies the new
    // length instead of only the old block's bytes.
    .{
        .name = "a list grows past 128 KiB",
        .source =
        \\{
        \\    grow = |list, n| if n == 0 list else grow(List.append(list, n), n - 1)
        \\    List.len(grow([], 100_000.U64))
        \\}
        ,
        .expected = "100000",
    },
    .{ .name = "List.get", .source = "(List.get([10.U32, 20, 30], 1), List.get([10.U32], 5))", .expected = "(Ok(20), Err(OutOfBounds))" },
    // Records, tags, boxes and closures.
    .{ .name = "a record of mixed widths", .source = "{ a: 1.U8, b: 5_000_000_000.U64, c: \"s\" }", .expected = "{ a: 1, b: 5000000000, c: \"s\" }" },
    // A closure that captures a value: under Boxy, a callable that never
    // outlives its call is built in the frame of the procedure that packs
    // it, and its refcount word holds the 4-byte frame marker.
    .{ .name = "a closure captures a U64", .source = "{ n = 5_000_000_000.U64\n List.map([1.U64, 2], |x| x + n) }", .expected = "[5000000001, 5000000002]" },
    .{ .name = "a closure captures a string", .source = "{ suffix = Str.repeat(\"!\", 13)\n List.map([\"a\", \"b\"], |s| Str.concat(s, suffix)) }", .expected = "[\"a!!!!!!!!!!!!!\", \"b!!!!!!!!!!!!!\"]" },
    .{ .name = "a box", .source = "Box.unbox(Box.box(5_000_000_000.U64))", .expected = "5000000000" },
    .{
        .name = "a closure capturing a string and a U64",
        .source =
        \\{
        \\    label = Str.repeat("ab", 10)
        \\    big = 5_000_000_000.U64
        \\    f = |n| (Str.count_utf8_bytes(label) + n, big + n)
        \\    f(2)
        \\}
        ,
        .expected = "(22, 5000000002)",
    },
    // SIMD vectors: a 16-byte vector argument is passed by pointer (the
    // result pointer leaves too few registers) and returned through a result
    // pointer, and a 64-bit lane is a value of two words.
    .{
        .name = "a procedure takes and returns a vector",
        .source =
        \\{
        \\    add_each = |v, n| v.plus_wrap(U8x16.splat(n))
        \\    add_each(U8x16.from_u128_bits(0x0f0e0d0c0b0a09080706050403020100), 250.U8).to_list()
        \\}
        ,
        .expected = "[250, 251, 252, 253, 254, 255, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9]",
    },
    .{
        .name = "a vector of 64-bit lanes",
        .source =
        \\{
        \\    widened_sum = |v| U32x4.to_u64x2_lo(v).plus_wrap(U32x4.to_u64x2_hi(v)).get_lane(1)
        \\    widened_sum(U32x4.from_u128_bits(23_768_448_754_279_301_313_689_798_362_509_551_616))
        \\}
        ,
        .expected = "4300000000",
    },
    // Tail calls replace the caller's frame, so deep recursion runs in
    // constant stack.
    .{
        .name = "tail calls run in constant stack",
        .source =
        \\{
        \\    count_down = |n, acc| if n == 0 acc else count_down(n - 1, acc + n)
        \\    count_down(1_000_000.U64, 0)
        \\}
        ,
        .expected = "500000500000",
    },
};

/// The C host: the allocator and failure functions the builtins call, and a
/// `main` that calls the case and prints the `Str` it returns. The allocator
/// puts a guard page right after each block of 64 KiB or more, so a read
/// past such a block faults.
const host_c =
    \\#include <stddef.h>
    \\#include <stdint.h>
    \\#include <stdio.h>
    \\#include <stdlib.h>
    \\#include <string.h>
    \\#include <sys/mman.h>
    \\#include <unistd.h>
    \\
    \\typedef struct {
    \\    uint8_t *bytes;
    \\    size_t capacity_or_alloc_ptr;
    \\    size_t length;
    \\} RocStr;
    \\
    \\extern RocStr roc_linked_case(void);
    \\
    \\static uintptr_t align_forward(uintptr_t value, size_t alignment) {
    \\    return (value + alignment - 1u) & ~(uintptr_t)(alignment - 1u);
    \\}
    \\
    \\/* What sits just below each block roc_alloc returns. */
    \\typedef struct {
    \\    void *raw;
    \\    size_t length;
    \\    size_t mapped_size; /* 0 for a malloc block */
    \\} BlockHeader;
    \\
    \\static BlockHeader *block_header(void *ptr) {
    \\    return (BlockHeader *)ptr - 1;
    \\}
    \\
    \\static void allocation_failed(void) {
    \\    fputs("allocation failed\n", stderr);
    \\    exit(3);
    \\}
    \\
    \\/* A block of this many bytes or more gets its own mapping, with a
    \\ * PROT_NONE guard page right after its end. A read past the block then
    \\ * faults instead of reading the next mapping, which qemu-user places
    \\ * right after it. */
    \\#define GUARDED_BLOCK_MIN 65536u
    \\
    \\static void *alloc_guarded(size_t length, size_t alignment) {
    \\    size_t page = (size_t)sysconf(_SC_PAGESIZE);
    \\    size_t data_size = align_forward(sizeof(BlockHeader) + alignment - 1u + length, page);
    \\    size_t mapped_size = data_size + page;
    \\    uint8_t *raw = mmap(NULL, mapped_size, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    \\    if (raw == MAP_FAILED) allocation_failed();
    \\    uint8_t *guard = raw + data_size;
    \\    if (mprotect(guard, page, PROT_NONE) != 0) allocation_failed();
    \\    void *aligned = (void *)((uintptr_t)(guard - length) & ~(uintptr_t)(alignment - 1u));
    \\    *block_header(aligned) = (BlockHeader){ .raw = raw, .length = length, .mapped_size = mapped_size };
    \\    return aligned;
    \\}
    \\
    \\void *roc_alloc(size_t length, size_t alignment) {
    \\    if (alignment < _Alignof(BlockHeader)) alignment = _Alignof(BlockHeader);
    \\    if (length >= GUARDED_BLOCK_MIN) return alloc_guarded(length, alignment);
    \\    uint8_t *raw = malloc(length + alignment - 1u + sizeof(BlockHeader));
    \\    if (raw == NULL) allocation_failed();
    \\    void *aligned = (void *)align_forward((uintptr_t)(raw + sizeof(BlockHeader)), alignment);
    \\    *block_header(aligned) = (BlockHeader){ .raw = raw, .length = length, .mapped_size = 0 };
    \\    return aligned;
    \\}
    \\
    \\void roc_dealloc(void *ptr, size_t alignment) {
    \\    (void)alignment;
    \\    if (ptr == NULL) return;
    \\    BlockHeader header = *block_header(ptr);
    \\    if (header.mapped_size != 0) {
    \\        munmap(header.raw, header.mapped_size);
    \\    } else {
    \\        free(header.raw);
    \\    }
    \\}
    \\
    \\void *roc_realloc(void *ptr, size_t new_length, size_t alignment) {
    \\    void *new_ptr = roc_alloc(new_length, alignment);
    \\    if (ptr != NULL) {
    \\        size_t old_length = block_header(ptr)->length;
    \\        memcpy(new_ptr, ptr, old_length < new_length ? old_length : new_length);
    \\        roc_dealloc(ptr, alignment);
    \\    }
    \\    return new_ptr;
    \\}
    \\
    \\void roc_dbg(const uint8_t *bytes, size_t len) {
    \\    fprintf(stderr, "dbg: %.*s\n", (int)len, (const char *)bytes);
    \\}
    \\
    \\void roc_expect_failed(const uint8_t *bytes, size_t len) {
    \\    fprintf(stderr, "expect failed: %.*s\n", (int)len, (const char *)bytes);
    \\}
    \\
    \\void roc_crashed(const uint8_t *bytes, size_t len) {
    \\    fprintf(stderr, "crashed: %.*s\n", (int)len, (const char *)bytes);
    \\    exit(2);
    \\}
    \\
    \\int main(void) {
    \\    RocStr result = roc_linked_case();
    \\    const uint8_t *bytes = result.bytes;
    \\    size_t len = result.length;
    \\    /* A small string keeps its bytes in the struct, and its length in
    \\       the last byte under the flag in the top bit. */
    \\    if ((intptr_t)result.length < 0) {
    \\        bytes = (const uint8_t *)&result;
    \\        len = bytes[sizeof(RocStr) - 1] & 0x7f;
    \\    }
    \\    fwrite(bytes, 1, len, stdout);
    \\    return 0;
    \\}
    \\
;

/// A failure the tool reports to the person running it, with the message
/// already written to the output.
const Failure = error{Reported};

const Report = struct {
    writer: *Io.Writer,

    fn fail(self: Report, comptime fmt: []const u8, args: anytype) Failure {
        self.writer.print(fmt ++ "\n", args) catch {};
        return error.Reported;
    }
};

pub fn main(init: std.process.Init) !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const io = init.io;
    var buffer: [4096]u8 = undefined;
    var output = Io.File.stderr().writer(io, &buffer);
    const writer = &output.interface;
    const report: Report = .{ .writer = writer };

    run(gpa, io, init, report) catch |err| switch (err) {
        error.Reported => {
            try writer.flush();
            std.process.exit(1);
        },
        else => return err,
    };
    try writer.flush();
}

const Paths = struct {
    zig_exe: []const u8,
    builtins_obj: []const u8,
    boxy_runtime_obj: []const u8,
    work_dir: []const u8,
    host_path: []const u8,
};

fn run(gpa: Allocator, io: Io, init: std.process.Init, report: Report) !void {
    var args = try std.process.Args.Iterator.initAllocator(init.minimal.args, gpa);
    defer args.deinit();
    _ = args.next();
    const zig_exe = args.next() orelse return report.fail(usage, .{});
    const builtins_obj = args.next() orelse return report.fail(usage, .{});
    const boxy_runtime_obj = args.next() orelse return report.fail(usage, .{});
    const link_smoke_exe = args.next() orelse return report.fail(usage, .{});
    const work_dir = args.next() orelse return report.fail(usage, .{});
    const filter = args.next();
    if (args.next()) |extra| return report.fail("unexpected argument `{s}`\n" ++ usage, .{extra});

    try requireQemu(gpa, io, report);

    const cwd = Io.Dir.cwd();
    try cwd.createDirPath(io, work_dir);
    const host_path = try std.fs.path.join(gpa, &.{ work_dir, "host.c" });
    try cwd.writeFile(io, .{ .sub_path = host_path, .data = host_c });
    const paths: Paths = .{ .zig_exe = zig_exe, .builtins_obj = builtins_obj, .boxy_runtime_obj = boxy_runtime_obj, .work_dir = work_dir, .host_path = host_path };

    var ran: usize = 0;
    var failed: usize = 0;
    ran += 1;
    runLinkSmoke(gpa, io, link_smoke_exe, report) catch |err| switch (err) {
        error.Reported => failed += 1,
        else => return err,
    };
    for (cases, 0..) |case, index| {
        if (filter) |wanted| if (std.mem.find(u8, case.name, wanted) == null) continue;
        for ([_]base.SpecializationStrategy{ .lss, .boxy }) |strategy| {
            ran += 1;
            runCase(gpa, io, paths, case, index, strategy, report) catch |err| switch (err) {
                error.Reported => failed += 1,
                else => return err,
            };
        }
    }
    if (failed != 0) return report.fail("arm32 linked tests: {d} of {d} failed", .{ failed, ran });
    try report.writer.print("arm32 linked tests: {d} passed\n", .{ran});
}

/// The executables run under `qemu-arm-static`, so the check needs it.
fn requireQemu(gpa: Allocator, io: Io, report: Report) !void {
    const result = std.process.run(gpa, io, .{ .argv = &.{ "qemu-arm-static", "--version" } }) catch |err| switch (err) {
        error.FileNotFound => return report.fail("arm32 linked tests need qemu-arm-static on PATH (the qemu-user-static package)", .{}),
        else => return err,
    };
    if (result.term != .exited or result.term.exited != 0) return report.fail("qemu-arm-static --version failed:\n{s}", .{result.stderr});
}

/// Run the link smoke executable, which must exit 0 and print exactly
/// `expected_stdout`.
fn runLinkSmoke(gpa: Allocator, io: Io, exe_path: []const u8, report: Report) !void {
    const result = try std.process.run(gpa, io, .{ .argv = &.{ "qemu-arm-static", "-cpu", "cortex-a9", exe_path } });
    if (result.term != .exited or result.term.exited != 0) {
        return report.fail("FAIL link smoke: the program ended with {any}:\n{s}", .{ result.term, result.stderr });
    }
    if (!std.mem.eql(u8, result.stdout, link_smoke.expected_stdout)) {
        return report.fail("FAIL link smoke:\n  expected: {s}\n  printed:  {s}", .{ link_smoke.expected_stdout, result.stdout });
    }
}

fn runCase(gpa: Allocator, io: Io, paths: Paths, case: Case, index: usize, strategy: base.SpecializationStrategy, report: Report) !void {
    const label = try std.fmt.allocPrint(gpa, "{s} [{t}]", .{ case.name, strategy });
    const object = compileCase(gpa, io, case, strategy) catch |err| return report.fail("FAIL {s}: compiling failed: {s}", .{ label, @errorName(err) });

    const cwd = Io.Dir.cwd();
    const obj_path = try std.fmt.allocPrint(gpa, "{s}/case{d}-{t}.o", .{ paths.work_dir, index, strategy });
    const exe_path = try std.fmt.allocPrint(gpa, "{s}/case{d}-{t}", .{ paths.work_dir, index, strategy });
    try cwd.writeFile(io, .{ .sub_path = obj_path, .data = object });

    const link = try std.process.run(gpa, io, .{
        .argv = &.{ paths.zig_exe, "cc", "-target", "arm-linux-musleabihf", "-static", paths.host_path, obj_path, paths.builtins_obj, paths.boxy_runtime_obj, "-o", exe_path },
    });
    if (link.term != .exited or link.term.exited != 0) return report.fail("FAIL {s}: linking failed:\n{s}", .{ label, link.stderr });

    // cortex-a9 sits on the arm32 CPU floor (`CpuLevel`): an instruction
    // above it, such as an integer divide or VFPv4, raises SIGILL.
    const result = try std.process.run(gpa, io, .{ .argv = &.{ "qemu-arm-static", "-cpu", "cortex-a9", exe_path } });
    if (result.term != .exited or result.term.exited != 0) {
        return report.fail("FAIL {s}: the program ended with {any}:\n{s}", .{ label, result.term, result.stderr });
    }
    if (!std.mem.eql(u8, result.stdout, case.expected)) {
        return report.fail("FAIL {s}:\n  expected: {s}\n  printed:  {s}", .{ label, case.expected, result.stdout });
    }
}

/// The case as an arm32 object whose global `roc_linked_case` returns the
/// inspected result through the C ABI.
fn compileCase(gpa: Allocator, io: Io, case: Case, strategy: base.SpecializationStrategy) ![]const u8 {
    var program = try eval.Inspected.compileInspectedProgramForTargetWithBuiltin(gpa, io, .expr, case.source, &.{}, .u32, null, null, strategy);
    defer program.deinit(gpa);
    const view = &program.lowered.view;
    const main_proc = program.lowered.mainProc();
    const spec = view.store.getProcSpec(main_proc);
    std.debug.assert(view.store.getLocalSpan(spec.args).len == 0);

    var compiler = backend.ObjectFileCompiler.init(gpa);
    var result = try compiler.compileToObjectFile(
        &view.store,
        &view.layouts,
        &.{.{ .symbol_name = "roc_linked_case", .proc = main_proc, .arg_layouts = &.{}, .ret_layout = spec.ret_layout }},
        view.static_data,
        view.store.getProcSpecs(),
        .arm32musl,
    );
    defer result.deinit();
    return try gpa.dupe(u8, result.object_bytes);
}
