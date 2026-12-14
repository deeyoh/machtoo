const CommandsView = @This();

const gtk = @import("gtk");
const inputpkg = @import("../inputpkg.zig");
const std = @import("std");
const CommandRow = @import("components/CommandRow.zig");
const CommandMarkdown = @import("components/CommandMarkdown.zig");

pub const Model = struct {
    storage: *inputpkg.commands.Storage,

    fn count(self: *const Model) usize {
        return self.storage.commands.count();
    }
};

root: *gtk.Paned,
list: *gtk.ListBox,

/// Creates the main, default view of the application.
/// Displays both the commands list component and the
/// markdown details of the current focused row in the list.
///
/// Returns a `CommandsView` 
pub fn create(
    backing_alloc: std.mem.Allocator,
    model: *Model,
) !CommandsView {

    const panes = gtk.Paned.new(.horizontal);
    panes.as(gtk.Widget).setVexpand(1);

    const list = gtk.ListBox.new();
    var arena = std.heap.ArenaAllocator.init(backing_alloc);
    defer arena.deinit();

    for (0..model.count()) |idx| {
        // create row to append to list
        const command = model.*.storage.commands.values()[idx].metadata;
        const name = try arena.allocator().dupeSentinel(u8, command.name, 0);
        const description = try arena.allocator().dupeSentinel(u8, command.description, 0);

        const row_widget = try CommandRow.create(name.ptr, description.ptr);
        list.append(row_widget);
    }

    const scroll = gtk.ScrolledWindow.new();
    scroll.setChild(list.as(gtk.Widget));

    //add row callbacks
    _ = gtk.ListBox.signals.row_selected.connect(
        list,
        *Model,
        onRowSelected,
        model,
        .{}
    );

    // create markdown widget
    const markdown_widget = try CommandMarkdown.create();

    panes.setStartChild(scroll.as(gtk.Widget));
    panes.setEndChild(markdown_widget);

    return .{
        .root = panes,
        .list = list,
    };
}


/// Allows accessing the commands view as a GTK widget through its
/// root panes
pub fn widget(self: *const CommandsView) *gtk.Widget {
    return self.root.as(gtk.Widget);
}

/// Focuses the list widget.
pub fn focusList(self: *const CommandsView) void {
    _ = self.list.as(gtk.Widget).grabFocus();
}

fn onRowSelected(
    _: *gtk.ListBox,
    maybe_row: ?*gtk.ListBoxRow,
    model: *Model,
) callconv(.c) void {
    const row = maybe_row orelse return;

    const index: usize = @intCast(row.getIndex());
    const command = model.storage.commands.values()[index];

    std.debug.print("HERE: {s}", .{command.metadata.name});
}
