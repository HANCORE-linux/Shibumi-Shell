# Settings

Open [Control Center](getting-started.md) → **Configure**.

## Bars

### Position & Layout

| Option | What it does |
| --- | --- |
| **Edit** | Drag widgets to a new place. `Esc` ends editing |
| **Restore** | Resets the layout of the current bar. Click **Restore?** within three seconds to confirm. There is no undo. Not shown while the layout is locked |
| **Lock** | Prevents changes by accident. **Unlock** allows them again |
| **Merge all**, **Split all** | Join or separate islands in V1 and V3 |
| **Floating** (V3 Light) | Joins the islands in a rounded bar that stands free of the edge |
| **Cut all** (V3 Paper) | Cuts the thread between all signs |
| **Theme**, **Light**, **Dark** (V3 Paper) | Color of the paper |

You can also split or join a single gap: hover over it in V1 or V3 and click.

While editing V1, **+** adds a free slot: up to two on each side and one in the
center. Drag a widget onto a free slot to move it, or onto another widget to swap
them.

### Bar Surface

Each bar version keeps its own choice, including separate choices for V3 Light and V3 Paper.

| Option | What it does |
| --- | --- |
| **Opaque** | Solid bar and panels |
| **Glass** | Blurs the desktop behind the bar and panels |
| **Clear** | No bar background. Signs turn light or dark to match the wallpaper |
| **Border** | Outlines the bar (in Clear, V1 only) and, in V1 and V3 Paper, panels and tooltips |
| **Panels** (V2, V3 Light) | Outlines panels and tooltips |
| **Shadow** | Soft shadow behind the bar. Only with **Opaque**, and not in Notch |
| **Radius 12**, **Radius 6** (V1) | How round the islands are |

V3 Paper has no **Clear**. Glass needs blur in Hyprland. Does it look solid? See
[troubleshooting](development/troubleshooting.md).

### Colors

- **V1 and V2:** pick the highlight color under **Bar Accent**.
- **V3:** first pick what to color, then the color: **Everything**,
  **Highlights**, **Signs** or **Frames** (**Thread** in Paper).

**A** follows your theme's accent. **Theme** resets Everything, Signs or Frames.
Warnings keep their own color.

### Light frames

V3 Light frames can show the time, volume and other readings.

| Option | Choices |
| --- | --- |
| **Shows** | What the frame displays, where there is more than one |
| **Edge** | **Clear** or **Soft** |
| **Light** | **Off**, **On change**, **Dimmed** or **Bright** |

**Use for all** applies the edge or light to every frame. **On change** becomes
**Dimmed** on Menu and **Off** on Quick.

### Animations

| Bar | Choices |
| --- | --- |
| **V1** | Pulse, Pulse 2, Bolt, Bolt 2, Bond, String, Stitch, Aurora, Reactor, Quotes |
| **V3 Light** | Pulse, Pulse 2, Bolt, Bolt 2, Bond, String, Stitch, Aurora |
| **V3 Paper** | Breeze, Lantern |

All are off by default.

### Thread end

In V3 Paper, this is the end of the thread after you cut it: **Loop**, **Coil**,
**Bow** or **Loose**.

### Show bar on

Appears with two or more monitors. Pick one or more, or **All**. If none of them
is connected, every monitor gets a bar.

## Icons

Shows or hides widgets and changes how each one looks: icon, text or both, shape,
spacing, colors and outline. V1 and V2 keep separate looks. In V3 you show or hide
widgets and choose where a reading comes from, such as the temperature sensor.

## Workspaces

Shows five workspaces, ten, or only the active ones. The markers depend on the
bar, for example **Strokes** or **Numbers** in V3 Light and **Numbers** or
**Kanji** in V3 Paper.

## Pickers

| For | Choices |
| --- | --- |
| **Themes** tab | Omarchy, Tanzaku, Hearthstone |
| **Wallpapers** tab | Omarchy, Tanzaku, Hearthstone |
| Screenshots and videos | Carousel, Tanzaku, Hearthstone |

Omarchy's theme and wallpaper shortcuts and menu use your choices.

## Plugins

Add, remove and place other authors' widgets. In V1 and V2 you place them like
any other widget. In V3 they are in the tray.

## Where your settings are stored

Back up `~/.config/omarchy/shell.json` to save your settings. Use the Control
Center for changes. Invalid entries can prevent settings from loading.

For developers: [settings storage](development/settings-storage.md)
