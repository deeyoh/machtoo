const gtk = @import("gtk");

pub fn create(
) !*gtk.Widget {
    const box = gtk.Box.new(.vertical, 4);
    const parent = box.as(gtk.Widget);

    const holder: [*:0]const u8 = "Hello, World!";
    const tmp = gtk.Label.new(holder);
    tmp.as(gtk.Widget).addCssClass("h1");

    box.append(tmp.as(gtk.Widget));
    return parent;
}
