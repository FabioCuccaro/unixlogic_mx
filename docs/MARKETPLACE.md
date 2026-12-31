# Pubblicazione sul catalogo di Omarchy

Cosa serve per pubblicare UnixLogic MX su [plugins.omarchy.org](https://plugins.omarchy.org/). Aggiornato il 31 dicembre 2026 con il branch `fase-5-pubblicazione`. **Nulla è stato inviato:** la pubblicazione parte solo quando Fabio lo chiede.

Fonti: [publish.html](https://plugins.omarchy.org/publish.html), [develop.html](https://plugins.omarchy.org/develop.html), [SUBMISSION.md](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/SUBMISSION.md), [SECURITY.md](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/SECURITY.md) e l'esperienza di [OmArcade](https://github.com/FabioCuccaro/omarcade/blob/main/docs/marketplace.md), approvato il 4 dicembre 2026.

## A che punto siamo

| Requisito | Stato |
| --- | --- |
| Repository GitHub pubblica, un solo plugin | ✅ |
| `id` unico e definitivo | ✅ `io.github.fabiocuccaro.unixlogic-mx`; dopo la pubblicazione non si cambia più |
| `manifest.json` nella cartella principale, senza link simbolici | ✅ accettato da `omarchy plugin validate` |
| File `LICENSE` | ✅ MIT |
| README con installazione, uso, dipendenze e rimozione | ✅ in inglese |
| Immagine `preview.png` | ✅ dal programma vero, con dati di esempio; da rifare con la finestra in inglese |
| Compatibilità con Omarchy 4.5 e successive | ✅ nessuna segnalazione dal controllo del catalogo |
| Finestra senza un secondo processo Quickshell | ✅ è il `panel` del plugin |
| Controllo di sicurezza | ✅ nessun errore; richiede la revisione di un maintainer (vedi sotto) |
| Pacchetto del servizio | 🟡 `packaging/aur` si costruisce; manca il tag `v0.1.0`, e non è su AUR |
| Finestra e messaggi del servizio in inglese | ❌ solo in italiano. Il catalogo non lo impone, ma chi non sa l'italiano non può usarli |
| Prova pulita sul computer di Fabio | ❌ |

## Da fare prima dell'invio

1. **Tag.** Il pacchetto scarica `v0.1.0`: finché il tag non esiste su GitHub, `makepkg` fallisce. Va creato su `main` dopo l'ultima modifica della versione.
2. **Inglese.** Tradurre `app/ui/` (circa 150 testi), le notifiche, gli errori del servizio, `unixlogicctl` e il file di esempio. Il pannello è già in due lingue.
3. **Prova pulita.** Seguire il README su Omarchy, dopo aver tolto la copia attuale: plugin, programmi in `~/.local/bin` e unità in `~/.config/systemd/user`. Provare barra orizzontale, verticale e trasparente, tema chiaro e scuro, servizio assente, regola udev senza Solaar e rimozione completa.
4. **Fluidità.** La finestra ora condivide il processo della barra: va giudicata di nuovo da Fabio.
5. **AUR.** Serve un account AUR di Fabio. Si pubblicano `PKGBUILD`, `unixlogic-mx.install` e `.SRCINFO`, creato con `makepkg --printsrcinfo`. Poi il README può usare `omarchy pkg aur add unixlogic-mx`.

## Controllo di sicurezza

Le regole del catalogo, eseguite in locale sul branch `fase-5-pubblicazione`, danno `review-required`: nessun errore e quattro segnalazioni. Sono `service-management` (`systemctl`), `privilege` (`sudo`), `package-manager` (`pacman`, `makepkg`) e `remote-build` (il README clona questa stessa repository e la compila). Non bloccano, ma un maintainer deve approvare a mano: le hanno anche altri plugin per mouse già approvati.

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
