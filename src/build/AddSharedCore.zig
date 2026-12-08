/// Creates the core module. Central location for build steps that are
/// shared betwene both the GTK and library runtime.
/// Any shared functionality, such as
/// common dependencies, between the two build
/// systems will be defined here.
const AddSharedCore = @This();

const std = @import("std");

pub const Options = struct {
    // module: *std.Build.Module,
    artifact: *std.Build.Step.Compile,
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
    styles_step: *std.Build.Step,
};

pub fn init(
    b: *std.Build,
    opts: Options,
) void {
    const toml_dep = b.dependency("toml", .{
        .target = opts.target,
        .optimize = opts.optimize,
    });
    opts.artifact.root_module.addImport("toml", toml_dep.module("toml"));

    const embeddable_defaults = [_]struct {
        import_alias: []const u8,
        file_name: []const u8,
    }{
        .{
            .import_alias = "default_config",
            .file_name = "config.machtoo"
        },
        .{
            .import_alias = "command_schema",
            .file_name = "command.schema.toml",
        },
    };

    for (embeddable_defaults) |entry| {
        opts.artifact.root_module.addAnonymousImport(entry.import_alias, .{
            .root_source_file = b.path(entry.file_name)
        });
    }

    const cmark_dep = b.dependency("cmark", .{
        .target = opts.target,
        .optimize = opts.optimize
    });

    // generates the already substituted cmark_version header for project's
    // fetched version (CMake translation):
    //
    // https://github.com/commonmark/cmark/blob/master/src/CMakeLists.txt
    const headers = b.addWriteFiles();
    _ = headers.add("cmark_version.h",
        \\#ifndef CMARK_VERSION_H
        \\#define CMARK_VERSION_H
        \\#define CMARK_VERSION ((0 << 16) | (31 << 8) | 2)
        \\#define CMARK_VERSION_STRING "0.31.2"
        \\#endif
        \\
    );
    _ = headers.add("cmark_export.h",
        \\#ifndef CMARK_EXPORT_H
        \\#define CMARK_EXPORT_G
        \\#define CMARK_EXPORT
        \\#define CMARK_NO_EXPORT
        \\#endif
        \\
    );

    // translate C headers into Zig declarations
    const translated_cmark = b.addTranslateC(.{
        .root_source_file = cmark_dep.path("src/cmark.h"),
        .target = opts.target,
        .optimize = opts.optimize,
    });
    translated_cmark.addIncludePath(headers.getDirectory());

    const cmark = b.addLibrary(.{
        .name = "cmark",
        .linkage = .static,
        .root_module = b.createModule(.{
            .target = opts.target,
            .optimize = opts.optimize,
            .link_libc = true,
        }),
    });

    cmark.root_module.addIncludePath(cmark_dep.path("src"));
    cmark.root_module.addIncludePath(headers.getDirectory());

    cmark.root_module.addCSourceFiles(.{
        .root = cmark_dep.path("src"),
        .files = &.{
            "blocks.c",
            "buffer.c",
            "cmark.c",
            "cmark_ctype.c",
            "commonmark.c",
            "houdini_href_e.c",
            "houdini_html_e.c",
            "houdini_html_u.c",
            "html.c",
            "inlines.c",
            "iterator.c",
            "latex.c",
            "man.c",
            "node.c",
            "references.c",
            "render.c",
            "scanners.c",
            "utf8.c",
            "xml.c",
        },
        .flags = &.{"-std=c11"},
    });


    //import translated bindings and link
    const cmark_module = translated_cmark.createModule();
    cmark_module.linkLibrary(cmark);
    opts.artifact.root_module.addImport("cmark", cmark_module);
}

