const std = @import("std");
const specs = @import("fx_test_specs.zig");
pub fn main() void {
    for (specs.io_spec_tests, 0..) |s, i| {
        std.debug.print("{d}\x1f{s}\x1f{}\x1f{}\x1f{d}\x1f{s}\x1e\n", .{ i, s.roc_file, s.skip, s.skip_on_windows, s.expected_build_stderr_contains.len, s.io_spec });
    }
}
