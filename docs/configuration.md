# Configuration

Status: user reference

Shibumi keeps Omarchy-owned shell configuration and suite bookkeeping
separate.

## Omarchy shell configuration

The active bar, plugin activation, bar layout, and Shibumi settings live in:

```text
~/.config/omarchy/shell.json
```

Shibumi settings live in the unique `plugins[]` entry whose `id` is
`hancore.shibumi.state`. That entry has `shibumiStateSchemaVersion: 1` and a
`shibumi` object with `version: 1`. State validates the canonical envelope and
normalizes its settings for presentation; invalid canonical storage makes State
unavailable rather than silently falling back. The settings include:

- V1 and V2 widget order, explicit V1 base/extra slot roles, and split
  boundaries;
- per-widget enabled state and appearance;
- bar style and semantic accent;
- V1 border, shadow, and Radius 12/6 settings;
- V2 Border, Panels (including tooltip borders) and Shadow settings;
- workspace mode and presentation;
- G1 launcher identity;
- image and media picker styles;
- the selected thermal sensor and its persisted Celsius or Fahrenheit display;
- separate V1 and Light choices in **Bars → Gap Animations** (both default to Off);
- independent V1, V2 and V3 layout-protection preferences.

Use the Control Center for normal changes. Manual JSON edits can be rejected or
normalized when they violate the schema. Setters accept queued changes; only
matching file readback confirms persistence. Unknown fields in the State entry,
including nested settings, survive ordinary settings writes.

### Gap animations

**Pulse** travels around islands and across gaps. **Pulse 2** charges the rims
in place, then flashes across the gaps. Other choices: **Bolt**, **Bolt 2**,
**Bond**, **String**, **Stitch** and **Aurora**.
V1 also offers **Reactor** and **Quotes**. V1 keeps `reactor.mode`; the former
Stream, Surge, Stream 2 and Surge 2 choices now show String, Stitch, Bond and
Aurora respectively. Light stores its own `v3LightEffect` only when enabled.

### Light bar layout

In **Bars → Position & Layout**, **Merge all** joins the islands into a
square-ended, full-height bar. Its border runs only along the desktop side.
**Floating** joins them in a rounded capsule
from the first sign to the last. Both reserve the same desktop space.
**Split all** separates the islands without changing which form returns when
you join the last gap by hand.

The `shibumi.v3LightForm` setting stores `"floating"` for the capsule. A
missing or unrecognized value means flush. **Restore** in Light clears
this choice along with the saved joins.

### Light Frames

Choose **Clear** or **Soft** for each edge. Workspaces and Status start soft;
Menu, Clock, Media, Quick, AI, Hardware and System start clear. Light defaults
to **Dimmed** except on Quick, where **Off** leaves just the dim ring.
**Use for all** applies the selected edge or light to all nine. **On change**
becomes **Dimmed** on Menu and **Off** on Quick.

`shibumi.v3Arcs` stores per-frame overrides: `edge` (`clear` or `soft`) and
`light` (`off`, `dim`, `bright` or `change`). Quick uses `quick.ring` instead
of `quick.light` and ignores the old key.

### Sign, frame and thread colours

In **Bars → Color**, choose **Everything**, **Highlights**, **Signs** or
**Frames** (**Thread** in Paper), then a swatch. Highlights and signs are
shared. **Everything** also sets Light’s frames or makes Paper’s thread follow
the highlight. **A** follows the theme accent. Warnings keep their colours.

**Theme** resets Everything, Signs or Frames to defaults. To make the thread
follow highlights again, pick the current highlight swatch under **Thread**.
State stores overrides in `shibumi.v3SignColor`, `shibumi.v3FrameColor` and
`shibumi.v3Thread`.

On Paper, **Thread end** chooses what hangs from the upper strip after a cut:
**Loop** (default), **Coil**, **Bow** or **Loose**. The lower loop stays in
place. Narrow gaps hide the upper end so the two ends cannot touch. Only
non-default choices are stored in `shibumi.v3ThreadEnd`.

### Paper colour

In **Bars → Position & Layout**, choose **Theme**, **Light** or **Dark** next
to the left and right edge controls. **Theme** follows Omarchy. **Light** uses
washi `#ece6d8` with `#23272a` ink; **Dark** uses `#1b1f21` with `#e6e1d3` ink.
The choice applies only to Paper, including its tooltips and panels. Theme
accents and thread colours keep their hue, adjusted for contrast.

State stores `shibumi.v3PaperColor` as `"light"` or `"dark"`. A missing or
unrecognized value means **Theme**.

### Show bar on

With multiple monitors, use **Bars → Show bar on** to select one or more.
Selecting every monitor or clearing the last one returns to **All** (the
initial setting). If none of your choices is connected, all monitors get a
bar until a chosen one returns. Panel and edit requests from a monitor
without a bar go to a monitor with one.

State stores `presentation.monitors` as a list of output names. For example,
`shibumi-suite` IPC accepts `setBarAppearance monitors ' ["DP-1","DP-2"]'`;
use `' []'` for **All**. Keep the leading space inside the quotes so `qs ipc`
passes the array as one argument.

### Opaque, Glass or Clear

Choose a card under **Bars → Bar Surface**. **Opaque** and **Glass** set
Omarchy’s `bar.background` in `shell.json` to `opaque` or `glassy`.
Either choice in Omarchy’s own menu also overrides Clear.

**Clear** puts the signs directly on the wallpaper in V1, V2 and Light.
The signs adapt to the wallpaper. On busy backgrounds a soft veil helps
keep them readable. Panels and tooltips keep their opaque theme colors.
Paper shows only Opaque and Glass and stays filled when Clear is selected
on another bar.

Clear saves `shibumi.clearBar: true` in the State plugin and sets
`bar.background` to `none`. Without that opt-in, `none` still means Opaque.

With glass, the bar is 55% opaque and Shibumi panels are 75% opaque. This
works in V1, Full, Fit, Dock, Notch, Light and all three Paper colours.
Paper tooltips use the panel opacity. The thread and gaps stay clear of blur.
V1 labels such as NET and BAT become stronger; muted VOL stays dim. Dialogs,
the drag preview and other plugins’ panels keep their usual colors.

Shibumi asks Quickshell to blur only the visible surfaces, leaving the gaps
between islands clear. No layer rule is needed. Shibumi does not install
rules or enable global blur. If glass looks opaque, check
`hyprctl getoption decoration:blur:enabled`. When Hyprland disables blur
(for example on software rendering) or the option cannot be read, Shibumi
keeps the normal fills. It checks again when you select glass or reload
Hyprland’s configuration.

**Shadow** defaults off in V1 and on in Full, Fit and Dock. V1 and V2 keep
separate choices. Notch has no shadow. Glass and Clear disable **Shadow**
without changing the saved choice. Clear also disables **Border** except
in V1, where it controls the fine outlines around the pills.

### Appearance IPC

Maintainer automation must name the owning appearance profile explicitly:

```text
qs ipc -p /usr/share/omarchy/shell call shibumi-suite \
  setWidgetAppearanceForVariant G1 v2 widgetPadding '"roomy"'
```

The accepted variants are `v1` and `v2`. Variant-scoped values such as display
mode, color, border, padding, radius, and opacity are stored only below the
matching `widgets.Gx.appearance.<variant>` object. Updating one profile cannot
change the other profile.

The legacy `setWidgetAppearance` IPC method remains available only for the
group-wide `separator` boolean. It returns `variant-required` for scoped
appearance keys instead of writing an ignored top-level fallback.

### V1 layout slots

V1 keeps seven base slots on the left, one in the center, and seven on the
right. **Edit** beside **Position & Layout** in **Bars** exposes those positions as drop targets and allows
up to two additional slots on each outer side and one in the center (two
center positions total; default: G8 alone). The existing `+` appears in
edit mode; adding the second position does not move G8. A saved one-position
center stays unchanged until you explicitly add a slot. Only empty extra slots
can be removed. A two-position center exposes the same positional split marker,
hit target, and spacing as the outer regions. Existing configurations without
`splits.center` migrate it to a disabled boolean array matching the center order;
the settings schema remains version 1.

- `+` adds an empty slot up to nine positions per outer side or two in the center.
- Dragging a group onto an occupied slot swaps the two groups; dragging it onto
  an empty slot moves it there and leaves its former base position available.
- Base positions remain locked drop targets. Only an empty extra position can
  be removed.
- A disabled, hardware-unavailable, or responsively hidden V1 group remains a
  compact proxy while editing, so its position can still be changed.
- Splits remain positional in all three regions. Adding or removing a slot
  resizes that region's split array in the same validated transaction while
  preserving the other regions and both section boundaries.
- **Restore** returns V1 to its fixed `7 / 1 / 7` default and removes
  every extra position.

### Layout protection

In **Bars**, look beside **Position & Layout** for **Edit**, **Restore** and
**Lock**. To reset the active layout, choose **Restore** and then **Restore?**
within three seconds. This resets V1 slots and splits, V2 slots and dividers,
or V3 sign order and the current style's gaps. There is no undo. Moving focus,
using another control or leaving the page cancels confirmation.

V1, V2 and V3 each start unlocked. **Lock** hides **Restore** and disables
bulk changes. Choose **Edit** to temporarily allow direct split, divider and
section-boundary changes. Escape or an outside click ends editing and protects
the layout again. Choose **Unlock** beside **Locked** to remove protection.

Existing fixed-layout configurations migrate without changing group order or
split values. Order, slot roles, and split arrays are accepted as one unit; an
invalid partial layout falls back as a unit instead of combining mismatched
pieces.

Installing an additional compatible bar widget creates one stable V1 group
named from the plugin ID (for example `G:example.weather`). The group is added
to an outer extra slot by default and participates in the same drag/drop
transactions as G1–G15. A center-bound provider can instead use an explicitly
added empty center slot. Its identity never depends on installation order, so
restarts, V1/V2 switching, and multi-monitor rendering cannot renumber it.
Removing a provider directly from an extra removes that slot atomically. If
it is in a base position, automatic repair requires exactly one occupied extra
containing a fixed group. When several extras are occupied, removal is refused
without changing the layout: the saved layout has no history to identify the
correct return slot. Move the provider back into an extra, then remove it.
The Control Center checks this before starting plugin uninstall. Direct external
Omarchy commands are outside this bar-layout transaction. No saved layout is
migrated. At most two extra positions per outer side are accepted. When all
four are occupied, an outer-bound unrelated widget is rejected instead of
silently consuming the center or rendering outside V1's managed layout.

New managed V1 family replacements require single-instance providers.
An `allowMultiple` family provider is refused without changing layout, registry
enablement or family state. These checks use the actually selected clone when
one is active, not the original manifest. A valid active clone keeps its own
ID and entry settings when explicitly added as a managed family provider.
Existing explicit placements are not converted on load; unrelated multi-instance
widgets and V2 retain their allocation/removal behavior.

A newly placed family alternative is different: it uses one displaced fixed
slot, such as G6 for an Audio replacement, without consuming an extra position.
That slot keeps its saved position and split/drag identity. The alternative
keeps its own settings and standard provider surface. Only one provider can
use a fixed slot; further providers need their own positions. Existing dynamic
placements from earlier versions remain where the user put them and are not
converted automatically. Family replacement neither adds a position nor changes
the layout schema. Separately, a center-bound unrelated provider can use an
already added empty center slot; automatic plugin placement never expands the
center. Other additions retain the existing outer-slot allocation.

On narrow outputs, unassigned provider widths count toward the existing
responsive stages. Center extras also reduce the space available to the
clock/weather group, as does a widget in the optional second center slot.
This corrects the budget; it does not add an overflow menu
or new hiding priorities, and content wider than the final stage can still
exceed the available space.

## Picker routing

The **Themes & Wallpapers** choice controls which provider handles Omarchy's
authoritative menu actions:

- **Omarchy** runs the original Quattro carousel action;
- **Tanzaku** opens the Shibumi Tanzaku picker;
- **Hearthstone** opens the Shibumi Hearthstone picker.

During installation, Shibumi routes Quattro's `style.theme` / `style.background`
or `appearance.theme` / `appearance.background` actions through the user extension
at `~/.config/omarchy/extensions/omarchy-menu.jsonc`. When Theme or Background
is a submenu, Shibumi routes only `appearance.theme.choose` or
`appearance.background.choose`, leaving the other submenu actions available. Existing
user and plugin entries remain in place, updates are idempotent, and uninstall
removes only the Shibumi-managed block. Shibumi does not patch Quattro,
Hyprland bindings, or files below `/usr/share/omarchy`.

The existing Quattro shortcuts and App Menu actions therefore open the chosen
Shibumi provider. If the quick-access service is unavailable, declines the
request, or **Omarchy** is selected, routing falls back to the native Omarchy
picker.

`shibumi-suite deactivate` remembers the Theme & Wallpaper provider and selects **Omarchy** while the stock bar is active.
`shibumi-suite activate` restores the remembered provider. Screenshots & Videos is independent and retained.
`deactivate --keep-layout` continues to select **Omarchy** without remembering the provider.

## Bar ownership

`bar.id` selects the active full-bar host. Shibumi and Omarchy retain separate
layout snapshots through the suite's continuity manager.

- **Quick** in the Control Center switches between V1, V2, and Omarchy Bar.
- **Bars** configures only the currently active Shibumi generation.
- `shibumi-suite deactivate` selects Omarchy while retaining Shibumi.
- `shibumi-suite activate` restores Shibumi and its managed layout.
- `omarchy bar reset` selects the stock host without a full defaults reset.
- `omarchy bar defaults` replaces the complete `bar` object and its layout,
  but retains canonical State service-entry settings.
- Native disable/removal of State deletes its entry. Use suite lifecycle
  commands; `uninstall --keep-settings` retains the complete dormant entry.

Shibumi ignores the legacy stock-bar field `bar.transparent`. Suite install,
update, activation, deactivation and migration preserve it. Explicitly changing
the background through Omarchy replaces that field with `bar.background`.

## Plugin installation and suite state

Installed plugin payloads live under:

```text
${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/hancore.shibumi.*/
```

Suite ownership, revision, payload hashes, and transaction recovery data live
under:

```text
${XDG_STATE_HOME:-$HOME/.local/state}/shibumi/
```

Transient cache data lives under:

```text
${XDG_CACHE_HOME:-$HOME/.cache}/shibumi/
```

Do not add repository-root imports, private sibling imports, or undeclared
state paths to installed plugins. The only cross-plugin QML imports are the
exact, declared State runtime and passive-presentation modules.

## Theme ownership

Omarchy owns the active theme and its color files. Shibumi maps those colors to
semantic presentation tokens and owns its geometry, typography, component
states, and interaction behavior.

The configured accent stores a semantic role such as `color01`, not a raw
color value. Theme changes therefore update Shibumi without rewriting personal
settings.

## Defaults

The current defaults are defined by
[`hancore.shibumi.state/ShibumiConfig.js`](../hancore.shibumi.state/ShibumiConfig.js)
and the suite profile in
[`contracts/plugin-suite-v1.json`](../contracts/plugin-suite-v1.json).
Machine-readable contracts, not prose examples, are authoritative.
