# Troubleshooting

> [!TIP]
> Installed from GitHub? Then write `~/Shibumi-Shell/scripts/shibumi-suite`
> instead of `shibumi-shell`.

Check the installation:

```sh
shibumi-shell status
```

Check the running bar in **Control Center → Configure → Health**.

## Find your problem

| Problem | Solution |
| --- | --- |
| The Omarchy bar shows instead of Shibumi | `shibumi-shell activate` |
| A Shibumi plugin is missing | `shibumi-shell repair` |
| Still the old version after `omarchy update` | `shibumi-shell update --yes` |
| An update, install or uninstall was interrupted | Retry the command to start recovery |
| The update stops because the screen is locked | Unlock it and run the command again |
| A command hangs over SSH | Run it in a terminal on the desktop |
| Glass looks solid | Turn on blur in Hyprland. Check `hyprctl getoption decoration:blur:enabled` |

## The update is refused

Check the error and `shibumi-shell status`.

| Reason | Solution |
| --- | --- |
| Shibumi is not active | `shibumi-shell activate`, then update again |
| Files are missing or changed | `shibumi-shell repair`, then update again |
| A plugin folder is unrecognized | Leave it in place and ask for help |

Please don't delete files in `~/.local/state/shibumi/`. Shibumi needs them to
undo an interrupted change.

## Report a problem

[Open an issue](https://github.com/HANCORE-linux/Shibumi-Shell/issues/new/choose) with:

1. what you did and what happened,
2. the bar and its position, for example "V2 Fit, bottom",
3. the output of `shibumi-shell status` and `omarchy version`,
4. a screenshot.

Remove network names, account names and messages first.
