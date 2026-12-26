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

`0.3.0` is the current stable release target. See the
[release notes](.github/release-notes/v0.3.0.md) for changes. Before using an older version, read the
[backup and downgrade warning](docs/install.md#backup-before-downgrade).
The current pinned host contracts target Omarchy and Omarchy Settings `4.6.2-1`
(source tag `v4.6.2`, revision `ce72105d`) with Quickshell `0.3.2.r7.g2b4501a-15`; the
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

### From the Omarchy package repository

Available since 0.2.0 and on Omarchy's `stable` channel (first on `edge`, 2026-11-04).

```sh
omarchy pkg add shibumi-shell
shibumi-shell install --yes
```

The package brings the dependencies; the second line stages the plugins into your
shell as your user. Update with `omarchy update` and `shibumi-shell update --yes`.

### From the release tag

```bash
sudo pacman -S --needed python jq curl networkmanager power-profiles-daemon upower xdg-utils libnotify wl-clipboard ttf-material-symbols-variable ttf-jetbrains-mono-nerd-basic noto-fonts-cjk adwaita-fonts
git clone https://github.com/HANCORE-linux/Shibumi-Shell.git
cd Shibumi-Shell
git checkout v0.3.0
./scripts/shibumi-suite install --yes
```

Run the Pacman line yourself; it installs the runtime commands and fonts and
is the only step that needs `sudo`. The Shibumi suite never calls Pacman: it
runs as the desktop user and writes only user-scoped plugin state.

Update an exactly admitted source installation to 0.3.0. The most recent
published predecessor is 0.2.13: tag `f71dc6af` and the main integration merge
`9712a90b` (#129) carry the same released payload;
its package identity is admitted too. Older supported identities remain
admitted; exact revisions and payloads, not a version range, govern admission.
See the [update guide](docs/install.md#update).

```sh
cd Shibumi-Shell
git fetch --tags
git checkout v0.3.0
./scripts/shibumi-suite update --dry-run
./scripts/shibumi-suite update --yes
./scripts/shibumi-suite status
```

Do not install or update from `main`. If you previously installed from `main`, run `./scripts/shibumi-suite uninstall --keep-settings --yes` from that exact checkout before switching to a tag.

[Installation, updates, recovery, and removal](docs/install.md)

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
