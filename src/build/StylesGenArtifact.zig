/// Creates the run artifact to generate styles for the given
const StylesGenArtifact = @This();

const std = @import("std");
const Step = std.Build.Step;
const Runtime = @import("../apprt/runtime.zig").Runtime;

step: *Step,

pub const Options = struct {
    /// Style generator executable for CLI to invoke.
    exe: *std.Build.Step.Compile,
};

const StylesEnv = enum {
    gtk,
    swiftui,
};

pub fn create(b: *std.Build, opts: Options) *StylesGenArtifact {
    const self = b.allocator.create(StylesGenArtifact) catch @panic("OOM");

    opts.exe.root_module.addImport("app_runtime", b.createModule(.{
        .root_source_file = b.path("src/apprt/runtime.zig"),
    }));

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

    switch (gen_type) {
        .gtk => build_styles_cmd.addArg("gtk"),
        .swiftui => build_styles_cmd.addArg("swiftui"),
    }

    self.* = .{
        .step = &build_styles_cmd.step,
    };

    return self;
}
