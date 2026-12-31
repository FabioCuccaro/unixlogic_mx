# UnixLogic MX

Gestione dei mouse Logitech MX per [Omarchy](https://omarchy.org) e Linux, sul modello di Logi Options+.

**Stato:** servizio, profili per applicazione e pannello nella barra funzionano sull'MX Master 3S via Bluetooth. La finestra è in lavorazione.

## Uso

Serve Rust 1.100 o successivo.

```sh
cargo build --release
install -Dm755 -t ~/.local/bin target/release/unixlogicd target/release/unixlogicctl
install -Dm644 -t ~/.config/systemd/user packaging/systemd/unixlogicd.service
unixlogicctl init                             # crea ~/.config/unixlogic/config.toml
systemctl --user daemon-reload
systemctl --user enable --now unixlogicd      # avvio automatico
```

Dopo una modifica al file: `unixlogicctl reload`. Stato e batteria: `unixlogicctl status`. Le azioni disponibili sono elencate nel file stesso.

### Pannello nella barra

Serve Omarchy 4 o successivo, con il servizio in funzione.

```sh
cp -rT plugin ~/.config/omarchy/plugins/io.github.fabiocuccaro.unixlogic-mx
omarchy-shell shell reloadPlugins
omarchy plugin enable io.github.fabiocuccaro.unixlogic-mx --section right
```

Per aggiornarlo si ripete la copia, poi `omarchy restart shell`. Per toglierlo: `omarchy plugin remove io.github.fabiocuccaro.unixlogic-mx`.

### Permessi e rimozione

L'utente deve poter usare il mouse e `/dev/uinput`. Se è installato Solaar è già così; altrimenti serve la regola [`packaging/udev/60-unixlogic.rules`](packaging/udev/60-unixlogic.rules) in `/etc/udev/rules.d/`. Solaar, logiops e Mouse Master non vanno tenuti aperti insieme al servizio.

Per rimuoverlo: `systemctl --user disable --now unixlogicd`, poi si cancellano i file installati. Il mouse torna come prima.

## Documenti

- [Piano di sviluppo](docs/PIANO.md): fasi, requisiti e criteri di verifica
- [Protocollo del mouse](docs/PROTOCOLLO.md): comandi HID++ usati e pulsanti dell'MX Master 3S
- [Interfaccia](docs/INTERFACCIA.md): layout scelto e punti da rifinire
- [Istruzioni per Claude Code](CLAUDE.md)

Progetto indipendente, non affiliato a Logitech. Logitech, MX Master e Options+ sono marchi dei rispettivi proprietari.
