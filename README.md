# UnixLogic MX

Manage a Logitech MX Master 3S from [Omarchy](https://omarchy.org): what each button does, gestures, speed, wheel and battery, with a profile for each application. It works on its own, without Solaar or Logi Options+.

![The settings window and the panel in the bar](preview.png)

- **In the bar:** battery and charging. A click opens a panel with the active profile, speed, wheel mode and what each button does.
- **In the settings window:** an action for every button, four gestures and a click for the thumb button, wheel and thumb wheel, and profiles that follow the application in use. Changes apply at once and can be undone.
- **Behind them:** `unixlogicd`, a small user service written in Rust. It is the only part that talks to the mouse, and it never runs as root.

> **Status: early (0.1.1).** Tested on one mouse, an MX Master 3S over Bluetooth. USB receivers and other models are not supported yet. In English and Italian, following the language chosen in Omarchy.

## Requirements

- Omarchy 4.5 or later
- An MX Master 3S connected over Bluetooth
- The `unixlogic-mx` package, which contains the service (below)

Do not run Solaar, logiops or Mouse Master at the same time: they would compete for the same buttons.

## Install

**1. The service.** Build the package from this repository. It asks for your password to install. The build starts only if the two packaging files are the ones this README was written for; they in turn accept a single commit of the source, by its id and checksum.

```sh
cd "$(mktemp -d)"
git clone https://github.com/FabioCuccaro/unixlogic_mx.git
cd unixlogic_mx/packaging/aur
sha256sum --check <<'EOF' && makepkg -si
feba105950b8e583d1844b65fd7edc6a46191cb49c35a68b3a2413c87fade9f0  PKGBUILD
72cdaafe5822159b30dec1a396d6a1f96ab170bfc40761e7369c9d200f50b63e  unixlogic-mx.install
EOF
```

It adds two programs, a systemd user unit and a [udev rule](packaging/udev/60-unixlogic.rules) that gives the user at the computer access to this mouse and to `/dev/uinput`, for the virtual keyboard that sends volume and media keys. Apply the rule and start the service:

```sh
sudo udevadm trigger --subsystem-match=hidraw --subsystem-match=misc
systemctl --user enable --now unixlogicd
```

**2. The plugin.**

```sh
omarchy plugin add https://github.com/FabioCuccaro/unixlogic_mx.git --enable
```

## Use

Click the mouse in the bar, then **Open settings**, or a button in the list to go straight to it. To open the window from a key binding:

```sh
omarchy-shell shell toggle io.github.fabiocuccaro.unixlogic-mx '{}'
```

Settings are kept in `~/.config/unixlogic/config.toml`, which can also be edited by hand:

```sh
unixlogicctl init      # writes a commented example, if there is no file yet
unixlogicctl check     # checks the file
unixlogicctl reload    # applies it
unixlogicctl status    # mouse, battery and active profile
```

The example from `init` gives new actions to the side and thumb buttons. Without a file the mouse keeps its own behaviour.

## Update

```sh
omarchy plugin update io.github.fabiocuccaro.unixlogic-mx
omarchy restart shell
```

Without the restart the bar keeps the old files in memory and can mix them with the new ones.

For the service, repeat step 1 with a new clone, then `systemctl --user restart unixlogicd`.

## Remove

```sh
omarchy plugin remove io.github.fabiocuccaro.unixlogic-mx
systemctl --user disable --now unixlogicd
sudo pacman -R unixlogic-mx
```

The mouse goes back to how it was when the service stops. Your settings stay in `~/.config/unixlogic`; delete the folder if you do not want them.

## Troubleshooting

- **"error" in the bar, or a crossed out mouse on a vertical bar:** the service is not running. Click it to start it again; `journalctl --user -u unixlogicd` says what happened.
- **"away", or a dimmed crossed out mouse on a vertical bar:** the mouse is asleep, off, out of reach or on another computer. After a restart, move it to wake it up. If it is connected, run the `udevadm` command above or restart the computer.

## Development

```sh
cargo build --release
install -Dm755 -t ~/.local/bin target/release/unixlogicd target/release/unixlogicctl
install -Dm644 -t ~/.config/systemd/user packaging/systemd/unixlogicd.service
systemctl --user daemon-reload
```

A unit in `~/.config/systemd/user` hides the one of the package: delete it, and the programs in `~/.local/bin`, before you switch to the package.

The documents are in Italian: [plan](docs/PIANO.md), [mouse protocol](docs/PROTOCOLLO.md), [interface](docs/INTERFACCIA.md), [test results](docs/PROVE.md), [publishing](docs/MARKETPLACE.md), [window](app/README.md).

## License

[MIT](LICENSE). An independent project, not affiliated with Logitech. Logitech, MX Master and Options+ are trademarks of their owners.
