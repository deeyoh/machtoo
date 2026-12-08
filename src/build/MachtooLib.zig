const MachtooLib = @This();
const std = @import("std");
const AddSharedCore = @import("AddSharedCore.zig");

lib: *std.Build.Step.Compile,

pub const Options = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.OptimizeMode,
    styles_step: *std.Build.Step,
};

pub fn initStatic(
    b: *std.Build,
    opts: Options
) MachtooLib {
    const lib = b.addLibrary(.{
        .name = "machtoo",
        .linkage = .static,
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/api.zig"),
            .target = opts.target,
            .optimize = opts.optimize,
            .link_libc = true,
        })
    });

    AddSharedCore.init(b, .{
        .artifact = lib,
        .target = opts.target,
        .optimize = opts.optimize,
        .styles_step = opts.styles_step
    });

    return .{ .lib = lib };
}
