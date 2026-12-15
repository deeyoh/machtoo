const types = @import("types.zig");
const MachtooApp = types.MachtooApp;
const ApiCommand = types.ApiCommand;
const ApiString = types.ApiString;
const alignHandle = types.alignHandle;

pub fn readCommands(
    handle: ?*MachtooApp,
    out_commands: ?[*]ApiCommand,
    capacity: usize,
) usize {
    const public_handle = handle orelse return 0;
    const api_app = alignHandle(public_handle);

    const commands = api_app.app.state.commands.getCommands();

    const output = out_commands orelse return commands.len;
    const write_count = @min(capacity, commands.len);

    for (commands[0..write_count], 0..) |command, i| {
        output[i] = .{
            .id = apiString(command.metadata.id),
            .name = apiString(command.metadata.name),
            .description = apiString(command.metadata.description),
        };
    }

    return commands.len;
}

/// Converts Zig string slice into a valid C-compatible type
fn apiString(value: []const u8) ApiString {
    return .{
        .ptr = if (value.len == 0) null else value.ptr,
        .len = value.len,
    };
}
