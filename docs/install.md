# Install and update

You need Omarchy 4 (Quattro). Use a terminal on your unlocked desktop, not SSH.
The shell restarts when Shibumi installs, changes version or is removed.

| | Omarchy package | GitHub |
| --- | --- | --- |
| **Best for** | Most people | Getting a new release right away |
| **Command** | `shibumi-shell` | `~/Shibumi-Shell/scripts/shibumi-suite` |

For GitHub, use the script path instead of `shibumi-shell`.
Add `--dry-run` to preview an install, update or uninstall.

## Install

### From Omarchy

```sh
omarchy pkg add shibumi-shell
shibumi-shell install --yes
```

### From GitHub

```bash
sudo pacman -S --needed ttf-material-symbols-variable
git clone -b v0.3.6 https://github.com/HANCORE-linux/Shibumi-Shell.git ~/Shibumi-Shell
~/Shibumi-Shell/scripts/shibumi-suite install --yes
```

The first line installs the icon font. Always use a release tag, never `main`.

### Keep your current bar

This adds the Shibumi widgets without changing your bar:

```sh
shibumi-shell install --no-activate --keep-layout --yes
```

See [Shibumi widgets in other bars](plugin-compatibility.md).

## Update

Your settings and layout are kept.

### From Omarchy

```sh
omarchy update
shibumi-shell update --yes
```

Want the second step to run by itself after each `omarchy update`?

```sh
shibumi-shell update-hook enable
```

### From GitHub

This also works if you installed the Omarchy package:

```sh
[ -d ~/Shibumi-Shell ] || git clone https://github.com/HANCORE-linux/Shibumi-Shell.git ~/Shibumi-Shell
git -C ~/Shibumi-Shell fetch origin tag v0.3.6
git -C ~/Shibumi-Shell checkout v0.3.6
~/Shibumi-Shell/scripts/shibumi-suite update --yes
```

### Move from GitHub to the package

```sh
omarchy pkg add shibumi-shell
shibumi-shell update --yes
```

Use a package at least as new as your release. Keep your checkout until the
update succeeds.

## Switch bars

| You want | Command |
| --- | --- |
| The Omarchy bar | `shibumi-shell deactivate` |
| The Omarchy bar with Shibumi widgets | `shibumi-shell deactivate --keep-layout` |
| The Shibumi bar again | `shibumi-shell activate` |

Or switch in **Control Center → Quick**.

## Check and repair

| You want | Command |
| --- | --- |
| See what is installed and whether it is complete | `shibumi-shell status` |
| Restore missing or changed files | `shibumi-shell repair` |

More help: [Troubleshooting](development/troubleshooting.md)

## Go back to an older version

> [!WARNING]
> Going back to a version before 0.3.0? Switch to V1 or V2 first and copy
> `~/.config/omarchy/shell.json`. Older versions can lose your V3 layout.

Uninstall with the current version, keeping your settings. Then install the
older one, for example 0.3.5:

```sh
shibumi-shell uninstall --keep-settings --yes
git clone -b v0.3.5 https://github.com/HANCORE-linux/Shibumi-Shell.git ~/Shibumi-Shell-0.3.5
~/Shibumi-Shell-0.3.5/scripts/shibumi-suite install --yes
```

To return to the newest version, [update](#update) as usual. Uninstalling also
removes the update hook. Back on the Omarchy package, run
`shibumi-shell update-hook enable` again if you used it.

## Uninstall

This restores your previous bar.

Omarchy package, in this order:

```bash
shibumi-shell uninstall --yes && omarchy pkg drop shibumi-shell
```

GitHub:

```bash
~/Shibumi-Shell/scripts/shibumi-suite uninstall --yes
```

To keep your settings for later, add `--keep-settings` to the uninstall command.

## Security

Omarchy plugins run with your user rights and are not sandboxed. Install Shibumi
and other plugins only from sources you trust.

For developers: [how installing and recovery work](development/lifecycle.md)
