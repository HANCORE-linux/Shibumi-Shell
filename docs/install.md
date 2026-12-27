# Install and update

Status: user reference

Shibumi installs 24 independent plugin roots into Omarchy's normal plugin
directory. The repository root is a suite source, not a single installable
Omarchy plugin.

`0.3.1` is the current stable release target. See the
[release notes](../.github/release-notes/v0.3.1.md) for changes.
Install from the release tag using the source workflow below.
Do not install or update from `main`.

## Requirements

- Omarchy Quattro; other Omarchy generations are not supported
- For a source installation, the Pacman line below installs the Material Symbols
  icon font (`ttf-material-symbols-variable`). Omarchy supplies the other runtime
  dependencies. The suite itself never calls Pacman.
- The source workflow also needs Git, HTTPS access to the repository,
  and a trusted local checkout

The pinned host is Omarchy 4.6.3. The exact Omarchy and Quickshell packages are recorded in the
[Shibumi host compatibility record](architecture/quattro-compatibility.md).

Notification history follows the host's on-disk layout. On Omarchy 4.0.6 the Recent list
keeps per-row removal and "Clear all". On Omarchy 4.5.0, Clear all hides every row of
the host's history locally; ✕ hides one row; the host's history.json is not modified.
Live rows remain unavailable through the host proxy on both.

## Install from the Omarchy package

`shibumi-shell` is available from the Omarchy package repository since 0.2.0 and is on the `stable` channel (first on `edge`, 2026-11-04).

```bash
omarchy pkg add shibumi-shell
shibumi-shell install --yes
```

The package brings the dependencies; the second line stages the plugins into your
shell as your user. `shibumi-shell install --dry-run` prints every target
without changing anything. Existing source installations switch as described
in [Move from a checkout to the package](#move-from-a-checkout-to-the-package).
Package installations update with `omarchy update` followed by
`shibumi-shell update --yes` (see [Update](#update)).

## Install from source

For an intentional non-interactive installation:

```bash
sudo pacman -S --needed ttf-material-symbols-variable
git clone -b v0.3.1 https://github.com/HANCORE-linux/Shibumi-Shell.git ~/Shibumi-Shell
~/Shibumi-Shell/scripts/shibumi-suite install --yes
```

`install` also updates an existing package or source installation, keeps your settings, and reactivates a deactivated Shibumi bar.
Recognized copies of Omarchy widgets that Shibumi replaces are hidden while Shibumi is active and return with the Omarchy bar.

Do not install or update from `main`. If you previously installed from `main`, run `./scripts/shibumi-suite uninstall --keep-settings --yes` from that exact checkout before switching to a tag.

Only the icon font installation needs `sudo`. Run the remaining commands as
your desktop user. The suite never lets a package hook modify the home directory.

To inspect the transaction before installing:

```bash
sudo pacman -S --needed ttf-material-symbols-variable
git clone -b v0.3.1 https://github.com/HANCORE-linux/Shibumi-Shell.git ~/Shibumi-Shell
~/Shibumi-Shell/scripts/shibumi-suite install --dry-run
~/Shibumi-Shell/scripts/shibumi-suite install
```

The dry run validates the suite and prints every target without changing the
system. Run a real transaction only from an active, unlocked Omarchy desktop.
A fresh install is not a recovery launcher for an absent shell; use
`omarchy restart shell` first so the lock state can be verified fail closed.
The real transaction:

1. validates all plugin manifests with Omarchy;
2. rejects unsafe or foreign replacement targets;
3. stages and hashes the complete payload;
4. snapshots the affected plugins and `shell.json`;
5. verifies that the session is unlocked;
6. for managed activation, drains the production shell before publishing any
   plugin root, writes the new config, and performs one full restart;
7. for external-layout installation, publishes the roots and uses a live
   registry rescan and config reload without changing the active bar owner;
8. verifies the running payload and restores the previous state if a gate
   fails.

Shibumi's lifecycle does not edit files below `~/.config/hypr/` and does not
change Hyprland window borders, inner gaps, or outer gaps. Such changes are not
an expected effect of installing, updating, activating, deactivating, or
uninstalling Shibumi. Keep a separately run `omarchy update` distinct when
diagnosing an installation: Omarchy owns its own Hyprland defaults and config
migrations, while Shibumi only owns its plugin payload, `shell.json`, menu
routing, and Shibumi state.

Pass `--yes` only when you intentionally want to skip the confirmation prompt.
Do not run `omarchy plugin add` against the repository root. Quattro installs
one root manifest at a time, while Shibumi is a managed suite.

### Keep the current bar

Install the complete suite without replacing the active bar or its widget
layout:

```bash
./scripts/shibumi-suite install --no-activate --keep-layout --yes
```

The two flags form one safety policy and must be used together. The adapter
stages all 24 roots, enables required Shibumi services, records external layout
ownership, and verifies the running payload through the bar-independent state
service. It does not install individual plugin roots.

Add Shibumi widgets with Omarchy Settings or the active bar's supported widget
manager. See [cross-bar plugin compatibility](plugin-compatibility.md).

## Migrate a managed QS Rise installation

Use migration only when the predecessor was installed by its suite adapter:

```bash
./scripts/shibumi-suite migrate --dry-run
./scripts/shibumi-suite migrate
```

Migration preserves unrelated `shell.json` data, bar position, layout order,
widget options, and Shibumi-compatible settings. It refuses unmanaged legacy
directories, invalid state, and unfinished predecessor transactions.

## Update

Run `shibumi-shell update` and `shibumi-shell uninstall` (or their source equivalents)
from a terminal inside the Hyprland session. Plain SSH cannot reach the compositor
for the shell restart; it can hang and leave an interrupted transaction, recovered
by the next run from a session terminal.

For a package installation, update the system package through Omarchy and then
stage the new immutable payload into the current user's shell:

```bash
omarchy update
shibumi-shell update --dry-run
shibumi-shell update --yes
```

Pacman updating `/usr/share/shibumi-shell` does not silently change a running
desktop. The explicit update validates, stages, reloads, and verifies all 24
plugins as one transaction.

Package installations can opt into automatic per-user staging after `omarchy update`:

```bash
shibumi-shell update-hook enable
shibumi-shell update-hook status
shibumi-shell update-hook disable
```

This is off by default and requires both a package payload and a package-origin
installation. The hook runs `shibumi-shell update --yes --hook` after Omarchy's
update completes; it does not install packages. An unchanged payload is a no-op.
When the hook applies a new package, the shell restarts once, as with the manual command; a deactivated install is skipped.
If the desktop is locked or its lock status cannot be reached (for example over
SSH), it leaves the staged plugins untouched and asks you to run
`shibumi-shell update --yes` from the unlocked desktop session. Other update
errors remain errors. Enabling or disabling the hook does not restart the shell
or change its configuration. Uninstall removes Shibumi's marked hook;
deactivation leaves it in place. A foreign file at the hook path is never replaced
or removed.

### GitHub update

Use these commands to update an existing package or supported source installation
to 0.3.1. If `~/Shibumi-Shell` already exists, make sure it is a trusted checkout.

```sh
[ -d ~/Shibumi-Shell ] || git clone https://github.com/HANCORE-linux/Shibumi-Shell.git ~/Shibumi-Shell
git -C ~/Shibumi-Shell fetch origin tag v0.3.1
git -C ~/Shibumi-Shell checkout v0.3.1
~/Shibumi-Shell/scripts/shibumi-suite update --yes
```

To preview the update, replace `--yes` with `--dry-run` in the last line; after
updating, run `~/Shibumi-Shell/scripts/shibumi-suite status` to verify it.

The most recent published predecessor is 0.3.0: tag `dbf30d2c` and the main
integration merge `0f2f25b9` (#132) carry the same released payload; its
package identity is admitted too. Older
supported identities, including Beta.16.4 and Beta.16.5, remain in the
[lifecycle predecessor contract](../contracts/lifecycle-predecessors-v1.json).
Do not treat this list as a version range.

An update requires a suite-managed Shibumi installation. It stages all 24
current plugin roots as one transaction and verifies that the shell executes
the accepted payload rather than a stale QML cache. For the managed Shibumi
bar, the updater drains the shell before publishing live plugin roots, then
starts it once; this prevents a plugin hot reload from overlapping IPC teardown.
Hidden staging directories
do not trigger Quattro's live plugin watcher. Immediately before replacing the
live roots, the updater requires an authoritative lock status with `locked`,
`requested`, `pending`, `sessionLocked`, and `secure` all explicitly false. An
active, incomplete, malformed, or unavailable lock status aborts the update,
discards staging, and leaves the live plugins unchanged; unlock the active
session and retry. For an external-bar installation, update preserves the
active bar and layout.

The lifecycle inventories every existing journal before recovery and admits only
exact revision, plugin-digest, payload-digest, activation, marker, and journal
identities declared by the lifecycle predecessor contract. A shared version
string is not sufficient. Step-6 Power registration or journal metadata, mixed
live markers, multiple public journals, and unknown states fail closed before
recovery or mutation. One fully admitted interrupted journal may be recovered
before the lifecycle checks live payload identity again.

Exact supported identities are declared in
[`lifecycle-predecessors-v1.json`](../contracts/lifecycle-predecessors-v1.json);
a version range or arbitrary development checkout is not an admission rule.
Tag `v0.1.1-beta.14` was never published and is not a supported predecessor.
For a source checkout outside the admitted identities, follow
[supervised recovery](#supervised-recovery). Do not bypass admission by manually
deleting lifecycle state, journals, markers, or plugin directories.

### Move from a checkout to the package

Install the package without uninstalling the existing suite, then run:

```bash
shibumi-shell update --dry-run
shibumi-shell update --yes
shibumi-shell status
```

The transaction adopts the package payload, preserves the active profile,
layout, settings, and unrelated Omarchy data, and records `package` as the new
authoritative origin. The old checkout is not deleted or modified.

### Roll back a package version

> [!WARNING]
> **Downgrade warning (also applies to 0.2.0).**
> Before going back to 0.2.13, switch to V1 or V2 and keep a copy of
> `~/.config/omarchy/shell.json`. Otherwise you can lose the V3 layout.
>
> Beta.15.4 and older cannot read V1 layouts containing
> `order.parked`. They reset V1 order, roles, and splits to defaults; other
> settings and V2 remain. `uninstall --keep-settings` does not prevent this.
> Back up the complete settings before attempting a downgrade, including a
> source-checkout downgrade. See [backup before downgrade](#backup-before-downgrade).

Roll back only to an accepted package that explicitly uses the same canonical
State service-entry storage contract. Beta.12 is the first package with that
contract, so it has no older eligible package target. Do not install Beta.11 or
an earlier package after Beta.12. Pacman replaces the lifecycle code before the
user-level update runs, and the older code cannot enforce Beta.12's one-way
storage guard or export canonical settings back to legacy storage.

For a future eligible release, install its package from Pacman's cache, then
authorize staging its older payload:

```bash
sudo pacman -U /var/cache/pacman/pkg/shibumi-shell-compatible-older.pkg.tar.zst
shibumi-shell update --allow-downgrade --dry-run
shibumi-shell update --allow-downgrade --yes
```

Without `--allow-downgrade`, compatible update and repair paths refuse to replace
a newer staged suite with an older payload. The authorized rollback still uses
the target release's normal transaction, runtime verification, and automatic
failure recovery, but only between identities that release explicitly admits.
It is not a Step-6 rollback mechanism.

### Backup before downgrade

0.2.13 does not recognize V3. Switch to V1 or V2 and save a copy of
`~/.config/omarchy/shell.json` before going back, or you may lose the V3 layout.

Save a complete, consistent copy outside the live configuration directories,
with no settings or lifecycle transaction being written. Include:

- `${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/shell.json` in full, not only the
  State entry: it contains `plugins[]`, the State `.shibumi` settings, bar
  layouts, and retained host-layout data;
- `${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/extensions/omarchy-menu.jsonc`,
  if present, for suite-managed menu routing;
- `${XDG_STATE_HOME:-$HOME/.local/state}/shibumi/` in full, including
  `install.json`, `backups/`, and any `transactions/`, as lifecycle recovery
  evidence. Resolve an unfinished transaction before attempting a downgrade.

Use the actual configured paths if lifecycle overrides are in use. Keep the
backup with the installed source revision or package identity and retain access
to that exact code. A backup does not make an old reader understand new layout
fields. For an old target, retain a pre-upgrade settings backup compatible with
that reader. Restore the settings with a matching payload. Do not
copy an old `install.json`, edit `order.parked`, or delete journals to force
admission. `--keep-settings` preserves data, not schema compatibility.

## Status

```bash
shibumi-shell status
```

Use `./scripts/shibumi-suite status` for a source installation.

Status reports the source and installed revision, managed plugin count,
modified or missing payloads, active bar, and configuration drift. A nonzero
exit indicates a state that needs attention.

## Repair a partial suite

Omarchy's generic plugin manager sees the 24 Shibumi roots as individual
third-party plugins. Do not remove or disable Shibumi internals individually.
If one was removed, disabled, or modified, restore the complete payload and
managed profile with:

```bash
./scripts/shibumi-suite repair --dry-run
./scripts/shibumi-suite repair
./scripts/shibumi-suite status
```

Repair validates and stages all current plugin roots, verifies the running
payload, and rolls back to the exact pre-repair state if a gate fails. Repair
alone tolerates a missing owned plugin root or changed payload bytes only while
the supported install state and every remaining ownership marker stay exact.
It restores the selected Shibumi profile in managed mode and preserves the
active bar and layout in external mode. It refuses unsafe markers or paths and
never overwrites a foreign directory.

## Switch bar hosts

Keep Shibumi installed but return to the stock Omarchy bar:

```bash
./scripts/shibumi-suite deactivate --dry-run
./scripts/shibumi-suite deactivate
```

Switching between the Shibumi and Omarchy bar owners performs Quattro's full
shell handoff: the previous instance stops before the new bar configuration is
published, then a fresh instance starts and is verified. V1/V2 presentation
changes within the Shibumi bar remain live.

Keep the current Shibumi widgets in the stock bar instead:

```bash
./scripts/shibumi-suite deactivate --keep-layout
```

Restore the Shibumi bar and managed layout:

```bash
./scripts/shibumi-suite activate --dry-run
./scripts/shibumi-suite activate
```

The Control Center **Bars** page performs the same supported host switch and
keeps both return paths visible.

`omarchy bar reset` selects the stock bar while preserving the current layout.
`omarchy bar defaults` replaces the complete `bar` object and its layout.
Canonical settings in the State `plugins[]` service entry survive; activation
restores the managed layout.

## Uninstall

Run these commands from a terminal inside the Hyprland session, not plain SSH.

For a package installation, remove the user-scoped suite first and the system
package second:

```bash
shibumi-shell uninstall --dry-run
shibumi-shell uninstall --yes
omarchy pkg drop shibumi-shell
```

This order keeps the lifecycle command and immutable payload available until
the stock Omarchy bar, menu routing, plugin roots, and installation state have
been restored or removed. Pacman removal by itself intentionally does not
mutate user configuration. Uninstall uses Quattro's supported full shell
restart before removing the complete provider tree. Install, activate,
deactivate, and migration use the same boundary; this avoids racing Qt's live
QML loaders during a wholesale bar-owner transition.

For a source installation, preview and remove all managed Shibumi plugins with:

```bash
./scripts/shibumi-suite uninstall --dry-run
./scripts/shibumi-suite uninstall --yes
```

Do not follow the source uninstall with `omarchy pkg drop shibumi-shell`.
The source workflow did not install a package with that name.
Its Pacman-managed runtime dependencies remain installed because they may be
shared with Omarchy or other software.

The default uninstall restores the stock bar and removes Shibumi's managed
configuration. Shibumi records the bar that was active before installation so
its widgets and options can be restored as a complete layout. Install states
created before this record existed fall back to Quattro's current stock-bar
definition instead of leaving an empty bar. Preserve the complete canonical
State service entry, including unknown fields and deep settings, with:

```bash
./scripts/shibumi-suite uninstall --keep-settings
```

With `--keep-settings`, the retained State entry is dormant while its payload is
absent and is reused on reinstall. Native per-plugin disable/removal is destructive
and is not equivalent to this option.

The adapter removes only suite-owned plugin directories. It refuses foreign or
ambiguous targets.

## State and recovery

The suite stores installation metadata under:

```text
${XDG_STATE_HOME:-$HOME/.local/state}/shibumi/
```

Interrupted transactions are recovered before the next mutating suite command.
After a reboot, recovery accepts a changed device number only for the same config-directory inode and a journal from an earlier boot (older journals use their modification time); inode changes still refuse recovery.
Do not edit `install.json`, transaction snapshots, ownership markers, or plugin
hashes by hand.

If an operation fails:

1. keep the checkout and error output unchanged;
2. run `./scripts/shibumi-suite status`;
3. rerun the same suite command so automatic recovery can complete;
4. use [troubleshooting](development/troubleshooting.md) before removing files
   manually.

### Supervised recovery

#### Installed from `main` before a tagged release

With maintainer guidance, identify the exact `sourceRevision` in `install.json`
and use a clean checkout of that commit to uninstall with settings retained,
then install the published tag. For example, only if the recorded revision is
`e92d8ee1ce9821d0b203a9d4d5dd9932d2e460fb` (Beta.10, August 21):

```bash
git checkout e92d8ee1ce9821d0b203a9d4d5dd9932d2e460fb
./scripts/shibumi-suite uninstall --keep-settings --yes
git checkout v0.3.1
./scripts/shibumi-suite install --yes
```

The stock Omarchy bar appears between uninstall and install. Do not substitute
a different old revision or delete `install.json` to bypass admission.

#### Plugin root without `.shibumi-managed.json`

Only after the maintainer confirms an admitted `install.json`, a normal
non-symlink plugin root whose marker alone is missing, and no pending recovery,
move that root aside to a new, unused path outside the plugin directory (for
example, `mv -T -- ~/.config/omarchy/plugins/hancore.shibumi.ai ~/shibumi-quarantine-ai`),
then run `./scripts/shibumi-suite repair --dry-run` followed by
`./scripts/shibumi-suite repair --yes` if the preview is correct.
Keep the quarantined root even if repair fails; do not delete state, manufacture
a marker, or use this procedure for unknown identities or invalid existing markers.

## Security boundary

Omarchy plugins execute unsandboxed inside the desktop shell. Install Shibumi
and third-party catalog plugins only from sources you trust.

The suite adapter rejects symlinked payloads, special files, unsafe manifest
entry points, foreign ownership markers, and unknown replacement directories.
It hashes the staged payload and verifies the running revision before
committing a transaction.

Shibumi does not fetch its own source updates. For a source installation,
update only from a trusted checkout. Package update checks are read-only and package
installation remains owned by Omarchy/Pacman.
