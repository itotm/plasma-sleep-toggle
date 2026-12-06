# Sleep Toggle

> [!NOTE]
> This widget was developed with the help of an LLM (Claude).

A KDE Plasma 6 panel widget that blocks **automatic sleep only**, with one click.

Plasma's own "Manually block sleep and screen locking" switch also keeps the screen on.
Sleep Toggle blocks just the suspend: the screen still dims, turns off and locks
on its usual timers.

![The two states of the widget](docs/screenshot.png)

## Usage

- **Click** the icon to block or allow automatic sleep.
- The moon means the system can go to sleep as usual; the steaming cup means it stays awake.
- Hover the icon to see the current state.
- A keyboard shortcut can be set in the widget settings (right-click > Configure Sleep Toggle > Keyboard Shortcuts).

The block ends when you log out. It does not come back on its own at the next login.

## How it works

Clicking the widget starts a transient systemd user unit, `plasma-sleep-toggle.service`, that holds a
systemd-logind inhibitor of type `sleep`:

```sh
systemd-run --user --collect --unit=plasma-sleep-toggle \
    systemd-inhibit --what=sleep --mode=block --who='Sleep Toggle' \
    --why='Automatic sleep disabled by the user' sleep infinity
```

Plasma's power management honors logind `sleep` inhibitors, so it no longer suspends the
system after the idle timeout, while screen dimming, screen off and locking are left alone.
Clicking again stops the unit. The widget checks the unit every 5 seconds, so it also
notices if the unit is started or stopped from a terminal:

```sh
systemctl --user stop plasma-sleep-toggle   # allow sleep again
systemd-inhibit --list                      # see the active inhibitors
```

Things to know:

- While sleep is blocked, suspending by hand (from the menu, the power button or by closing
  the lid) is blocked too. Depending on your polkit rules logind may refuse it or ask for a password.
- The inhibitor is not listed in the Power and Battery widget, which only shows Plasma's own blocks.

## Requirements

- KDE Plasma 6
- systemd (with a user instance: `systemctl --user` must work)

## Installation

### KDE Store

Right-click the panel > Add or Manage Widgets > Get New Widgets > Download New Plasma Widgets,
then search for **Sleep Toggle**.

### From source

```sh
git clone https://github.com/itotm/plasma-sleep-toggle.git
cd plasma-sleep-toggle
tools/install.sh
```

Then add **Sleep Toggle** to a panel from Add or Manage Widgets.

When upgrading, Plasma keeps running the version it already loaded until you log out and back in.

## Icons

The widget uses `system-suspend` and `caffeine-cup-full-symbolic` from your icon theme.
Themes without them (Breeze has no caffeine cup, for example) get the bundled
icons in `package/contents/icons`. Both are drawn in the panel's text color.

## Translations

Translations live in `po/`. To add a language, copy `po/it.po` to `po/<lang>.po`, translate
the `msgstr` lines and run `tools/build.sh`, which compiles them into the package.

## Building the KDE Store package

```sh
tools/build.sh
```

The `.plasmoid` file is written to `dist/`.

## License

GPL-2.0-or-later, see [LICENSE](LICENSE).
