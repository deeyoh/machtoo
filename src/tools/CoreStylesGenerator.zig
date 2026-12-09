/// Generates core styling files (fonts, colors) suitable for the
/// app's corresponding runtime. This is to enable a single
/// source of truth for styling for the two different UI systems:
///
/// - SwiftUI: This step produces Swift files containing structs 
/// that Swift code can access to see the defined styles in order 
/// to modify view components
///
/// - GTK: This step generates both a file that defines CSS classes
/// available for zig view components and the actual CSS file. The
/// actual CSS file will be embedded into the application binary
/// during build time.
///
/// It is a separate tool executable
const CoreStylesGenerator = @This();

const std = @import("std");
const toml = @import("toml");
const StylesEnv = @import("StylesEnv.zig").StylesEnv;

const STYLES_TOML_PATH: []const u8 = "styles/core.toml";

const Styles = struct {
    colors: Colors,

    const Colors = struct {
        primaryFg: []const u8,
    };
};

pub fn main(init: std.process.Init) !void {
    var iter = init.minimal.args.iterate();
    defer iter.deinit();

    var arena = std.heap.ArenaAllocator.init(init.gpa);
    defer arena.deinit();

    _ = iter.next();

    const env_arg = iter.next() orelse return error.MissingEnvOption;
    const output_path = iter.next() orelse return error.MissingOutputPathOption;

    const env = std.meta.stringToEnum(StylesEnv, env_arg) orelse
        return error.InvalidEnvironmentOption;

    //parse TOML and convert into vars. Interpolate for CSS string.
    var parser = toml.Parser(Styles).init(arena.allocator());
    parser.options.disallow_unknown_fields = true;
    defer parser.deinit();

    var result = try parser.parseFile(init.io, STYLES_TOML_PATH);
    defer result.deinit();

    const styles = result.value;

    switch (env) {
        .gtk => {
            //create CSS
            const file = try std.Io.Dir.cwd().createFile(init.io, output_path, .{
                .truncate = true
            });
            defer file.close(init.io);

            var buffer: [4096]u8 = undefined;
            var writer = file.writerStreaming(init.io, &buffer);

            try writer.interface.print(
                \\.h1 {{
                \\  color: {s};
                \\}}
            , .{
                styles.colors.primaryFg
            });
            try writer.interface.flush();
        },
        .swiftui => return error.SwiftUiStyleGenerationNotImplemented,
    }
}
