const std = @import("std");
const buildpkg = @import("src/build/buildpkg.zig");

const MachtooLib = buildpkg.MachtooLib;
const AddSharedCore = buildpkg.AddSharedCore;
const LipoStep = buildpkg.LipoStep;
const XCFrameworkStep = buildpkg.XCFrameworkStep;
const StylesGenArtifact = buildpkg.StylesGenArtifact;

pub fn build(b: *std.Build) void {
    // const mod_tests = b.addTest(.{
    //     .root_module = mod,
    // });
    //
    // const run_mod_tests = b.addRunArtifact(mod_tests);
    //
    // const exe_tests = b.addTest(.{
    //     .root_module = exe.root_module,
    // });
    // const run_exe_tests = b.addRunArtifact(exe_tests);
    // const test_step = b.step("test", "Run tests");
    // test_step.dependOn(&run_mod_tests.step);
    // test_step.dependOn(&run_exe_tests.step);

    const config = buildpkg.Config.init(b);
    const runtime = config.app_runtime;

    // add the run artifact to generate core styles
    const styles_gen_exe = b.addExecutable(.{
        .name = "machtoo_styles_generator",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/tools/CoreStylesGenerator.zig"),
            .target = b.graph.host
        }),
    });
    const toml_dep = b.dependency("toml", .{
        .target = b.graph.host,
        .optimize = .Debug
    });
    styles_gen_exe.root_module.addImport("toml", toml_dep.module("toml"));

    // separate cli command to generate styles (this is primarily used for development /
    // inspecting the contents of the generated styles). When building + running 
    // the application, it is configured in the switch block to automatically generate
    const styles = StylesGenArtifact.create(b, .{
        .exe = styles_gen_exe,
    });
    
    const styles_run_step = b.step("styles", "Generation application's core styles");
    styles_run_step.dependOn(styles.step);

    switch (runtime) {
        .gtk => {
            std.debug.print("config app runtime determined: {}\n", .{config.app_runtime});
            const exe = b.addExecutable(.{
                .name = "machtoo",
                .root_module = b.createModule(.{
                    .root_source_file = b.path("src/main.zig"),
                    .target = config.target,
                    .optimize = config.optimize,
                    .link_libc = true
                }),
                .use_llvm = true,
                .use_lld = true,
            });

            //embeds CSS; for import names refer to `build/StylesGenArtifact.zig`
            for (styles.outputs) |output| {
                exe.root_module.addAnonymousImport(output.name, .{
                    .root_source_file = output.path
                });
            }

            AddSharedCore.init(b, .{
                .artifact = exe,
                .target = config.target,
                .optimize = config.optimize,
            });

            b.installArtifact(exe);

            const run_step = b.step("run", "Run the GTK app");
            const run_cmd = if (config.target.result.os.tag == .linux and
                b.graph.environ_map.get("MACHTOO_DYNAMIC_LINKER") != null)
                blk: {
                    const loader = b.graph.environ_map.get("MACHTOO_DYNAMIC_LINKER").?;
                    const cmd = b.addSystemCommand(&.{loader});
                    cmd.addArtifactArg(exe);
                    break :blk cmd;
                }
            else
                b.addRunArtifact(exe);
            run_step.dependOn(&run_cmd.step);
            run_cmd.step.dependOn(b.getInstallStep());
            run_cmd.addPassthruArgs();

            if (b.lazyDependency("zig_gobject", .{})) |gobject_dep| {
                exe.root_module.addImport("gtk", gobject_dep.module("gtk4"));
                exe.root_module.addImport("gio", gobject_dep.module("gio2"));
                exe.root_module.addImport("gdk", gobject_dep.module("gdk4"));
            }
        },
        .none => {
            //@NOTE: === STATIC LIBRARY ===
            std.debug.print("config app runtime determined: {}\n", .{config.app_runtime});

            // installs generated styles into zig-out/shared
            // for (styles.outputs) |output| {
            //     const install_style = b.addInstallFile(
            //         output.path,
            //         b.fmt("shared/{s}", .{output.name}),
            //     );
            //
            //     styles_run_step.dependOn(&install_style.step);
            //     b.getInstallStep().dependOn(&install_style.step);
            // }

            // generate the styles into Swift file tree so Xcode picks up and compiles
            const generated_sources = b.addUpdateSourceFiles();

            for (styles.outputs) |output| {
                generated_sources.addCopyFileToSource(
                    output.path,
                    b.fmt(
                        "macos/machtoo/machtoo/Generated/{s}",
                        .{output.name},
                    ),
                );
            }

            styles_run_step.dependOn(&generated_sources.step);
            b.getInstallStep().dependOn(&generated_sources.step);

            // initStatic contains the `AddSharedCore` step
            const arm = MachtooLib.initStatic(b, .{
                .target = b.resolveTargetQuery(.{
                    .cpu_arch = .aarch64,
                    .os_tag = .macos,
                }),
                .optimize = config.optimize,
            });

            const intel = MachtooLib.initStatic(b, .{
                .target = b.resolveTargetQuery(.{
                    .cpu_arch = .x86_64,
                    .os_tag = .macos,
                }),
                .optimize = config.optimize,
            });

            const universal = LipoStep.create(b, .{
                .name = "machtoo",
                .out_name = "libmachtoo.a",
                .input_a = arm.lib.getEmittedBin(),
                .input_b = intel.lib.getEmittedBin(),
            });

            const install = b.addInstallFile(
                universal.output,
                "lib/libmachtoo.a",
            );

            b.getInstallStep().dependOn(&install.step);

            const xcframework = XCFrameworkStep.create(b, .{
                .name = "MachtooKit",
                .out_path = "macos/MachtooKit.xcframework",
                .library = universal.output,
                .headers = b.path("include"),
            });

            b.default_step.dependOn(xcframework.step);
        },
    }
}
