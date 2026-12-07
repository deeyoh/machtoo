const GTKActionHandler = @This();

const ActionHandler = @import("../corepkg.zig").Action.Handler;
const App = @import("../App.zig");
const gtk = @import("gtk");
const builtin = @import("builtin");
const CommandsView = @import("CommandsView.zig");

base_window: *gtk.Window,
commands_view: CommandsView,

/// Stores the widget arguments to maintain a stateful
/// list of widget references in order to execute actions. Besides
/// hiding the window, it requests children widgets to manipulate
/// their state according to an action rather than the handler
/// directly manipulating the widgets. The handler is primarily
/// a wrapper around view functions.
pub fn init(
    window: *gtk.Window,
    commands_view: CommandsView,
) GTKActionHandler {
    return .{
        .base_window = window,
        .commands_view = commands_view,
    };
}

/// Mutates the app's action handler state to contain this handler.
/// Uses the `ActionHandler` interface.
pub fn register(self: *const GTKActionHandler, app_ptr: *App) void {
    app_ptr.*.state.action_handler = self.actionHandler();
}

fn hideMainWindow(ptr: *const anyopaque) callconv(.c) void {
    const self: *const GTKActionHandler = @ptrCast(@alignCast(ptr));
    self.base_window.as(gtk.Widget).setVisible(0);
    // self.base_window.destroy();
}

fn focusList(ptr: *const anyopaque) callconv(.c) void {
    const self: *const GTKActionHandler = @ptrCast(@alignCast(ptr));
    self.commands_view.focusList();
}

fn actionHandler(self: *const GTKActionHandler) ActionHandler {
    return .{
        .ptr = self,
        .hideMainWindowFn = hideMainWindow,
        .focusListFn = focusList,
    };
}
