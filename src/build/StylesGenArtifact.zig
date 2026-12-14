/// Creates the run artifact to generate styles for the given
const StylesGenArtifact = @This();

const std = @import("std");
const Step = std.Build.Step;
const StylesEnv = @import("../tools/StylesEnv.zig").StylesEnv;

const Output = struct {
    name: []const u8,
    path: std.Build.LazyPath,
};

step: *Step,
outputs: []const Output,

pub const Options = struct {
    /// Style generator executable for CLI to invoke.
    exe: *std.Build.Step.Compile,
};

pub fn create(b: *std.Build, opts: Options) *StylesGenArtifact {
    const self = b.allocator.create(StylesGenArtifact) catch @panic("OOM");

    const styles_env = b.option(
        StylesEnv,
        "env", 
        "Environment to generate corresponding styles"
    );

    const gen_type: StylesEnv  = styles_env orelse 
        switch (b.graph.host.result.os.tag) {
            .linux => .gtk,
            .macos => .swiftui,
            else => @panic("Unsupported host OS; specify -Denv explicitly"),
        };

    const build_styles_cmd = b.addRunArtifact(opts.exe);
    build_styles_cmd.addFileInput(b.path("styles/core.toml"));

    const outputs: []const Output = switch (gen_type) {
        .gtk => blk: {
            const gtk_files = [_][]const u8 {
                "styles.css"
            };

            const items = b.allocator.alloc(Output, gtk_files.len) catch @panic("OOM");

            build_styles_cmd.addArg("gtk");
            for (gtk_files, items) |name, *item| {
                item.* = .{
                    .name = name,
                    .path = build_styles_cmd.addOutputFileArg2(name, .{}),
                };
            }

            break :blk items;
        },
        .swiftui => blk: {
            const swift_files = [_][]const u8 {
                "CoreStyles.swift"
            };

            const items = b.allocator.alloc(Output, swift_files.len) catch @panic("OOM");

            build_styles_cmd.addArg("swiftui");
            for (swift_files, items) |name, *item| {
                item.* = .{
                    .name = name,
                    .path = build_styles_cmd.addOutputFileArg2(name, .{}),
                };
            }

            break :blk items;
        },
    };


    self.* = .{
        .step = &build_styles_cmd.step,
        .outputs = outputs
    };

    return self;
}
