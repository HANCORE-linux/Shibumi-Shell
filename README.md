<div align="center">

# Shibumi Shell

<img src="docs/screenshots/shibumi-hikiryo-landing.png"
     alt="Shibumi Shell project artwork"
     width="100%">

<h3>Bars, widgets and panels for Omarchy</h3>

[Get started](docs/getting-started.md) ·
[Install](docs/install.md) ·
[Troubleshooting](docs/development/troubleshooting.md) ·
[What's new](https://github.com/HANCORE-linux/Shibumi-Shell/releases/latest)

Shibumi replaces the Omarchy bar with one you can shape yourself. It runs
inside Omarchy's own shell, follows your theme, and you can switch back to the
Omarchy bar at any time.

</div>

## Bars

| Bar | Position | What makes it different |
| --- | --- | --- |
| **V1** | Top, bottom | Islands you split and join with a click |
| **V2** | Top, bottom | One bar in four shapes: Full, Fit, Dock or Notch |
| **V3 Light** | Left, right | Glowing frames show the time, volume or workspace |
| **V3 Paper** | Left, right | Paper strips on a thread, in your theme's color, light or dark |

**V1**

<img src="docs/screenshots/shibumi-v1.png" alt="V1 at the top with the media panel open" width="100%">

**V2**

<img src="docs/screenshots/shibumi-v2.png" alt="V2 Fit at the top with the calendar open" width="100%">

<table>
  <tr>
    <td width="50%"><strong>V3 Light</strong></td>
    <td width="50%"><strong>V3 Paper</strong></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/shibumi-v3-light.png" alt="V3 Light at the left edge" width="100%"></td>
    <td><img src="docs/screenshots/shibumi-v3-paper.png" alt="V3 Paper at the left edge" width="100%"></td>
  </tr>
</table>

You set up every bar in the [Control Center](docs/getting-started.md). No config
files needed.

<p align="center">
  <img src="docs/screenshots/shibumi-bars.png" alt="The Bars page of the Control Center" width="75%">
</p>

## Install

> [!IMPORTANT]
> Shibumi needs Omarchy 4 (Quattro). Use the package or a release tag, never `main`.

### From Omarchy

Install:

```sh
omarchy pkg add shibumi-shell
shibumi-shell install --yes
```

Update:

```sh
omarchy update
shibumi-shell update --yes
```

### Newest release from GitHub

New releases may reach GitHub before Omarchy's stable channel.

Install:

```bash
sudo pacman -S --needed ttf-material-symbols-variable
git clone -b v0.3.4 https://github.com/HANCORE-linux/Shibumi-Shell.git ~/Shibumi-Shell
~/Shibumi-Shell/scripts/shibumi-suite install --yes
```

Update, also from the Omarchy package. Your settings are kept:

```sh
[ -d ~/Shibumi-Shell ] || git clone https://github.com/HANCORE-linux/Shibumi-Shell.git ~/Shibumi-Shell
git -C ~/Shibumi-Shell fetch origin tag v0.3.4
git -C ~/Shibumi-Shell checkout v0.3.4
~/Shibumi-Shell/scripts/shibumi-suite update --yes
```

### Uninstall

This removes Shibumi and restores your previous bar.

Omarchy package:

```bash
shibumi-shell uninstall --yes && omarchy pkg drop shibumi-shell
```

GitHub:

```bash
~/Shibumi-Shell/scripts/shibumi-suite uninstall --yes
```

Want to keep your settings? See [uninstall options](docs/install.md#uninstall).

## Documentation

| Page | What it answers |
| --- | --- |
| [Get started](docs/getting-started.md) | How do I choose a bar and make it mine? |
| [Settings](docs/configuration.md) | What does each option do? |
| [Install and update](docs/install.md) | How do I install, update, go back or remove it? |
| [Troubleshooting](docs/development/troubleshooting.md) | Something is wrong. What now? |
| [Plugins](docs/plugins/README.md) | Which widgets are included? |
| [Other bars](docs/plugin-compatibility.md) | Can I use the widgets in the Omarchy bar? |

For developers: [Contributing](CONTRIBUTING.md) · [Architecture](docs/architecture/overview.md) · [All documents](docs/README.md)

## Good to know

- Shibumi is an independent project, not an official part of Omarchy.
- 0.3.4 targets Omarchy 4.6.3. Multi-monitor tests used virtual monitors only. Please [report problems](https://github.com/HANCORE-linux/Shibumi-Shell/issues).
- Thanks to [@OldJobobo](https://github.com/OldJobobo): their
  [Lacuna Shell](https://github.com/OldJobobo/lacuna-shell) inspired how this
  plugin suite is organized.

[Changelog](CHANGELOG.md) · [MIT License](LICENSE)
