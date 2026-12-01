const gtk = @import("gtk");

pub fn create(
    name: [*:0]const u8,
    description: [*:0]const u8,
) !*gtk.Widget {
    const box = gtk.Box.new(.vertical, 4);
    const content = box.as(gtk.Widget);
    content.setMarginTop(8);
    content.setMarginBottom(8);
    content.setMarginStart(12);
    content.setMarginEnd(12);

    const title = gtk.Label.new(name);
    title.setXalign(0);
    title.as(gtk.Widget).addCssClass("heading");

    const subtitle = gtk.Label.new(description);
    subtitle.setXalign(0);
    subtitle.setWrap(1);
    subtitle.as(gtk.Widget).addCssClass("dim-label");

    box.append(title.as(gtk.Widget));
    box.append(subtitle.as(gtk.Widget));

    const row = gtk.ListBoxRow.new();
    row.setChild(content);
    return row.as(gtk.Widget);
}
