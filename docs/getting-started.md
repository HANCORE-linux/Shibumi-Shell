# Get started

Status: user reference

Shibumi is a native bar and plugin suite for Omarchy Quattro. It provides the
approved QS Rise V1 and V2 layouts, a V3 side bar, controls, widgets, panels, and interaction
model without replacing Omarchy's plugin system or starting a second
Quickshell process.

Shibumi is an independent third-party project. It is not an official Omarchy
product, official Omarchy bar, or Basecamp-maintained plugin.

## Open the Control Center

Select the **Shibumi** wordmark in the bar. The Control Center keeps the
supported shell settings in seven focused pages:

- **Bars** switches bar hosts and configures the active bar layout and surface.
- **Icons** controls the icon/content mode and visual presentation of widgets
  active in the current bar layout.
- **Logo** selects the launcher wordmark or icon.
- **Workspaces** controls workspace count and marker style.
- **Pickers** selects the theme, wallpaper, screenshot, and video browser.
- **Widgets** enables, configures, and places compatible bar widgets.
- **Advanced** contains maintenance and session actions.

## Switch bar hosts

Use **Bars** to move between Shibumi and the stock Omarchy bar. Each host keeps
its own layout, and both return paths remain available after the switch.

The suite also provides transactional activate and deactivate commands for
recovery or terminal use. See [install and update](install.md#switch-bar-hosts)
for those commands and the difference between an Omarchy bar reset and a full
defaults reset.

## The V3 side bar

In Control Center → **Quick**, select **V3**. Open **Bars** to choose **Light**
or **Paper** and place the bar on the **Left** or **Right** edge.
Hover over a gap until the control appears, then click to split or join.
On Paper, you can also cut the thread. In **Bars**, use **Merge all** or
**Split all** to change the whole layout, then **Lock** beside **Position & Layout**
to prevent accidental edits.
Plugins from other authors sit in the side bar's tray.
Switch back to **V1** or **V2** in **Quick** at any time. Their settings stay saved.

## Customize Shibumi

The Control Center exposes the supported product settings:

- switch between V1, V2 and V3;
- place V1 or V2 at the top or bottom and select its shell shape;
- choose a semantic accent from the active Omarchy theme;
- choose monitors, borders, V1 Radius 12/6 and V2 panel outlines;
- choose Opaque or Glass, or use Clear in V1, V2 and Light to show the signs
  directly on the wallpaper;
- adjust shadows on opaque bars except in Notch;
- choose workspace presentation and picker style;
- set per-widget presentation and enabled state; and
- rearrange widgets and control split or separator boundaries.

Continue changing themes and wallpapers through Omarchy. Omarchy owns the
active theme, while Shibumi maps its colors to semantic presentation tokens
and retains its own geometry and interaction behavior.

## Understand saved state

Shibumi stores its user-facing settings in the `.shibumi` object of the
`hancore.shibumi.state` service entry in Omarchy's `shell.json` (`plugins[]`).
The file lives at `~/.config/omarchy/shell.json`. Suite ownership, revision,
hashes, and transaction recovery data live separately in the XDG state directory.

Use the Control Center for normal changes. Read [configuration](configuration.md)
before editing JSON or suite state by hand.

## Know the release boundary

Shibumi 0.3.4 is the current stable release target. It supports Omarchy
Quattro with horizontal V1 and V2 bars and a V3 side bar. "0.x" means APIs may still change between
releases, not that a release is a prerelease. Use tagged releases and the documented update
and recovery route. The 0.3.4 release pins Omarchy 4.6.3, Quickshell 0.3.2, Qt 6.12; forward
reference 470ba00c. Historical physical acceptance is single-output, not a live 4.6.3 pass.

Read [release readiness](release-readiness.md) for the current evidence and
open gates. Use [troubleshooting](development/troubleshooting.md) if the bar,
panel, or suite lifecycle enters an unexpected state.
