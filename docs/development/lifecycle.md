# Suite lifecycle

For normal use, see [Install and update](../install.md). The repository root
is a suite source, not a single installable Omarchy plugin.

## Installation transaction

The dry run validates the suite and prints every target without changing the
system. Run a real transaction only from an active, unlocked Omarchy desktop.
A fresh install is not a recovery launcher for an absent shell; use
`omarchy restart shell` first so the lock state can be verified fail closed.
The real transaction:

1. validates all plugin manifests with Omarchy;
2. rejects unsafe or foreign replacement targets;
3. stages and hashes the complete payload;
4. verifies that the session is unlocked;
5. stops the shell and rereads `shell.json`;
6. backs up the affected roots and configuration, publishes the roots and
   writes the new configuration;
7. restarts the shell once and verifies the running payload, restoring the
   previous state if a gate fails.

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

## Update and predecessor admission

An update requires a suite-managed Shibumi installation. It stages all 24
current plugin roots as one transaction and verifies that the shell executes
the accepted payload rather than a stale QML cache. For both managed and
external bars, the updater drains the shell before publishing live roots, then
starts it once. This keeps hot reloads from overlapping IPC teardown. Hidden
staging directories do not trigger Quattro's live plugin watcher.

Before replacing live roots, the updater requires a lock status with `locked`,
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
[`lifecycle-predecessors-v1.json`](../../contracts/lifecycle-predecessors-v1.json);
a version range or arbitrary development checkout is not an admission rule.
Tag `v0.1.1-beta.14` was never published and is not a supported predecessor.
For a source checkout outside the admitted identities, follow
[supervised recovery](#supervised-recovery). Do not bypass admission by manually
deleting lifecycle state, journals, markers, or plugin directories.

Repair validates and stages all current plugin roots, verifies the running
payload, and rolls back to the exact pre-repair state if a gate fails. Repair
alone tolerates a missing owned plugin root or changed payload bytes only while
the supported install state and every remaining ownership marker stay exact.
It restores the selected Shibumi profile in managed mode and preserves the
active bar and layout in external mode. It refuses unsafe markers or paths and
never overwrites a foreign directory.

## Package update hook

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

## Migrate a managed QS Rise installation

Use migration only when the predecessor was installed by its suite adapter:

```bash
./scripts/shibumi-suite migrate --dry-run
./scripts/shibumi-suite migrate
```

Migration preserves unrelated `shell.json` data, bar position, layout order,
widget options, and Shibumi-compatible settings. It refuses unmanaged legacy
directories, invalid state, and unfinished predecessor transactions.

## Removal and older releases

The default uninstall restores the previous bar and removes Shibumi's managed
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

An older release cannot admit a newer installation identity. Changing a
version check does not change admission. Use the current release to uninstall
with `--keep-settings` **before** replacing the package or changing checkouts.
Then [install the older release](../install.md#go-back-to-an-older-version).

### Backup before downgrade

Releases before 0.3.0 do not recognize V3. Switch to V1 or V2 and save a copy
of `~/.config/omarchy/shell.json` first, or you may lose the V3 layout.
Beta.15.4 and older reset V1 layouts containing `order.parked`. There is
no reverse migration to pre-Beta.12 storage.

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
4. use [troubleshooting](troubleshooting.md) before removing files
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
git checkout v0.3.5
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
