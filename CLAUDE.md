# Istruzioni per Claude Code

Leggi `docs/PIANO.md` prima di iniziare e lavora su **una sola fase alla volta**. I dettagli dei comandi del mouse sono in `docs/PROTOCOLLO.md`.

## Regole di lavoro

- Scrivi a Fabio in italiano. Nel codice usa nomi e commenti in inglese.
- Un branch e una pull request per fase, per esempio `fase-1-prova-mouse`. Prima di iniziare controlla branch e PR aperti: anche un'altra sessione può lavorare qui.
- A fine fase aggiorna lo stato in `docs/PIANO.md` e riporta i risultati delle prove sul mouse reale in `docs/PROVE.md`. Scrivi solo ciò che hai visto accadere; segna come "non provato" il resto.
- Prima di ogni commit: `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings`, `cargo test`.

## Sicurezza sul computer di Fabio

- Il servizio non gira mai come root. `sudo` serve solo per installare la regola udev: mostra il file a Fabio e chiedi prima di eseguirlo.
- Prima di provare la cattura dei pulsanti chiudi Mouse Master, Solaar e logiops, se attivi, chiedendo a Fabio.
- Non catturare mai i pulsanti sinistro (`0x0050`) e destro (`0x0051`).
- Usa solo la cattura temporanea, mai quella persistente. All'uscita, anche con Ctrl+C o SIGTERM, restituisci i pulsanti al mouse.
- Non usare le funzioni HID++ contrassegnate "internal" o "hidden", né quelle di aggiornamento firmware (`0x00C3` come *funzione*, da non confondere con il *pulsante* `0x00C3`).
- Il cambio computer (Easy-Switch) scollega il mouse: provalo solo d'accordo con Fabio.
- Non pubblicare numeri di serie, indirizzi Bluetooth o nomi dei computer nei file della repository.

## Codice di altri

- [omarchy-logi](https://github.com/cfarfan/omarchy-logi) è MIT: si possono riusare parti, conservando la nota di copyright di Camilo Farfán in `THIRD_PARTY.md`.
- Mouse Master, JuhRadial MX e Solaar sono GPL: si possono consultare per capire il protocollo, ma **non copiarne il codice**.
- Non usare immagini, caratteri o loghi Logitech.
