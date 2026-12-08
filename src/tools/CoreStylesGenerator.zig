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
const AppRuntime = @import("app_runtime").Runtime;

pub const Options = struct {
    app_runtime: AppRuntime = .none,
};


// Depends on runtime 
pub fn build() void {
}


pub fn main(init: std.process.Init.Minimal) !void {
    var iter = init.args.iterate();
    defer iter.deinit();

    _ = iter.next();

    const env = iter.next() orelse return error.MissingEnvOption;

    std.debug.print("Active environment: {s}\n", .{env});
}
