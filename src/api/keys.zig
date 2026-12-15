const inputpkg = @import("../inputpkg.zig");
const types = @import("types.zig");
const MachtooApp = types.MachtooApp;
const ApiKeyEvent = types.ApiKeyEvent;
const alignHandle = types.alignHandle;

pub fn keyEvent(
    handle: ?*MachtooApp,
    event: ApiKeyEvent,
) bool {
    const public_handle = handle orelse return false;
    const api_app = alignHandle(public_handle);

    const action: inputpkg.key.ActionVariant = switch (event.action) {
        0 => .release,
        1 => .press,
        else => return false,
    };

    const translated_event: inputpkg.KeyEvent = .{
        .action = action,
        .physical_key = inputpkg.keycodes.translate(event.native_keycode),
        .mods = .{
            .bits = event.mods & inputpkg.key.Mods.mask,
        },
    };

    return api_app.app.handleKeyEvent(translated_event);
}
