# Shibumi widgets in other bars

You can keep the Omarchy bar and still use Shibumi's widgets and panels.

## Set it up

New installation:

```sh
shibumi-shell install --no-activate --keep-layout --yes
```

Shibumi already installed:

```sh
shibumi-shell deactivate --keep-layout
```

Then add the widgets in Omarchy's bar settings. To return to the Shibumi bar, run
`shibumi-shell activate`.

> [!TIP]
> Installed from GitHub? Then write `~/Shibumi-Shell/scripts/shibumi-suite`
> instead of `shibumi-shell`.

## What works where

| | Shibumi bar | Omarchy bar | Bars by others |
| --- | --- | --- | --- |
| Shibumi widgets and panels | Yes | Yes | If they support Omarchy's widgets |
| Splitting, moving and gap animations | Yes | No | No |
| Widgets by others | Yes | Yes | Depends on the bar |

Panels built like Omarchy's own take on Shibumi's colors and corners.
Custom panels may keep their own look.

## Good to know

- Manage Shibumi as a whole. If you remove one of its plugins in Omarchy's
  plugin list, `shibumi-shell repair` restores it.
- Shibumi has no app launcher. That stays with Omarchy.

Building a bar yourself? See the [host contract](host-facade-v1.md).
