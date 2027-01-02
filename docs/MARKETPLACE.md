# Pubblicazione sul catalogo di Omarchy

Cosa serve per pubblicare UnixLogic MX su [plugins.omarchy.org](https://plugins.omarchy.org/). Aggiornato il 2 gennaio 2027. Inviato da Fabio il 1° gennaio: [segnalazione 20434](https://github.com/omacom/omarchy-plugin-marketplace/issues/20434). Il revisore ha chiesto due correzioni, fatte nella 0.1.1: pacchetto legato a un commit preciso e limiti ai collegamenti del servizio.

Fonti: [publish.html](https://plugins.omarchy.org/publish.html), [develop.html](https://plugins.omarchy.org/develop.html), [SUBMISSION.md](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/SUBMISSION.md), [SECURITY.md](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/SECURITY.md) e l'esperienza di [OmArcade](https://github.com/FabioCuccaro/omarcade/blob/main/docs/marketplace.md), approvato il 4 dicembre 2026.

## A che punto siamo

| Requisito | Stato |
| --- | --- |
| Repository GitHub pubblica, un solo plugin | ✅ |
| `id` unico e definitivo | ✅ `io.github.fabiocuccaro.unixlogic-mx`; dopo la pubblicazione non si cambia più |
| `manifest.json` nella cartella principale, senza link simbolici | ✅ accettato da `omarchy plugin validate` |
| File `LICENSE` | ✅ MIT |
| README con installazione, uso, dipendenze e rimozione | ✅ in inglese |
| Immagine `preview.png` | ✅ dal programma vero, in inglese, con dati di esempio |
| Compatibilità con Omarchy 4.5 e successive | ✅ nessuna segnalazione dal controllo del catalogo |
| Finestra senza un secondo processo Quickshell | ✅ è il `panel` del plugin |
| Controllo di sicurezza | ✅ nessun errore; richiede la revisione di un maintainer (vedi sotto) |
| Pacchetto del servizio | ✅ 0.1.0 installato, rimosso e reinstallato sul computer di Fabio; 0.1.1 costruito solo in un contenitore Arch; non è su AUR |
| Finestra e messaggi del servizio in inglese | ✅ in inglese e in italiano, secondo la lingua di Omarchy; il registro del servizio è solo in inglese |
| Prova pulita sul computer di Fabio | ✅ riuscita seguendo il README, senza Solaar e dopo un riavvio ([PROVE.md](PROVE.md)) |

## Da fare prima dell'invio

1. **Notifica di batteria scarica.** Si può provare solo quando il mouse scende al 15%; non blocca l'invio.
2. **AUR, facoltativo.** Serve un account AUR di Fabio. Si pubblicano `PKGBUILD`, `unixlogic-mx.install` e `.SRCINFO`, creato con `makepkg --printsrcinfo`. Poi il README può usare `omarchy pkg aur add unixlogic-mx`. Senza AUR resta l'installazione con `makepkg`, già provata.

Il pacchetto compila un solo commit, scritto in `PKGBUILD` con il checksum dei suoi file; il README controlla i checksum di `PKGBUILD` e `unixlogic-mx.install`. I tag non servono più a compilare. Quando cambia il codice del servizio, nella stessa PR:

1. un commit con il codice e il numero nuovo in `Cargo.toml` e `manifest.json`;
2. un secondo commit che in `PKGBUILD` aggiorna `pkgver`, `_commit` (il commit del punto 1) e `sha256sums`, calcolato con `git -c core.abbrev=no archive --format tar COMMIT | sha256sum`, e nel README i due checksum (`sha256sum PKGBUILD unixlogic-mx.install`);
3. l'unione con "Create a merge commit", **non** con "Squash": altrimenti il commit del punto 1 non entra in `main`.

Per la sola barra o la finestra non serve, perché il plugin si installa da `main`.

## Controllo di sicurezza

Le regole del catalogo, eseguite in locale su `main` il 1° gennaio 2027, danno `review-required`: nessun errore e quattro segnalazioni. Sono `service-management` (`systemctl`), `privilege` (`sudo`), `package-manager` (`pacman`, `makepkg`) e `remote-build` (il README clona questa stessa repository e la compila). Non bloccano, ma un maintainer deve approvare a mano: le hanno anche altri plugin per mouse già approvati.

Lezioni da OmArcade, che ha avuto tre giri di correzioni:

- nessun aggiornamento automatico che scarica ed esegue codice: si usa `omarchy plugin update`;
- ciò che si scarica per compilare va fissato a un commit o a un hash;
- le correzioni si fanno nella stessa segnalazione, senza aprirne un'altra.

## Invio

Non si fa con una pull request, ma con il modulo [Submit a plugin](https://github.com/omacom/omarchy-plugin-marketplace/issues/new?template=submit-plugin.yml). Le dichiarazioni finali del modulo le conferma Fabio.

| Campo | Valore proposto |
| --- | --- |
| Titolo | `[Plugin]: UnixLogic MX` |
| Repository URL | `https://github.com/FabioCuccaro/unixlogic_mx` |
| Category | `Hardware` |
| Tags | `bar`, `hyprland`, `quickshell` |
| Maintainer notes | testo qui sotto |

```text
UnixLogic MX needs a companion user service (unixlogicd, written in Rust, source in this
repository). It never runs as root. Installing the package adds a udev rule that gives the
logged-in user access to the mouse and to /dev/uinput. The plugin only talks to the
service over a local socket in $XDG_RUNTIME_DIR. Tested on an MX Master 3S over Bluetooth.
```

Le note descrivono il pacchetto previsto: vanno ricontrollate prima dell'invio.

Poi un controllo automatico risponde nella segnalazione e un maintainer approva. OmArcade ha richiesto cinque giorni, dal 29 novembre al 4 dicembre. Probabile l'etichetta "Manual setup", perché il servizio si installa a parte.

## Versioni successive

L'approvazione vale per un commit preciso. A ogni versione nuova: aumentare `version` nel manifest e compilare il modulo [Plugin verification](https://github.com/omacom/omarchy-plugin-marketplace/issues/new?template=verify-plugin.yml) con il commit completo. Fino ad allora il catalogo mostra "Update unverified". `omarchy plugin update` prende sempre l'ultimo `main`, quindi su `main` va solo codice funzionante.

## Plugin simili nel catalogo

[LogiCenter](https://github.com/luizeof/omarchy-logicenter) copre già MX Master 3, 3S e 4: pulsanti, gesti, DPI, SmartShift e profili, ma richiede Solaar. Quello che ci distingue è il servizio autonomo, senza Solaar, e il disegno del mouse sempre visibile: conviene dirlo nella descrizione.
