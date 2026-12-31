# Changelog

## [0.3.6] - 2026-12-31

Validated on Omarchy 4.6.3 (package 4.6.3-1, source v4.6.3 at 470ba00c2; source contracts and isolated fixtures); forward reference 470ba00c (v4.6.3 itself).

### Added

- Each bar version remembers its own surface. V1, V2 and V3 Light offer Opaque, Glass and Clear. V3 Paper offers Opaque and Glass. V2 Fit, Full, Dock and Notch share one choice. (cc1dcbe3)

### Performance

- Switching between bar versions took less time and used less CPU in tests against 0.3.5. (38bbecba)

### Fixed

- V3 Light: dimmed frame lights stay dimmer than bright ones, and soft ends stay visible when a ring is full. The large symbols in Light Frames reflect live readings when available. (54a398dd)
- V3 Paper: panels of other plugins follow the Border switch, and Shibumi's own panels no longer show a second outline inside. (6a23e157)
- Clear: the soft shade no longer slides across the screen when the bar moves to another edge. (b2c313db)
- Control Center: keyboard focus stays visible on selected cards and options. (2984b71b)
- Fixed width binding loops in the audio and power profile widgets. (b4c77737)

## [0.3.5] - 2026-12-29

Validated on Omarchy 4.6.3 (package 4.6.3-1, source v4.6.3 at 470ba00c2; source contracts and isolated fixtures); forward reference 470ba00c (v4.6.3 itself).

### Added

- Clear, a new bar surface for V1, V2 and V3 Light, puts signs on the wallpaper. It can switch sign colors or add a soft gradient for contrast. The bar turns solid while a special workspace is open. (f976e8b6)
- Bar Surface shows Opaque, Glass and Clear as cards (Opaque and Glass only in V3 Paper). Switches for Border, Panels and Shadow appear beside the title where available. (f976e8b6)
- V1 and V2: scroll over the workspaces to switch between them. (2cc8f5fd)

### Fixed

- With larger text, the network name no longer runs into the Wi-Fi sign in V1 and grows with the other text in V2. (989c207c)
- V3 Light: every menu sign sits in the middle of its ring and has the same color as the other signs. (26c1a669)
- V1, V2: the Shibumi menu sign is visible on light bars. (f52fa6fd)

### Documentation

- The rewritten README and shorter user guides include new screenshots and commands you can copy. (93f2624f)

## [0.3.4] - 2026-12-28

Validated on Omarchy 4.6.3 (package 4.6.3-1, source v4.6.3 at 470ba00c2; source contracts and isolated fixtures); forward reference 470ba00c (v4.6.3 itself).

### Added

- V3 Light: choose Clear or Soft for each frame edge, or apply the edge to all nine with "Use for all". Quick access can light up too. Its light stays off by default, even on upgrade. (45d7791d)
- V3 colors in one row: pick Everything, Highlights, Signs, or Frames (Thread in Paper), then one color. Theme resets Everything, Signs or Frames to their defaults. (7b0125c5)
- Pulse 2, a gap animation for V1 and V3 Light: the islands charge up in place, sparks grow from both sides of every gap, then lightning jumps across. (85cd83f1)

### Fixed

- Soft light on small round V3 Light islands stays readable. (45d7791d)
- The update panel opens on the first click when notifications, the tray or a tray app menu is open. (d9f5a951)
- Tab and Shift+Tab follow the bar’s reading order. In V1 and V2 they include updates and weather when shown and skip the wallpaper picker. (087b85e2)

## [0.3.3] - 2026-12-28

Validated on Omarchy 4.6.3 (package 4.6.3-1, source v4.6.3 at 470ba00c2; source contracts and isolated fixtures); forward reference 470ba00c (v4.6.3 itself).

### Added

- V3 Paper: Breeze swings the strips in the wind and Lantern sends a warm light down the bar. Both are off by default and pause for 30 seconds between runs. (e040cd13)
- Sign Color for V3 Light and Paper: color signs and text independently of Bar Accent; Theme keeps the current look. (8e81f669)
- V3 Light is 32 logical px wide instead of 36. (3d3dd53a)
- Edit, Restore and Lock sit beside Position & Layout on the Bars page. Locked layouts show Unlock instead of Lock and hide Restore. (d04f16f9)

### Changed

- In a test with Control Center open, checking an unchanged plugin catalog took about 80% fewer instructions on the shell’s main thread. (4ed4f596)

### Fixed

- In V1 and V2 edit mode, widgets and empty slots no longer overlap the clock. When space is short, widgets switch to icons where possible, then scale down if needed. (21ede987)
- The notification panel can read a cloned or older service’s newer history directory even when a stale JSON history file remains. (504f40fe)
- Soft V3 Light frames fade at both ends. (e7c1979e)
- In V3 Light’s Strokes view, the workspace capsule keeps its height when you open a window on an empty workspace. (9abcd975)
- A fully joined V3 Light bar has no line along the screen edge. (059ed803)
- The V2 Full edge is one device pixel thick and half as opaque. (c03cba67)
- V1 and V2 no longer flash hidden widgets after a settings change. (474407ba)

## [0.3.2] - 2026-12-27

Validated on Omarchy 4.6.3 (package 4.6.3-1, source v4.6.3 at 470ba00c2; source contracts and isolated fixtures); forward reference 470ba00c (v4.6.3 itself).

### Added

- Gap animations for V3 Light, with their own setting; off by default.
- Pulse: a light runs along the rim of an island, jumps the gap and lights up the next one.
- V3 Paper: choose Loop, Coil, Bow or Loose for the upper thread end, visible when the gap is wide enough.
- V3 Light frames with an edge setting can end softly, and the settings show the frame options as small rings.

### Changed

- On the Intel test machine at 1.6× scale, V1 gap animations used 38–60 million instructions per second above idle, down from 87–142 million. Shell graphics memory fell from 413–819 MB to 201–204 MB, in the same range as Off.
- Bolt and Bolt 2 are redrawn. Saved V1 choices for Stream, Stream 2, Surge and Surge 2 now select String, Bond, Stitch and Aurora, respectively.

### Fixed

- V1 gives newly added single-instance third-party bar widgets their own islands.
- The full V2 bar is 28 logical px high at the default size and reserves no extra strip above or below.
- V2 centers signs between the screen edge and the rim in Full, Dock and Notch.
- V3 Light keeps the dim ring when a frame is set to Off.
- A locked layout shows Locked and Unlock beside its heading. Merge all, Split all and Restore layout respect the lock wherever they appear.
- When all V3 Light islands are joined in a full-height bar, only the desktop side has a rim.

## [0.3.1] - 2026-12-27

Validated on Omarchy 4.6.2 (package 4.6.2-1, source v4.6.2 at ce72105dc; source contracts and isolated fixtures); forward reference ce72105d (v4.6.2 itself).

### Added

- `install` also updates an existing installation from the package or from GitHub, keeps your settings and switches a deactivated Shibumi bar back on without taking over an external bar.

### Changed

- After warm-up, reading the graphics card takes about a fifth of the processor time on the Intel test machine: 7 instead of 36 ms per reading.
- Install and update check the plugins in parallel: validating all 24 took 0.3 instead of 1.9 seconds on the test machine.

### Fixed

- Shibumi hides recognized copies of Omarchy widgets it replaces and restores them with the Omarchy bar. You can switch them back on under Plugins.
- Deactivating or uninstalling restores widgets next to the clock while keeping your layout edits.
- Plugins whose folder is not named after their id stay on the bar.
- The audio panel prefers short device names and uses descriptions to tell similar names apart.
- Long names in the audio, media, Bluetooth and tray panels can use a second line before being cut off.
- The scroll bar of the network list sits beside the rows, no longer on the selected one.
- V3 Paper shows a critical battery in red with glass or fixed paper colors, also in themes whose red is a grey.
- Shibumi skips live readings when a graphics card reports that it is going to sleep.

## [0.3.0] - 2026-12-26

Validated on Omarchy 4.6.2 (package 4.6.2-1, source v4.6.2 at ce72105dc; source contracts and isolated fixtures); forward reference ce72105d (v4.6.2 itself).

### Added

- V3 Light: islands of light at the screen edge whose frames show a reading, such as the active workspace, the time or the volume.
- Choose a reading where available and set how each Light frame lights up: Off, On change, Dimmed or Bright.
- A joined Light bar sits flush with the edge or floats, and its frames can take a color of your theme.
- V3 Paper: paper strips on a thread; the thread takes a color of your theme, the paper follows the theme or stays light or dark.
- Click a gap to split or join Light islands or change how Paper strips hang together; in Bars, use Merge all, Split all or Lock layout.
- Workspaces as strokes or numbers in Light, as numbers or kanji in Paper.
- Both styles follow Omarchy's glassy background when blur is available.
- Battery signs distinguish charging, mains power without charging, low and critical charge; indicators show when stay awake, Do Not Disturb, screen recording or Voxtype dictation is active.
- One hardware sign groups the available readings for memory, processor, temperature, graphics and storage in a card.
- Enabled bar plugins from other authors gather in the tray of the side bar.
- A quick panel for the most used switches opens from the side bar.
- V1: hover a gap between two islands to see scissors or a link, click to split or join.

### Fixed

- Install, update and repair work with Omarchy's new Theme submenu.
- The bar position set in Omarchy wins after a restart if it fits the active bar's orientation.
- The marked entry follows the round corners of the search list.

### Going back to 0.2.13

0.2.13 does not know V3. Switch to V1 or V2 first and keep a copy of `~/.config/omarchy/shell.json`, otherwise the V3 layout can be lost.

## [0.2.13] - 2026-12-24

Validated on Omarchy 4.6.2 (package 4.6.2-1, source v4.6.2 at ce72105dc; source contracts and isolated fixtures); forward reference ce72105d (v4.6.2 itself).

### Fixed

- Install, update and repair follow Omarchy's new Background submenu; Choose uses the configured picker, Loops and Intros stay available, and activate keeps the existing routing.
- A missing theme or background action in the Omarchy menu now triggers a warning instead of blocking picker setup.
- Holding an activation or delete key in a panel no longer repeats the action; before, a held key could repeatedly disconnect and reconnect Wi-Fi, confirm forgetting a network or forget another Bluetooth device.

## [0.2.12] - 2026-12-23

Validated on Omarchy 4.6.2 (package 4.6.2-1, source v4.6.2 at ce72105dc; source contracts and isolated fixtures); forward reference ce72105d (v4.6.2 itself).

### Added

- Updates shows linked Git themes with their folder and status, without changing them or counting them as updates.

### Fixed

- The update notice next to the clock is back on Omarchy 4.6.2; left-click to update, right-click to check again.
- The bar hides built-in groups one at a time when space runs out, and no longer flickers when another group sits beside the clock.
- The V2 bar stays still when you switch workspaces with the Rings style and the workspace list stays the same.
- The V1 workspace ring is a real circle, or follows the corners with the small radius, with even strokes and margins.
- V1 workspace numbers have even margins, and small-radius islands follow the corners of the widgets inside them.
- The bar shadow is no longer cut off below a top Dock or above a bottom bar.
- V1 bar islands stay readable with the shadow on, and Glass turns their shadow off.
- Icons are centered in the Updates buttons and the Bluetooth forget button, and the calendar arrows line up with the month.

## [0.2.11] - 2026-12-23

Validated on Omarchy 4.6.1 (package 4.6.1-1, source v4.6.1 at 9cf54d396; source contracts and isolated fixtures); forward reference 9cf54d39 (v4.6.1 itself).

The monitor choice is tested with virtual monitors only; please report problems on real multi-monitor setups, also after plugging a monitor or waking from standby.

### Added

- Glass for V1, Full, Fit, Dock and Notch and for every Shibumi panel; it needs blur enabled in Hyprland and shows the normal background without it.
- Switch between Opaque and Glass in Control Center → Bars; this sets Omarchy's own bar background, the same as `omarchy bar background opaque` or `glassy`.
- Choose which monitors show the bar in Control Center → Bars; if none of them is connected, every monitor gets a bar.
- Full, Fit and Dock share one Shadow switch, separate from V1; Glass disables the switch.

### Changed

- Frost is removed. Bars that used it now follow Omarchy's background setting; choose Glass for a translucent bar.
- A bar background already set to `glassy` in Omarchy now also applies to Shibumi, which ignored it before.

### Fixed

- Calendar and Weather open at their widgets on horizontal V2 bars, or at the clock when the widget is hidden; panel tips stay clear of rounded corners.
- Both Health previews in the Control Center show the same result as the Health page; the small card has one bar per check.
- The Brightness panel no longer leaves a line under the last button the pointer touched.

## [0.2.10] - 2026-12-22

Validated on Omarchy 4.6.1 (package 4.6.1-1, source v4.6.1 at 9cf54d396; source contracts and isolated fixtures); forward reference 9cf54d39 (v4.6.1 itself).

Tested on real hardware with an Intel GPU only. AMD and NVIDIA readings are covered by tests with simulated cards; please report wrong values with the card model.

### Added

- Audio, Network, Bluetooth, Power, Battery, Brightness, Weather, Notifications, CPU, Memory, Temperature, GPU, Storage, Updates, AI, Workspaces and the tray share one head, one text column and one set of controls.
- Media shows the cover as a record with the spectrum mirrored around it.
- GPU: detects the card maker and model and shows load, memory, fan, power and hotspot where the driver reports them; Intel cards show load and clocks.
- AI: the panel leads with the provider and its tightest limit, and Claude, Codex and Grok accounts are added, switched and removed on their own page.
- Battery: pack readings and charge limit in one table; the ring shows bolts only while charging.
- CPU shows a usage curve and per-thread bars, Memory a breakdown, Storage the used space of every mounted drive with keyboard access.
- The tray opens apps from rows, scrolls long menus and walks submenus one level at a time.
- Workspaces shows window icons and which workspaces are occupied.
- The `shibumi-shell` package can update your installation after each `omarchy update`; off by default, enable it with `shibumi-shell update-hook enable`.

### Changed

- Opening and closing all panels takes about 19 % fewer CPU instructions than in 0.2.9, measured on one test setup; hidden rings and waves stop drawing.
- The AI percentage in the bar now shows the tightest limit instead of the first one.
- Host contracts are pinned to Omarchy 4.6.1.

### Fixed

- A changing number no longer moves the other widgets in the horizontal V2 styles as long as its icon and number of digits stay the same, and widget spacing follows the visible symbols.
- The border between the bar and an open panel is one even line.
- The screenshot picker reads the output folder from Omasnap's configuration file.
- The update check of the `shibumi-shell` package asks the package repositories instead of the AUR.
- An interrupted bar switch is recovered at the next switch, and a switch keeps settings changed while it was running.
- An update that changes nothing no longer restarts the shell.
- Uninstalling no longer leaves an empty Omarchy bar, and leaves a bar from another provider untouched.
- Returning from `deactivate --keep-layout` keeps your own widget order.
- Non-ASCII text in `shell.json` stays readable after Shibumi writes the file.
- A damaged or oversized plugin manifest no longer affects the other plugins in the catalog.
- Tab moves between panels from the tray and Network panels, and Escape cancels an edit before it closes a panel.

## [0.2.9] - 2026-12-09

Validated on Omarchy 4.6.0 (package 4.6.0-1, source v4.6.0 at 1b37ae97a; source contracts and isolated fixtures); forward reference 1b37ae97 (v4.6.0 itself).

### Fixed

- Bar: the V2 bar styles keep the order of third-party widgets in the bar layout; with a widget that moves itself to the end of its section, such as Power Menu, Shibumi rewrote `shell.json` in a loop and kept the shell busy (#122, by @lucasthalesmaxi-hub).
- Screenshot picker: opens the folder Omasnap saves to: `OMASNAP_SCREENSHOT_DIR`, then `OMARCHY_SCREENSHOT_DIR`, then the Screenshots folder in Pictures; on hosts without Omasnap it keeps the Pictures folder (#123, by @ShadowFrost05).

## [0.2.8] - 2026-12-05

Validated on Omarchy 4.6.0 (package 4.6.0-1, source v4.6.0 at 1b37ae97a; source contracts and isolated fixtures); forward reference 1b37ae97 (v4.6.0 itself).

### Added

- Bar: Omarchy 4.6's panel hotkeys Super+Ctrl+1…9 open the Shibumi panels of the right bar section by their position.

### Fixed

- Codex: limits update again on Omarchy 4.6; Shibumi's Codex wrapper no longer loops against Omarchy's new account dispatcher, which left the limits stale and cost CPU on every poll.
- Lifecycle: returning to the Omarchy bar with deactivate or uninstall keeps the bar background setting; on Omarchy 4.6 an opaque bar could come back clear.
- Bar: under a fullscreen window the hidden bar no longer takes the clicks at its screen edge, which happened after the shell restarted or the bar was shown again; the bar stays clickable while a special workspace is open over the fullscreen window, as in Omarchy 4.6 (#120, by @luciano-sparti).
- Bar: the restart cover of Omarchy 4.6 waits until the Shibumi bar has drawn its first frame.
- Weather: the panel saves the country of a picked location on Omarchy 4.6, and automatic units follow the location's country before the locale, as Omarchy does.
- AI: the widget's percentage follows the fullest limit, and a model-specific limit counts only where the account has no limit of its own for the same period.
- Health: runtime findings that Quickshell logs as `File.qml[line:column]` or with `qs://` paths are assigned to their owner; Omarchy's own binding-loop messages are listed under Omarchy instead of unassigned.
- Lifecycle: install, update, repair and migration stop at once when no shell of the selected Omarchy tree is running, for example after `omarchy dev link` without a new login, instead of timing out.

### Changed

- Compatibility: host contracts are pinned to Omarchy 4.6.0 and Quickshell 0.3.2.r7.g2b4501a-15.

## [0.2.7] - 2026-11-30

Validated on Omarchy 4.5.0 (package 4.5.0-3, source v4.5.0 at ac2690cd7; source contracts and isolated fixtures); forward reference 8e209b21.

### Added

- Tray: bar widgets that Omarchy keeps in the tray drawer (for example Superwhisper) are listed under "Bar Widgets" in the Tray Apps panel and appear in the centre group while they are active.
- Bar Accent: a ninth choice "A" follows the theme accent.
- AI: the widget shows Antigravity with a heavier mark that fills like the Claude and Codex marks.

### Fixed

- Lifecycle: an update or uninstall that was interrupted after its commit no longer blocks every later command; the next mutating command finishes the cleanup, and `status` says so.
- Lifecycle: `status`, `deactivate` and `uninstall` keep working on an Omarchy build Shibumi does not support yet; install, update, repair and activate are still refused there.
- Control Center: activating Shibumi after a command-line deactivate restores the retained picker styles and bar position.
- Control Center: a failed bar switch reports at once instead of showing "queued" for two minutes.
- Network: the helper no longer fails on every poll while a bridge, bond, VLAN or modem is the primary connection.
- Panels: GPU, Temperature and Storage open cleanly on the Omarchy bar.
- Bar and radio commands: the bar switch honours `XDG_STATE_HOME`; the network and Bluetooth radio commands answer when their widget is not on the bar.

### Changed

- Installer: accepts up to 64 known predecessor states.

## [0.2.6] - 2026-11-29

Validated on Omarchy 4.5.0 (package 4.5.0-3, source v4.5.0 at ac2690cd7; source contracts and isolated fixtures); forward reference 8e209b21.

### Added

- AI: the usage panel lists the other accounts of a provider below the active one, with label, plan and limits; Shibumi does not switch accounts.
- Pickers: the theme picker and the wallpaper picker can each have their own style; Configure → Pickers has a Themes | Wallpapers switch.

### Fixed

- AI: the host's Agents commands (`omarchy-shell omarchy.agents …`, `omarchy-agent`) open the Shibumi AI panel while the Shibumi bar is active.
- Bar: tray, Update Center and system update entry show up again on newer Omarchy builds that no longer create components for unplaced bar widgets.
- GPU: readings from NVIDIA drivers that report decimal values are accepted and rounded.
- Network: Connect and Forget for saved Wi-Fi networks work again; a refused action shows a short reason.
- Network and Bluetooth: `omarchy-shell omarchy.network …` and `omarchy.bluetooth …` open and close the Shibumi panels.
- Network: a wrong-length Wi-Fi passphrase is rejected at once, a retry uses the current network, and a network that vanished while typing is reported.
- Network: the speed test reports an upload result on slow links and counts only bytes that actually left the machine.
- Audio: streams keep their friendly names, and a volume slider is no longer pulled away while you drag it.
- Bluetooth: switching a device to audio output waits until the audio sink exists.
- Pickers: switching to the Omarchy picker style while a picker is open works on the first try; thumbnail hashes are cached and a stale thumbnail lock no longer blocks a preview.

### Changed

- Catalog: the plugin catalog is polled once a minute instead of every five seconds while only the bar needs it.
- Network: traffic counters are read by a lighter helper with one D-Bus call less per tick.
- Weather: the widget waits for the stored location instead of requesting twice at start.
- Bar and notifications: smaller savings in the bar and the notification history.
- Validation: forward compatibility is pinned to Omarchy quattro 8e209b21.

## [0.2.5] - 2026-11-18

Validated on Omarchy 4.5.0 (package 4.5.0-3, source v4.5.0 at ac2690cd7; source contracts and isolated fixtures); forward reference 551dc629.

### Changed

- AI: refresh only limits for the visible provider tabs when opening the panel, without starting a discovery.
- AI: run usage collection at low priority on the last quarter of allowed CPUs, with at least two when available.

## [0.2.4] - 2026-11-14

Validated on Omarchy 4.5.0 (package 4.5.0-3, source v4.5.0 at ac2690cd7; source contracts and isolated fixtures); forward reference 551dc629.

### Fixed

- Status: promptly track recording starts and exits with either supported recorder and marker location.
- Status: follow voxtype directly when the host status helper is absent, without retrying an unavailable backend.
- Update Center: recheck package counts after package transactions without polling or reading the package log.
- AI: avoid repeating a recent discovery after a shell restart when provider enablement is unchanged.
- AI: report OpenCode prompts, sessions and the seven-day token series; prompts of subagent sessions are not counted.
- Audio: mirror a microphone mute from the volume panel to the laptop's microphone LED.
- Audio: keep the microphone level bar within the slider track.
- Control Center: pad the Health version row on the left.
- Power: show the status line below the profile buttons only for an error.

### Changed

- Audio: refresh sink availability on PulseAudio events, retaining the periodic fallback when subscription is unavailable.
- Power: refresh the active power profile on its native change signal instead of polling every five seconds.
- Validation: forward compatibility is pinned to Omarchy quattro 551dc629.

## [0.2.3] - 2026-11-11

Validated on Omarchy 4.5.0 (package 4.5.0-3, source v4.5.0 at ac2690cd7; source contracts and isolated fixtures); forward reference f428bb4f.

### Fixed

- Lifecycle: preserve the picker image style across `deactivate --keep-layout` and `activate`.
- AI: keep provider tabs in a stable order when changing the selected provider.
- AI: read OpenCode 2.x usage and count migrated messages only once, retaining legacy-store support.
- Bar: avoid an empty V2 reconcile request only when both settled State and the planned native layout already match.

### Changed

- AI: refresh existing provider tabs periodically, with bounded discovery and a full discovery fallback after a failed tab-only update.
- AI: defer automatic startup collection without forcing it, while reading existing records immediately.
- Validation: forward compatibility is pinned to Omarchy quattro f428bb4f.

### Removed

- Unused declarations across 14 plugins and two obsolete, runner-less test fixtures.

## [0.2.2] - 2026-11-09

Validated on Omarchy 4.5.0 (package 4.5.0-3, source v4.5.0 at ac2690cd7; source contracts and isolated fixtures); forward reference 8e33e723.

### Changed

- Validation: forward compatibility is pinned to Omarchy quattro 8e33e723; the historical widget-pipeline control follows Beta.13's regions.

### Fixed

- Startup (#102): probe the host IPC surface and use `reloadPlugins` when available, retaining `rescanPlugins` on older hosts so the startup prime still obtains a replacement Bar.
- Notifications: on Omarchy 4.5, Clear all hides every row of the host's history locally; ✕ hides one row; the host's history.json is not modified.
- Recovery: accept a btrfs device-number change after a reboot only when the config-directory inode is unchanged and the interrupted journal predates the current boot.
- Uninstall: refuse invalid menu-extension JSONC before starting the transaction, with the file path and guidance to fix it or move it aside and retry.
- Bar: the plugin reconcile re-arms only when a busy store deferred it; since 0.2.1 every layout transition restarted it, and an unchanged V2 layout looped endlessly.

## [0.2.1] - 2026-11-08

Validated on Omarchy 4.5.0 (package 4.5.0-3, source v4.5.0 at ac2690cd7; source contracts and isolated fixtures); forward reference 84b3f287.

### Changed

- AI: the widget shows every agent-usage provider Omarchy publishes (Fireworks, Grok and Kimi on 4.5.0) with Omarchy's own admission rules and marks; nothing is hard-wired to Claude and Codex any more.
- Quick Access: the idle button now toggles Omarchy Stay Awake, so the state survives shell reloads and reboots and is shared with the Status widget and Omarchy's own indicator; hosts without the idle service keep the session-only inhibitor. Requested by oko on Discord.

### Fixed

- Bar: a plugin or foreign widget that enters the host layout while a settings write is still pending is now placed into the V2 layout once that write settles, instead of staying missing until the next layout change.
- #88: Read the moved per-monitor workspace state file with legacy-path fallback.
- Lifecycle: after `deactivate --keep-layout`, `activate` no longer records Shibumi's own layout as the stock bar; `deactivate` strips suite widgets from the restored stock bar and falls back to Omarchy's default bar when nothing stock is left, and `uninstall` no longer leaves a Control Center entry behind, so switching back to the original Omarchy bar works again instead of failing after 60 s.
- Control Center: a native-catalog refresh scheduled right before a shell handoff no longer throws during teardown.
- Control Center: Reboot and Shutdown use Omarchy 4.5's `omarchy-system reboot|shutdown`; hosts that still ship the 4.0.6 scripts keep working.
- Workspaces: the aurora focus marker no longer settles with a visible one-pixel step on integer-scale displays.
- Display panel: the brightness bridge follows Omarchy's upcoming per-monitor panel API (forward 84b3f287) while keeping the 4.5.0 behaviour; where the upcoming panel has no display on/off switch, Shibumi shows none either.
- V1: removing an added plugin that had been dragged into a base slot no longer fails and no longer blocks every other plugin change; the slot is left empty. Reported by oko on Discord.

## [0.2.0] - 2026-11-04

### Highlights

- **First stable release.** Horizontal Top and Bottom bars on Omarchy Quattro, validated on
  Omarchy 4.0.6 / Quickshell 0.3.2 / Qt 6.12 and against the forward reference 0d8edf38.
  The release channel is stable; Beta 16.4, 16.5 and 16.5.1 installations update in place.
- **Per-monitor workspaces (#88).** When Omarchy's monitor-workspaces state file exists, the
  Workspaces widget shows and focuses the slots of its own monitor; without the file the
  behavior is unchanged.
- **Notifications on the new Omarchy engine.** The Recent list reads the host's history.json
  read-only; on Omarchy 4.0.6 nothing changes.
- **V1 "Icon only".** Every V1 widget gains a third presentation next to Default and Compact:
  symbol only, no values. The clock keeps its time, the workspace row keeps every marker, Now
  Playing shows only play/pause. Saved Compact settings are unchanged.
- **Control Center header.** The "SHIBUMI V1 ACTIVE" status is replaced by a compact readout
  of the rendered bar style and position, for example "Default · Top" or "Omarchy · Top".

### Changed

- Default-style marquee renders through a shader over a static text texture: one commit per
  scroll step and about half the process CPU while media plays, with identical pixels.
- Workspace widgets share one ink grid per module; GUI work per workspace switch drops from
  about 220–280 ms to 12–26 ms in the fixture, pixels identical.
- Memory Sweep runs are bound to the telemetry owner; an owner change ends the run and shows
  "Sweep owner changed" instead of a vanished dialog.
- Forward compatibility is pinned to Omarchy 0d8edf38 (2026-10-23).
- Three unread media properties and an obsolete test fixture were removed.

### Fixed

- Status width oscillation at fractional scales (#92, by Matthew Guzzo): in the content-sized
  Fit, Dock and Notch shells at 1.25x the status group's ink contraction fed back into its own
  position, the bar resized by 1–3 px every frame and Quickshell pinned a core. The cause was
  the shell origin being rounded to logical instead of device pixels; it is now snapped to the
  device grid, and the reservation additionally ignores an immediate return to the value it
  just left. At fractional scales Fit, Dock and Notch may sit up to one logical pixel from
  their 16.5.1 position, with their left edge on a whole device pixel.
- Switching to the stock Omarchy bar and back (Control Center → Bars, or `shibumi-suite
  deactivate` / `activate`) now keeps the Shibumi bar position and the Theme & Wallpaper
  provider: a bottom bar returns at the bottom, Tanzaku or Hearthstone is restored; while the
  stock bar is active the native picker is used.
- The low-battery pulse, the recording and voxtype indicators and the launcher hover effect no
  longer animate every display frame. They step about ten times per second along the same
  curve; on a 120 Hz display a bar with a low battery dropped from full-rate redraws (about a
  tenth of a CPU core) to ten frames per second.

### Validation

- Complete forward (0d8edf38), installed-package and source-parity (4.0.6) aggregates, the
  full Python suites and the identity, scaffold and documentation checks pass on the exact
  candidate. Default and Compact rest images are pixel-identical to the previous candidate in
  all 336 compared pairs; the 1.25x status cycle is reproduced and stopped in the fixture.

### Known limits

- Horizontal Top and Bottom bars are supported. Vertical bars are outside the 0.2.0 scope.
- Notifications: the host hands plugins only the Do-Not-Disturb switch, so Live rows are
  unavailable in the Shibumi panel. Recent comes from the host's persisted history. On
  Omarchy 4.0.6 the list, per-row removal and "Clear all" work as before; on the new
  notification engine (Omarchy 4.5 prerelease, forward pin 0d8edf38) Recent is read-only
  and those two controls are hidden because the host offers no history mutation. Clicking a
  Recent row only focuses the application. Notification focus remains limited when the
  sender provides no supported application identity.
- Omarchy 4.5 is validated against the pinned source tree 0d8edf38 and fixtures only, not
  on a live 4.5 host. Support for every 4.5 build is not implied.
- Content-sized shells (Fit, Dock, Notch): after a layout change that crosses a responsive
  threshold (for example the centre group hiding or showing its date), the shell can settle
  through a few one-device-pixel steps for well under a second. The self-induced relayout
  cycle of the status group at fractional scales is fixed (shell origin on the device grid,
  plus #92). Live acceptance of the final candidate on a fractional-scale host is pending.
- Tray-drawer entries are retained and disclosed but not rendered in Shibumi; use the stock
  Omarchy bar for their drawer presentation.
- Physical multi-output, mixed-scale, hotplug, DPMS/suspend/resume, enterprise Wi-Fi and
  Bluetooth device workflows need their own live evidence. No blanket hardware acceptance
  follows from these fixtures.
- Local whole-ink, workspace/Pacman, meter, Calendar overhang and charge-bolt raster limits
  are not declared solved by the ordinary-text baseline work.
- Bluetooth power affects all radios through the host helper and cannot clear a hardware
  block. The 20-second pending deadline does not stop the detached process or prevent later
  effects.
- The horizontal update count shares the bar-value baseline and CPU ink spacing.
  Its leading reservation grows on an output-scale grid. Status inner-spacing
  savings are returned to the group width; centered Fit preserves whole-physical-
  pixel movements relative to the previous raster phase. Complete other-widget
  rectangles are not all RGBA-identical after translation, and the restored V1
  island edges change slot backgrounds. Exact whole-bar pixel identity and
  physical acceptance are not claimed.
- Downgrade: Beta.15.4 and older cannot read V1 `order.parked`; they reset V1 order, roles
  and splits while retaining other settings and V2. `--keep-settings` does not prevent this.
  Back up the settings before a downgrade (see install.md) and restore them with a matching
  payload.
- Packaging: `shibumi-shell` is published through omarchy-pkgs (omacom/omarchy-pkgs#2119,
  2026-11-04); AUR is not the target.

## [0.1.1-beta.16.5.1] - 2026-10-23

### Fixed

- Accept Omarchy's renamed `appearance.theme` and `appearance.background` menu
  keys while retaining `style.*` support and the host's native fallback actions.
  Install, update, repair and migrate no longer reject an intact newer stock
  menu. If neither key family exists, remove stale picker routing and warn
  rather than aborting the transaction.
- Restore Reactor quote text on Qt 6.12. Arrays delivered through QML signals
  arrive as sequences rather than JavaScript Arrays; retain those quote choices
  instead of discarding them before rendering. Normalize settled Bar layout
  context at its signal boundary, preserving strict downstream validators, and
  accept Quickshell's player sequences when resolving Audio stream labels.

### Validation

- The validation host is re-pinned to Omarchy 4.0.6 / Quickshell 0.3.2 (Qt 6.12) with the native catalog reference kept at Omarchy 4.0.4; the collector warm-PSS ceiling is 768 KiB on that stack, and QML fixtures force stderr logging under Qt 6.12. The forward compatibility reference stays `246f33a2`.

## [0.1.1-beta.16.5] - 2026-10-22

### Highlights

- **Native Omarchy bar sections preserved.** All six sections, native center placement, and explicit widget moves survive bar/profile and CLI round trips; the host's fixed-edge contract is supplied. Tray-drawer entries are retained and disclosed; use the stock Omarchy bar for their drawer presentation.
- **Resilient plugin catalog.** Malformed third-party manifests no longer disable the whole catalog or all widget actions. Affected rows retain native information, failures carry diagnostics, development-directory symlinks resolve canonically, and retained layouts survive CLI round trips.
- **Lower-cost Media animation.** One bounded 40 ms step clock per surface drives marquee, Muse rotation, and pulse while preserving pause easing.
- **Cava 1.0 smoothing restored.** Widget and panel share `noise_reduction = 35`, compared on real music against the previous cava 0.10.7 setting.
- **Lifecycle and CLI diagnostics.** Picker routing recovers, uninstall reports leftovers, admission and menu-parse errors are named, shell handoffs are bounded with an owned-process fallback, and network traffic is requested only while visible.

Omarchy 4.0.5 is admitted as the stable reference; the forward compatibility reference moves to `246f33a2`. Source installation remains the supported route; OPR packaging is planned, not AUR publication.

### Validation

In 480 private renderer sessions against Beta 16.4, playing-state process CPU fell by about **19% for Default** and **51% for Full** (median of paired five-second windows, lower in every pair). The figures come from a software-rendered fixture with a synthetic spectrum, not GPU smoothness or real-cava CPU. Paused and focus behaviour are unchanged within measurement resolution. Live validation ran on Omarchy 4.0.4 / Quickshell 0.3.1 and Omarchy 4.0.6 / Quickshell 0.3.2, including the real-music smoothing comparison; the third host covered an earlier candidate only.

### Known points

- The Default-style marquee commits two frames per scroll step while text scrolls (about 250 commits for 125 steps in five seconds). There is no visible effect and the cost stays well below Beta 16.4; a layer-free marquee is planned for 0.2.0.
- Notch can still oscillate at DPR 1.6.
- Notification focus remains limited when the sender does not provide a supported application identity.
- If Memory Sweep loses its service owner, the authorization dialog may disappear without a result; avoid restarting Sweep during an owner change.
- Beta 15.4 and older cannot read V1 `order.parked` and reset V1 order, roles, and splits even with `--keep-settings`. Keep complete settings and recovery backups before downgrading.

## [0.1.1-beta.16.4] - 2026-10-14

### Highlights

- **Memory Sweep in the Memory panel.** Choose Page cache, Compact memory, or both, with one Polkit authorization. Available memory before and after the operation, cancellation, and errors appear in the panel. No swap operations or process killing; clearing caches does not guarantee a memory gain.
- **Frost for the V2 Notch shell.** Notch gains the translucent Frost surface; Full, Fit, and Dock keep their fixed shell shadow. Frost controls transparency, not compositor blur; an optional Hyprland recipe is documented without changing your compositor settings. Connected panels keep their own opacity.
- **Charging plasma from 10%.** A confined plasma core and five short sparks replace the battery ring's previous charging effect. The water animation is unchanged.
- **Reliable Rings placement.** Rings starts on the correct workspace after activation or reload, including when the target arrives after layout. Other workspace styles no longer animate an invisible Rings frame.
- **Power-profile selection stays open.** Mouse and keyboard selection update the active profile without closing or shifting the panel. Inactive labels remain readable with V2 and Catppuccin Latte.
- **Small reliability fixes.** Unavailable AI usage displays an em dash, picker actions receive closed stdin, and deferred focus callbacks safely handle a destroyed panel. The audio bar follows the default sink again if the volume-sink resolver stalls after suspend/resume (#78). During recovery, DSP chains may temporarily fall back to the default sink.
- **Smoother host-widget handoff.** Shared embedding keeps Status children loaded through bar handoff and preserves the official Audio panel instance. Existing Omarchy paths and IPC identifiers now share one contract layer, without adding backend owners or polling.

The forward compatibility reference is updated to Omarchy `4c1b4cb3`. Source installation remains the supported route; OPR packaging is planned, not AUR publication.

### Validation

In 600 private-renderer sessions against Beta 16.3, the median per-group CPU change was **−29.7% for focus**, **−11.3% for style changes**, and **+0.14% for bar changes**. Rings style changes reached stable pixels earlier in all eight measured contexts, with median reductions of 40–217 ms. Bar switching was broadly at Beta 16.3's level. These measurements describe the tested renderer scenarios, not a blanket desktop speedup.

### Known points

- Notch can still oscillate at DPR 1.6.
- Notification focus remains limited when the sender does not provide a supported application identity.
- If Memory Sweep loses its service owner, the authorization dialog may disappear without a result. An already authorized command can continue, and a replacement owner may permit another run; avoid restarting Sweep during an owner change.

## [0.1.1-beta.16.3] - 2026-10-09

### Fixed

- Workspaces: hovering a workspace no longer enlarges it. The hovered workspace now changes colour instead (the theme's `color03`; if the bar colour itself is `color03`, a lighter bar ink is used), with one uniform 120 ms transition in the default, numbers, magic, kanji, rings and aurora styles. The pacman style keeps its 16.2 behaviour.
- Network widget: in V1 the network icon now follows the bar colour like every other widget instead of fixed tones.
- Picker: the search field of the theme, wallpaper and media pickers is readable in every theme (12 px text in a visible input field; contrast 7:1 to 21:1 across the shipped themes, previously down to 1:1 on light themes).
- Picker: themes without a preview image are listed again (with a placeholder), and the list is sorted alphabetically across all theme roots like `omarchy-theme-list`.
- Status group: a pending spacing update can no longer be cleared early by a synchronous re-schedule.
- Status and centre groups: embedded widgets (update centre, tray, centre) no longer disappear after switching to the stock Omarchy bar and back (needed a reload before).
- Tests: the two reveal-budget and lazy-paint regressions from 16.2 now run in the repository test suite.
- Compatibility: the forward-compatibility baseline is pinned to Omarchy `50d687a1` (2026-10-08) with a reproducible generator script; the 4.0.4 installation pins are unchanged.

### Known issues

- Rings style: right after a bar rebuild (reload, V1/V2 switch, workspace count change) the focus ring can be drawn about 6 px off for a single frame (16 ms). It is a build-time animation ordering effect and will be fixed with the host layout redesign in 0.2.0.
- Notch bar at DPR 1.6 with the numbers or kanji style: the centre group can oscillate between two layouts for a while after a layout change. This exists since 16.1 (status spacing feedback) and is also addressed by the 0.2.0 redesign.

## [0.1.1-beta.16.2] - 2026-10-08

### Fixed

- Workspaces: the workspace animation stutters since Beta 16 (#73). Paint subtrees are now created only for the active workspace style; the focus animation renders 11–13 real frames per switch again (4–6 in 16.1), style switch cycles are 29–41 % faster and bar switch cycles 11–14 % faster on our fixture. The rest images of all styles stay identical to 16.1 at DPR 1; at DPR 1.6 only glyph rasterisation differs by at most 4/255 on text pixels, and the numbers style now sits at its geometrically correct position (up to 1 physical pixel).
- Centre group: the responsive stage (clock / clock+weather / clock+date+weather) could be decided with a stale host budget right after a bar reveal or a rebuild, briefly showing the date or hiding the weather. The decision is now deferred while the status group's spacing savings are still pending or the host budget is stale.
- Status group: the 1–2-frame undershoot of the status icons right after a bar rebuild (spacing savings applied one frame late) no longer triggers a wrong centre stage.
- Health: `shibumi-health` no longer reports plugins as "modified" because of `__pycache__`/`.pyc` files in the plugin directory (#74). The payload digest now ignores them, like the installer does.
- AI: the agents usage updater waits up to 300 s instead of 120 s for the Omarchy collectors. Large Codex session histories (tens of GB) made the Codex collector exceed 120 s, so the Codex card vanished from the AI panel after 24 h.
- Tests: the notification adapter smoke test no longer races its timer (the test that made one release job red in 16.1).
- Bar: the bar's fallback colours now reference the palette as `Commons.Color`, as Omarchy requires for Qt 6.12, where an unqualified `Color` resolves to the new QtQuick type (basecamp/omarchy #14553).
- Bar: the hidden-bar probe accepts Omarchy's upcoming `bar-hidden` toggle marker next to the current `bar-off` (basecamp/omarchy #14395).

### Known issues

- Rings style: right after a bar rebuild (reload, V1/V2 switch, workspace count change) the focus ring can be drawn about 6 px off for a single frame (16 ms); on our fixture this happened in up to every second rebuild in the standard layout and in 1 of 10 in the full layout. It is a build-time animation ordering effect and will be fixed with the host layout redesign in 0.2.0.
- Notch bar at DPR 1.6 with the numbers or kanji style: the centre group can oscillate between two layouts for a while after a layout change. This exists since 16.1 (status spacing feedback) and is also addressed by the 0.2.0 redesign.

## [0.1.1-beta.16.1] - 2026-10-04

### Fixed

- Turn Bluetooth on after an rfkill soft block, and off again, through
  Omarchy's power helper (#68). Ignore repeat clicks while a power request
  is pending instead of dispatching a reverse action.
- Raise the smaller date beside the clock again, as before Beta.16.
- Show the update count beside the update icon instead of in a badge, and remove
  the tray count badge. Both counts remain in the tooltips; vertical bars show
  the update count only there.
- Restore application icons for pinned tray apps, with a fallback when no icon is available.
- Restore the selected launcher logo, including Omarchy, Shibumi, and Dragon, without symbol remapping.
- Render the OpenCode usage mark crisply at the size of the other provider icons, so its usage fill reads clearly.

### Changed

- Admit the exact Beta.16 tag and merge checkouts as update predecessors,
  retaining strict payload and lifecycle checks.

## [0.1.1-beta.16] - 2026-10-02

### Added

- Offer horizontal and vertical battery symbols in the bar.
- Explain unavailable AI provider limits in the widget tooltip.
- Admit the exact Beta.15.4 tag, release merge, and documentation merge
  checkouts as update predecessors, retaining strict payload and lifecycle
  checks.

### Changed

- Combine CPU and GPU load in one concentric water-ring display in the CPU
  panel, with GPU information shown when available.
- Refresh the Battery and Temperature panels with water-ring displays and
  compact metrics; show a plasma effect while the battery is charging.
- Arrange Power Profile choices as native buttons with distinct active and
  hover states.
- Use Omarchy's configured bar font and shared icon size for bar symbols,
  with optically balanced LAN, palette, and power-profile symbols.
- Align ordinary bar text on a shared font-reference baseline; the smaller
  date follows the clock's baseline without changing its text size.
- Use an outline notification bell with a theme color01 dot for a positive
  count and a ring while the count is unknown or loading.
- Make update and tray badges smaller, center single digits, and let longer
  counts grow to the right.
- Use the theme's color01 for the horizontal battery's charging bolt.
- Align the horizontal V2 battery symbol to its displayed value's baseline.
- Use a consistent uppercase heading style across feature panels, leaving
  the Control Center heading unchanged.
- Use the accent color for AI model-usage bars.
- Remove the redundant LIVE marker from the Control Center's active-bar card.
- Show the output name in the desktop Brightness widget; Compact and V2 Icon
  modes show only the monitor symbol.

### Fixed

- Show the selected theme's actual colors in picker palette dots.
- Keep bar symbols and text centered without changing their layout or input
  reservations, and draw the battery tip, charge bolt, and vertical text cleanly.
- Refresh glyph outline metrics after switching from V1 to V2 without a shell
  restart, so the horizontal battery no longer sits too low.
- Make the five media transport buttons compact, with equally sized,
  centered symbols.
- Let V1 and V2 shadows fade beyond the bar edge without expanding the input
  region or reserved screen space; match the straight edge to the outline.
- Keep Power Profile labels readable during hover transitions and clear the
  hover when the pointer leaves. Profile buttons and the Brightness text-size
  control now follow the panel radius.
- Enable V1 widgets already present as ordinary layout entries. Reuse empty
  base positions whose owner is elsewhere and slots held by switched-off
  additional widgets before refusing placement. Preserve displaced fixed
  widget identities and settings, never displace active widgets, and show a
  clear capacity message when no place is free.

## [0.1.1-beta.15.4] - 2026-09-28

### Added

- Show reported AI limit windows with reset countdowns and pace, a seven-day
  token chart, and the provider's plan name when available.
- Show the CPU model and load averages when the CPU panel opens, and optional
  RAM type and speed in MT/s when the Memory panel opens.
- Add player-supported Shuffle, Repeat, and seek controls to the media panel.
- Count notifications without opening the panel, group them by app, show
  relative times, and focus an existing app window from a Recent entry.
- Admit the exact Beta.15.3 tag and merge checkout revisions as update
  predecessors while preserving strict payload and lifecycle checks.

### Changed

- Use consistent text roles in the compact AI panel.
- Arrange CPU and Memory metrics around water-filled load rings. Remove the
  CPU panel history chart while retaining the bar's history.
- Show the GPU row only after reported activity and retain it while idle;
  use "CPU · GPU" as the title only while the row is visible.
- Arrange the five media buttons in one row and make buttons in the
  redesigned panels follow the panel radius.
- Omit the notification tooltip's Live section when the host exposes no
  Live model; keep Recent counts and Do Not Disturb status.
- Show AI token counts in compact K/M/B units, matching Omarchy.
- Animate the water rings in the CPU and Memory panels while a panel is
  open.

### Fixed

- Keep the AI usage value visible when a slow provider refresh exceeds its
  time limit, and mark usage older than two refresh intervals as stale in
  the panel.
- Bind Live notification actions to the exact current row and reject stale
  clicks after replacement or reordering.
- Keep Hearthstone picker card titles sharp during transforms.
- Keep the Health page visible in the compact Control Center.

### Validation

- Pin the final 24-plugin Beta.15.4 payload and package identity without
  inventing future tag or merge revisions.
- Add a Beta.15.3 tag-checkout update arm to the isolated Quattro runtime
  fixture, retaining the existing package, fresh-install, Beta.15, and
  Beta.15.2 arms and their lifecycle checks.
- Cover the changed panels, lazy telemetry reads, notification counts and
  actions with scoped regressions. Keep restrictive-umask fixtures independent
  of the caller's umask.

## [0.1.1-beta.15.3] - 2026-09-26

### Fixed

- Admit exact Beta.15, Beta.15.1 (tagged but not released), and Beta.15.2
  checkout tag and merge revisions as update predecessors while retaining the
  existing package, payload-integrity, and transactional admission checks.
- Keep the Shibumi bar layout, including the placement of third-party widgets,
  across `uninstall --keep-settings` and a later install, and never add a
  third-party widget twice when importing or restoring the stock bar.
- Treat plugin helper scripts as executable whenever their owner may execute
  them, so source checkouts cloned with a restrictive `umask` keep a stable
  payload identity and can be updated.
- Avoid a Network widget error in the shell log when the shell stops with the
  Network panel open, for example during uninstall.

### Validation

- Pin the separate Omarchy 4.0.4 package and source baselines for the candidate
  host gates; retain historical 4.0.3 evidence. Isolate workspace fixture
  configuration so a local font preference does not alter test geometry.

## [0.1.1-beta.15.2] - 2026-09-21

### Changed

- Increased each release-evidence gate's process-group timeout from 15 to 30
  minutes while retaining the existing fail-closed evidence controls.

### Fixed

- Made the Quattro source-update and fresh-install arms read the candidate
  version from `VERSION` instead of retaining a stale Beta.15 expectation.

## [0.1.1-beta.15.1] - 2026-09-21

### Fixed

- Health recognizes detached checkouts at exact release tags and reports
  their clean or dirty status without requiring a branch upstream.

## [0.1.1-beta.15] - 2026-09-20

### Added

- Added a positional V1 split between G8 and the optional second center slot;
  Edit slots, Split all, and Merge all use the existing split interaction.
- Added explicit plugin-capacity feedback when an installed widget cannot yet
  be placed in the active layout.

### Changed

- Health now reads the exact selected Quickshell instance log through a bounded,
  no-follow file path. The Control Center headline and panel list only findings
  attributed to Shibumi; CLI and JSON reports retain the complete owner-labelled
  result.
- The Control Center acquires plugin-catalog data only when needed and constructs
  the widget palette only while it is open.
- The V2 editor description now states that edit mode supports slots, dividers,
  and drag.
- Kept the horizontal bar window edge-local and bar-height in every presentation
  and in edit mode without changing its exclusive zone. Dimming and outside-click
  dismissal now use a dedicated output-local edit backdrop; drag geometry is
  translated once into output coordinates and cancels if output geometry changes.
- Removed the former WidgetSlot measurement and geometry-repair layer so hosted
  panel providers retain ownership of content height and card placement. Bounded
  surface discovery, shared chrome bindings, and the V2 connector remain.

### Fixed

- Kept the V1 editing frame, including its border stroke, within the bar-high
  window at both top and bottom.
- Restored the stock predecessor instead of recording Shibumi as its own
  predecessor when adopting an orphaned Shibumi selection, while preserving
  settings and post-stop ownership changes.
- Bound published Beta.14.1 package fixtures to the published payload, covered
  source-checkout updates, isolated fixture runtime state, and rejected unknown
  payload drift during update and repair.
- Kept Control Center page restoration on the current output-local owner across
  presentation rebuilds, stopped redundant registry reads, and retained Quick
  controls while switching presentations.
- Allowed neutrally configured optional Shibumi widgets to be re-enabled in V1.
- Guarded the Network traffic consumer when its service disappears and routed
  Notifications, Do Not Disturb, and Idle through the scoped suite host facade.
- Restored the embedded system-update widget on scoped hosts.
- Removed uninstalled third-party widgets from saved and lifecycle-written
  layouts while preserving enabled, installed third-party bar widgets already
  present in the current layout, including their layout settings, when switching
  profiles.
- Preserved placeable widgets during partial background reconciliation, kept
  widgets in in-flight transitions out of the extra deck, and placed V2 plugin
  groups into available fallback regions when their preferred region is full.
- Prevented a moved single-instance widget from loading in its new slot before
  the previous owner is destroyed.
- Restored Recent notification history on hosts that expose DND and host-owned
  history but no popup model. The unavailable Live tab stays hidden, and Recent
  supports per-entry dismissal and clear-history through validated host history
  filenames.
- Detached host-registered widgets before loader teardown and restored each bar
  reference only for its admitted submission, so hosted widgets no longer call
  functions on a bar whose loader context is gone. Network reads one service
  snapshot per derived binding, and Status detaches click-registered children
  without unregistering against a bar that is tearing down.

### Notes

- Basecamp refresh is unavailable under Shibumi on the pinned Omarchy 4.0.3
  host: the plugin has no widget-local service fallback, and the host does not
  expose its shared service to replacement bars.
- In edit mode, empty V1 slots are interactive; click the desktop or press
  Escape to leave edit mode.

- Quickshell can log `Failed to register with host portal … Connection already
  associated with an application ID` once per shell start. The message appears
  with and without Shibumi installed; Health does not list it, while
  `shibumi-health` retains its owner-labelled record.
- On the pinned Omarchy 4.0.3 host, unused `omarchy.bar` handler warnings can
  already be present while Shibumi is active. They remain separate host-warning
  evidence, are not attributed as fixed by the hosted-widget teardown changes,
  and are not a general allowance for duplicate IPC ownership.
- Older Shibumi readers ignore `splits.center` and can drop it when rewriting
  layout state; current readers migrate a missing field to disabled without a
  settings-schema version bump.

## [0.1.1-beta.14.1] - 2026-09-16

Same product behavior as Beta.14; only version constants changed in the
product payload.

### Changed

- Runtime release gate installs the Beta.13 package as predecessor (Step-5
  predates Omarchy 4.0.3) and adds a fresh-install arm on an empty host
- Contract: Beta.14 source revisions admitted as `source-beta.14`;
  `public-beta.14.1` is the package identity

### Release history

- v0.1.1-beta.14 was tagged but never published: its release-validation gate
  failed on the obsolete Step-5 predecessor fixture, not on the product

### Known limits

- Step-5 checkouts cannot be updated in place on Omarchy 4.0.3; run
  `uninstall --keep-settings` from the Step-5 checkout, then install from the tag
- Source checkouts outside the admitted revisions require the same sequence
  from their exact checkout (#56, supervised; general recovery is Beta.15)
- `QQmlVMEMetaObject` invalid-context warnings on output loss/return (8) and
  third-party plugin removal (349); no functional impact observed, unattributed
- G3 status-composite children do not restore after output return
  (separate finding)
- #54 pending reporter confirmation; evidence is one DP-1 hot-unplug cycle
  on pre-final `4d9744c`
- AUR publication deferred

## [0.1.1-beta.14] - 2026-09-16

### Added

- Added a passive owner-local presentation library for shared Shibumi surfaces,
  replacing per-plugin copies without adding a runtime owner or process
- Added bounded widget-pipeline census and warning evidence that observes Loader
  provenance without triggering recovery

### Changed

- Kept the Native Catalog warm-PSS ceiling at 512 KiB while recording three
  cold reconstruction cycles separately, baselining after them, and checking
  exactly three warm cycles; exact Beta.13 and the candidate pass, while the
  synthetic 2 MiB-per-cycle retention mutant still fails
- Removed unused root/shared compatibility copies and retired synchronization
  scripts while retaining the 24-plugin, 18-owner, one-process architecture
- Updated the primary installed-package and source-parity contracts to Omarchy
  4.0.3, retaining 4.0.2 as an explicit optional compatibility baseline
- Restored top-level widgets after hard monitor output loss without an
  additional recovery rescan; verified on pre-final candidate `4d9744c` by one
  physical DisplayPort hot-unplug cycle on single-output DP-1 (all 16 slots
  restored). The embedded G3 status composite did not restore its children and
  is tracked separately. Reporter confirmation pending (#54).

### Fixed

- Bound Beta.14 package admission to the contract's exact plugin and payload
  digests, rejecting mutated and unknown package identities
- Disabled Git replacement-object resolution in release-evidence gate
  environments
- Decoupled Network telemetry projection and demand from derived connection
  state, eliminating the `telemetryProjection` and `kind` binding loops
- Guarded hosted-widget popout release during live teardown, preventing the
  three-output `releasePopout` warning reported in #51
- Admitted the exact published Beta.13 source and package identities and made
  unsupported status diagnostics read-only and redaction-safe, addressing #53
- Restored Quick Access picker presentation and output ownership when the
  service has a scoped host rather than a direct Bar reference
- Preserved normalized AI usage shape and freshness through empty, malformed,
  stale, and restored provider data

### Validation

- The native three-cycle output-return comparison measured one startup prime
  and no later rescan for the candidate; the Beta.13 control required three
  explicit recovery rescans, four rescans total including its startup prime
- The maintained Native Catalog 3+3 gate measured 0 KiB warm growth for exact
  Beta.13 and the candidate in its first accepted run; the 512 KiB assertion is
  unchanged
- During a 30-minute live single-output DP-1 window on the exact final
  candidate, the maintainer exercised Wi-Fi off/on, every V1/V2 form, five G4
  toggles, workspace style, lock/unlock, and third-party removal with no binding
  loop or `TypeError` in the baseline-scoped log diff

### Known limits

- Unattributed `QQmlVMEMetaObject` invalid-context warnings appear during output
  loss/return (8) and live third-party plugin removal (349); no functional
  impact observed, root cause not yet attributed
- Source checkouts installed between tagged releases must be uninstalled with
  `--keep-settings` from their exact commit before installing a newer checkout
- Local and Machine 2 package installation, physical monitor-power acceptance,
  coredump checks, and reporter confirmation for #54 remain separate gates
- The tcmalloc allocation diagnostic was aborted without a product finding;
  general responsiveness attribution remains paused
- Physical multi-output acceptance and AUR publication remain deferred

## [0.1.1-beta.13] - 2026-09-12

### Fixed

- Kept the admitted `shell.json` rollback snapshot bound through transaction end
  to a no-follow regular-file file descriptor (FD)
- Checked the snapshot name, held object, size, and digest before restore,
  rejecting replacement and in-place mutation, including inode reuse
- Added regressions for descriptor cleanup, drained-baseline rebinding, and
  crash-simulation recovery paths

## 0.1.1-beta.12: Step 5 release line and Bluetooth identity fix

Local release candidate; publication remains gated on fresh physical acceptance.

### Added

- Added an optional second V1 center slot through the existing edit-mode `+`,
  preserving saved one-slot layouts until explicitly extended
- Included the completed Step 5 native Network payload on a release line based
  directly on the Step 5 tip
- Added exact Omarchy 4.0.2 installed-package and source-parity contracts
- Added pre-mutation lifecycle admission for exact Beta.11, Step-5-tip, and
  current-release identities, with complete journal inventory before recovery

### Changed

- Bluetooth panels now receive detached primitive device records and consume
  typed action results through explicit `.ok` checks
- Bluetooth mutations resolve the current device and adapter incarnation and
  dispatch exactly one retained Omarchy helper action
- Release publication now uses exact-commit archives, a draft upload, and
  remote asset digest verification before publication

### Fixed

- Included regional extras and center siblings in existing responsive budgets
- Made new V1 family replacements slot-neutral without relocating existing providers
- Followed host-selected enabled clones for widget admission, components and
  metadata, preserving active clone identity and entry settings
- Refused ambiguous base-slot provider removal unchanged; move the provider
  back to an extra before removal. Control Center uninstall preflights this case
- Corrected drag-ghost capture/window lookup, image lifetime, stale callbacks,
  and duplicated Bottom positioning; physical revalidation remains required
- Rejected stale, malformed, ambiguous, or replacement Bluetooth identities
  without dispatching a device mutation
- Rejected Step-6 Power-registration state and unknown journal schemas before
  recovery or any other lifecycle mutation
- Prevented managed install and migration from stopping Quickshell while an
  asynchronous plugin rescan is still incubating QML objects

### Known limits

- Existing Step-6 development installations need a separate reviewed rollback;
  the normal Beta.12 updater intentionally refuses them
- The retained Omarchy Bluetooth and audio-route helpers remain explicit
  compatibility dependencies
- Fresh physical Network and Bluetooth acceptance is required before publication

## 0.1.1-beta.11: Native Audio and Bluetooth cutover

Public beta candidate for 2026-08-23.

### Added

- Completed the Step 2 compact production-boundary transition and Step 3 Bluetooth audio-route seam
- Activated native PipeWire Audio and BlueZ/Bluetooth owners without duplicating backend ownership
- Added primitive Audio panel snapshots, stable IDs, typed action results, and live app-stream controls
- Added local physical acceptance for Audio and a Jabra Evolve2 55 Bluetooth output

### Changed

- Kept the 24-plugin contract and one production Quickshell process
- Coalesced mouse-wheel volume bursts and retained the effective audio sink during asynchronous refresh
- Aligned output, microphone, and app percentage typography and right-aligned the output value

### Fixed

- Prevented stale resolver updates from redirecting volume mutations to the default sink
- Preserved last-known output volume/mute state across temporary sink loss and reconnects
- Completed Bluetooth remove, fresh-pair, reconnect, route, and restore validation

### Known limits

- Physical second-display, mixed-scale/hotplug, and enterprise-Wi-Fi acceptance remain stable-release gates
- Machine2 validation is intentionally out of scope for this public beta
- AUR publication remains unavailable until the package name can be registered

## 0.1.1-beta.9: Host-owned Notifications compatibility

Release candidate for 2026-08-20.

### Added

- Added a narrow Omarchy Notifications adapter supporting current and legacy host model contracts
- Added explicit `Recent` and `Live` notification tabs with host-owned history replay
- Added DND, dismiss, clear, stale-replay, host-replacement, and unavailable-state coverage

### Changed

- Kept Omarchy as the sole Notifications owner; Shibumi exposes only primitive rows and typed actions
- Added `color04` highlighting for Recent and `color03` highlighting for Live
- Preserved Clear all and per-notification dismiss actions on both tabs

### Fixed

- Restored Shibumi notification presentation for Omarchy's current `popupModel` contract
- Preserved late live notifications during history replay and filtered stale replay results after Clear all
- Confirmed real Vesktop notifications arrive through the host service and appear in host history

### Known limits

- Physical multi-output, mixed-scale, hardware, final Machine 2 UI, and full visual-freeze acceptance remain explicit release gates
- The compatibility baseline is pinned to official Omarchy `4.0.0-1` (`v4.0.0`)
- AUR publication remains unavailable until the package name can be registered

This changelog records user-visible Shibumi changes.

## 0.1.1-beta.8: Layout protection and update hardening

Release candidate for 2026-08-13.

### Added

- Added independent, opt-in V1 and V2 layout locks with each generation's edit mode retained as a temporary override
- Added V1/V2 widget appearance controls, reset actions, and clearer cross-section transfer controls
- Added Omarchy Agents usage support and third-party plugin update visibility

### Changed

- Compacted each Bars layout section into a no-scroll Edit, Lock, and Restore row with matching V1/V2 headings and a visible lock toggle
- Refined telemetry units, widget spacing, theme-update actions, and plugin-update labels and review status
- Scoped OpenCode usage to the current day while retaining ready Agents providers without current usage

### Fixed

- Kept Shibumi bars opaque without changing or materializing Omarchy's `bar.transparent` preference
- Drained the managed Quickshell process before payload swaps and blocked updates while the session lock is active
- Enforced exclusive bar-widget ownership and hardened group teardown across output lifecycle changes
- Restored the Omarchy plugin diff pager and kept update panels from covering launched review or updater actions
- Selected the current `omarchy.agents` replacement when legacy model-usage providers are absent, while retaining the complete legacy contract on older hosts
- Kept Network speed tests entirely inline by running `omarchy-network-speedtest` from Shibumi without loading Omarchy's standalone speed-test panel

### Known limits

- Physical mixed-scale multi-monitor, enterprise Wi-Fi, remaining device-backed Bluetooth, clean-chroot packaging, and safe nested-compositor lifecycle acceptance remain external stable gates
- AUR publication remains unavailable until the package name can be registered

## 0.1.1-beta.7: Network label stability

Release candidate for 2026-08-07.

### Fixed

- Measured bounded Network labels independently from their rendered width, preventing V2 Wi-Fi and shared text-mode binding loops
- Covered Wi-Fi transitions across V1 and V2 full, icon, and text modes, including long bounded labels

### Known limits

- Physical mixed-scale multi-monitor, enterprise Wi-Fi, remaining device-backed Bluetooth, clean-chroot packaging, and safe nested-compositor lifecycle acceptance remain external stable gates
- AUR publication remains unavailable until the package name can be registered

## 0.1.1-beta.6: Stable-readiness lifecycle hardening

Release candidate for 2026-08-07.

### Changed

- Classified stable GitHub releases independently from prereleases with validated SemVer handling
- Restored the exact saved Omarchy layout when first returning from Shibumi
- Made unavailable Quickshell logs an explicit Health warning instead of a false clean result
- Corrected current installation and architecture documentation to the 24-plugin contract

### Fixed

- Published suite and continuity-manager recovery transactions only after complete durable preparation
- Serialized continuity recovery with active bar-switch workers
- Persisted journals, staged payloads, namespace renames, configuration, install state, backup archives, and cleanup in crash-safe order
- Rejected malformed, incomplete, or symlinked recovery state before changing live files or stopping the shell
- Made interrupted transaction preparation, archive copying, and cleanup automatically resumable
- Waited for an authoritative stock-shell ping and isolated lifecycle-evidence restarts and compositor probes from the production session
- Prevented hidden official Audio and Network keyboard panels from flashing stock Omarchy UI before Shibumi compatibility redirects settle

### Known limits

- Physical mixed-scale multi-monitor, enterprise Wi-Fi, remaining device-backed Bluetooth, clean-chroot packaging, and safe nested-compositor lifecycle acceptance remain external stable gates
- AUR publication remains unavailable until the package name can be registered

## 0.1.1-beta.5: Contract and recovery hardening

Release candidate for 2026-08-07.

### Changed

- Made Omarchy and predecessor baseline identity checks deterministic across C and UTF-8 locales
- Bound release promotion to revision-specific lifecycle, host, and checksummed command evidence
- Kept third-party plugin updates behind Omarchy's authoritative changed-code review prompt

### Fixed

- Retained transaction journals and snapshots when rollback itself fails, allowing later recovery
- Excluded generated Python caches consistently from source staging, payload hashing, and provenance
- Reported retired plugin state without crashing `shibumi-shell status`
- Restarted the shell at the managed repair ownership boundary instead of hot-reloading a replaced bar provider
- Kept popout and connected-panel ownership independent across physical outputs
- Preserved declarative bar visibility after layer-window recovery
- Restored Calendar and Power compatibility routing for the installed Omarchy shortcuts
- Restored the process-wide Audio IPC owner and deliberate Network IPC presentation redirects

### Known limits

- Physical mixed-scale multi-monitor, enterprise Wi-Fi, and remaining device-backed Bluetooth acceptance stay explicit external gates
- AUR publication remains unavailable until the package name can be registered

## 0.1.1-beta.4: Shell and lifecycle stabilization

Release candidate for 2026-08-04.

### Added

- Added the Pacman workspace presentation with V1 and V2 animation support
- Added bounded Carousel picker previews and expanded GPU device diagnostics
- Added storage selection, telemetry, health details, and theme-aware panel controls

### Changed

- Reworked the audio panel with matching mixer controls, native device labels, grouped profiles, and uninterrupted output switching
- Removed unreliable GPU process telemetry while retaining device, driver, utilization, temperature, and memory data
- Refined the Control Center return surface for the stock Omarchy bar
- Aligned Storage controls and active states with the shared panel control system

### Fixed

- Prevented stock Omarchy widgets from contaminating Shibumi layouts during activation
- Prevented the continuity manager from overwriting a trusted Shibumi profile with a mixed stock layout
- Kept the Control Center alive while widgets change between active and inactive states
- Restored V1 widget panel interaction, network rendering, and variant switching stability
- Normalized AI usage percentages before applying usage-fill thresholds
- Kept audio labels, mixer levels, profile grouping, and volume spacing stable
- Restored workspace visibility beyond the persistent range and corrected marker scaling
- Prevented the Update Center open state from freezing

### Known limits

- AUR registration remains unavailable, so `shibumi-shell` cannot be published there yet
- Physical multi-monitor, enterprise Wi-Fi, and the remaining Bluetooth workflows still block a stable release

## 0.1.1-beta.3: Arch package candidate

Released 2026-08-03.

### Added

- Immutable Arch package payload under `/usr/share/shibumi-shell` and stable
  `/usr/bin/shibumi-shell` lifecycle command
- Explicit Omarchy Quattro host-contract preflight before user-state mutation
- Package-aware Health reporting for Pacman, staged payload, and manual AUR
  update checks
- Reproducible release archive, local `makepkg` rehearsal, dependency contract,
  and SHA-pinned GitHub release gate
- Transactional source-checkout to package migration and an explicit
  `--allow-downgrade` package rollback path
- Shibumi-specific host compatibility record for the validated Omarchy and
  Quickshell builds

### Changed

- All 24 plugin manifests and the suite contract now share the beta version
- Retired the Shibumi-owned application menu and its obsolete configuration;
  Omarchy is now the sole application-menu owner, while existing G1 logo
  choices migrate to the dedicated launcher setting
- Use Quattro's full shell restart for install, migration, activation,
  deactivation, and uninstall instead of hot-swapping bar owners through
  `reloadConfig`
- Drain the previous Quickshell instance before publishing a new bar-owner
  configuration, including rollback and interrupted-transaction recovery
- Record the pre-Shibumi bar and restore its complete layout on deactivate or
  uninstall; older install states fall back to Quattro's stock bar definition
- Package transactions install no hooks and never mutate a user's Omarchy
  configuration; setup, update, repair, and removal remain explicit user
  lifecycle operations

### Fixed

- Removed the Update Center panel-state binding loop
- Kept video and screenshot thumbnails stable while previews finish loading
- Restored outside-click dismissal across all picker modes
- Added mouse-wheel navigation to themes, wallpapers, screenshots, and videos
- Restored widget loading for hosts that use the registry fallback
- Made release-archive checksums independent of the Python host's Gzip OS
  header
- Clarified that source installation remains transitional until AUR publication

### Known limits

- AUR registration is currently unavailable, so `shibumi-shell` cannot be
  published there yet
- The candidate package still requires complete validation-system install, upgrade,
  rollback, uninstall, and bar-switch acceptance before publication

## 0.1.1-beta.2: Unpublished release candidate

Tagged 2026-08-03, but not published. Its release gate exposed a
Python-version-dependent Gzip header; `0.1.1-beta.3` supersedes it.

## 0.1.0: Private alpha

Released 2026-07-29.

### Added

- 25 native Omarchy Quattro plugins with one selectable Shibumi bar
- V1 and V2 bar layouts, colors, widget modes, panels, pickers, and workspace styles
- Transactional install, migration, activation, update, rollback, and uninstall
- Per-bar layout continuity between Shibumi and Omarchy
- CPU package, hottest-core, GPU, NVMe, and memory temperature selection
- Machine-readable V1, standalone V2, and embedded V2 evidence inventories
- GitHub issue templates for bugs, features, and third-party host compatibility

### Fixed

- Restored the return path from Omarchy to Shibumi in the Control Center
- Detected `/usr/share/omarchy` when `OMARCHY_PATH` is absent
- Adopted markerless suite-owned alpha plugins during a safe update
- Rejected missing production panel types in the center runtime smoke
- Included Frame and Aurora streak in the workspace-style contract
- Waited for every workspace-style control before marking Appearance ready
- Aligned the Bluetooth panel controls with Quattro and suppressed unreliable
  phone battery percentages
- Closed active panels before idle and screensaver bar pre-hide to prevent
  detached or shifted popouts
- Kept the horizontal bar host edge-local while moving edit dismissal and drag
  feedback into dedicated per-output overlays
- Rendered V2 connected bar cutouts as true negative space and applied one
  native-shaped hosted panel connector to compatible Quattro and third-party
  widgets
- Opened the direct Git installer from **Add plugin**, gated confirmation on a
  valid repository URL, and reported installed plugins by provider family
- Reorganized user, architecture, plugin, development, release, and screenshot
  documentation

### Known limits

- The repository remains private
- Physical multi-monitor, enterprise Wi-Fi, and Bluetooth-device gates remain open
- Shibumi source updates require a trusted checkout and `shibumi-suite update`

[0.1.1-beta.14]: https://github.com/HANCORE-linux/Shibumi-Shell/compare/v0.1.1-beta.13...v0.1.1-beta.14
[0.1.1-beta.13]: https://github.com/HANCORE-linux/Shibumi-Shell/compare/v0.1.1-beta.12...v0.1.1-beta.13
