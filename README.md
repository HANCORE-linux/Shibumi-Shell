<div align="center">

# Shibumi Shell

<img src="docs/screenshots/shibumi-hikiryo-landing.png"
     alt="Shibumi Shell project artwork"
     width="100%">

<h3>A native bar and plugin suite for Omarchy Quattro</h3>

<p><sub>Shibumi brings the approved QS Rise V1 and V2 layouts, a V3 side bar,
controls, widgets, panels, and interaction model into Omarchy's existing shell
process.</sub></p>

[Get started](docs/getting-started.md) ·
[Documentation](docs/README.md) ·
[Release status](docs/release-readiness.md)

`0.3.1` is the current stable release target. See the
[release notes](.github/release-notes/v0.3.1.md) for changes. Before using an older version, read the
[backup and downgrade warning](docs/install.md#backup-before-downgrade).
The current pinned host contracts target Omarchy and Omarchy Settings `4.6.3-1`
(source tag `v4.6.3`, revision `470ba00c`) with Quickshell `0.3.2.r7.g2b4501a-15`; the
4.0.3 and 4.0.2 manifests remain optional compatibility baselines.
Multi-output testing used virtual monitors only. See the
[Shibumi host compatibility record](docs/architecture/quattro-compatibility.md)
for the latest validated host versions.

</div>

<table>
  <tr>
    <td align="center" width="50%">
      <strong>V3 Light</strong><br>
      <img src="docs/screenshots/shibumi-v3-light.png"
           alt="Shibumi V3 Light side bar"
           width="100%">
    </td>
    <td align="center" width="50%">
      <strong>V3 Paper</strong><br>
      <img src="docs/screenshots/shibumi-v3-paper.png"
           alt="Shibumi V3 Paper side bar"
           width="100%">
    </td>
  </tr>
</table>

<table>
  <tr>
    <td align="center" width="50%">
      <strong>Quick</strong><br>
      <img src="docs/screenshots/shibumi-quick.png"
           alt="Shibumi Quick controls with V3 Light active"
           width="100%">
    </td>
    <td align="center" width="50%">
      <strong>Bars</strong><br>
      <img src="docs/screenshots/shibumi-bars.png"
           alt="Shibumi V3 Light options in the Bars page"
           width="100%">
    </td>
  </tr>
</table>

## Install

> [!IMPORTANT]
> Shibumi supports Omarchy Quattro only. Install the package or the release
> tag, never `main`.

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

New releases take a while to reach Omarchy's stable channel. If you can't wait, get them here.

Install:

```bash
sudo pacman -S --needed ttf-material-symbols-variable
git clone -b v0.3.1 https://github.com/HANCORE-linux/Shibumi-Shell.git ~/Shibumi-Shell
~/Shibumi-Shell/scripts/shibumi-suite install --yes
```

Update, also from the Omarchy package. Your settings are kept:

```sh
[ -d ~/Shibumi-Shell ] || git clone https://github.com/HANCORE-linux/Shibumi-Shell.git ~/Shibumi-Shell
git -C ~/Shibumi-Shell fetch origin tag v0.3.1
git -C ~/Shibumi-Shell checkout v0.3.1
~/Shibumi-Shell/scripts/shibumi-suite update --yes
```

More: [installation, updates, recovery, and removal](docs/install.md)

### Uninstall

Remove all managed Shibumi plugins and restore the stock Omarchy bar:

```bash
shibumi-shell uninstall --yes && omarchy pkg drop shibumi-shell
```

For a source installation, run this from its checkout instead:

```bash
./scripts/shibumi-suite uninstall --yes
```

Do not run `omarchy pkg drop shibumi-shell` after a source uninstall: that
workflow did not install a `shibumi-shell` package. Pacman-managed runtime
dependencies remain installed because they may be shared with other software.

[Uninstall options and settings preservation](docs/install.md#uninstall)

## Documentation

- [Get started](docs/getting-started.md)
- [Install, update, repair, or remove Shibumi](docs/install.md)
- [Configure the shell](docs/configuration.md)
- [Explore the plugin catalog](docs/plugins/README.md)
- [Use Shibumi plugins with other bars](docs/plugin-compatibility.md)
- [Troubleshoot a problem](docs/development/troubleshooting.md)
- [Understand the architecture](docs/architecture/overview.md)
- [Check Omarchy Quattro compatibility](docs/architecture/quattro-compatibility.md)
- [Review current release readiness](docs/release-readiness.md)
- [Browse all documentation](docs/README.md)
- Credit: [Lacuna Shell](https://github.com/OldJobobo/lacuna-shell) by
  [@OldJobobo](https://github.com/OldJobobo) provided structural inspiration
  for the Omarchy Quattro plugin-suite layout

[Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) ·
[MIT License](LICENSE)
