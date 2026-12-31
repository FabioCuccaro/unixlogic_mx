# Pubblicazione sul catalogo di Omarchy

Cosa serve per pubblicare UnixLogic MX su [plugins.omarchy.org](https://plugins.omarchy.org/). Verificato il 31 dicembre 2026 sul commit `10aa291`. **Nulla è stato inviato:** la pubblicazione parte solo quando Fabio lo chiede.

Fonti: [publish.html](https://plugins.omarchy.org/publish.html), [develop.html](https://plugins.omarchy.org/develop.html), [SUBMISSION.md](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/SUBMISSION.md), [SECURITY.md](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/SECURITY.md) e l'esperienza di [OmArcade](https://github.com/FabioCuccaro/omarcade/blob/main/docs/marketplace.md), approvato il 4 dicembre 2026.

## A che punto siamo

| Requisito | Stato |
| --- | --- |
| Repository GitHub pubblica, un solo plugin | ✅ |
| `id` unico e definitivo | ✅ `io.github.fabiocuccaro.unixlogic-mx`; dopo la pubblicazione non si cambia più |
| Campi obbligatori del manifest | ✅; conviene aggiungere `license` |
| Nessun link simbolico | ✅ |
| Compatibilità con Omarchy 4.5 e successive (barra verticale e trasparente) | ✅ nessuna segnalazione dal controllo del catalogo |
| Controllo di sicurezza | ✅ nessun errore; richiede la revisione di un maintainer (vedi sotto) |
| `manifest.json` nella cartella principale | ❌ oggi è in `plugin/` |
| File `LICENSE` nella cartella principale | ❌ licenza da decidere |
| README con installazione, uso, dipendenze e rimozione tramite `omarchy plugin` | ❌ oggi spiega la copia a mano |
| Immagine `preview.png` nella cartella principale | ❌ |
| Installazione semplice del servizio | ❌ oggi bisogna compilarlo |
| Finestra dentro la shell di Omarchy | ❌ vedi sotto |

## Da fare prima dell'invio

1. **Licenza.** Il catalogo chiede un file `LICENSE`, senza imporne una. Consigliata: MIT, come OmArcade. Le dipendenze Rust di oggi hanno tutte licenze permissive. Se si riusa codice di omarchy-logi serve anche `THIRD_PARTY.md`.
2. **Manifest.** Spostarlo da `plugin/` alla cartella principale e indicare `"barWidget": "plugin/BarWidget.qml"`. Gli altri file restano dove sono. Provato: `omarchy plugin validate` lo accetta. Oggi `omarchy plugin add` sulla repository fallisce con "missing manifest.json".
3. **Servizio.** Il plugin da solo non parla con il mouse: servono `unixlogicd`, l'unità systemd e la regola udev. Strada consigliata: il pacchetto AUR già previsto nella fase 5.
   - Nell'unità systemd `ExecStart` punta a `~/.local/bin`: nel pacchetto deve puntare a `/usr/bin`.
   - Il plugin deve spiegare cosa installare quando il servizio manca.
   - Niente programmi compilati dentro la repository, niente script che scaricano ed eseguono codice.
4. **Finestra.** La documentazione vieta a un plugin di avviare un secondo processo Quickshell. La finestra della PR 7 si avvia con `quickshell -p app`, quindi non può essere aperta così dal pannello. Consigliato: caricarla dal plugin come tipo `panel`, con una `FloatingWindow`. Lo fa già [LogiCenter](https://github.com/luizeof/omarchy-logicenter), presente nel catalogo. I file in `app/ui/` non dipendono da Quickshell e si possono riusare; cambia il file di avvio. Va riprovata la fluidità, perché la finestra condividerebbe il processo della barra.
5. **README.** In inglese, come OmArcade (scelta consigliata, non un obbligo): cosa fa, modelli provati, requisiti, installazione, uso, rimozione di plugin, servizio e regola udev. Dire che il progetto non è affiliato a Logitech e che solo l'MX Master 3S via Bluetooth è stato provato.
6. **Anteprima.** Una sola immagine `preview.png` (massimo 50 MB e 40 megapixel), presa dal programma vero, senza loghi Logitech, nomi di computer o indirizzi.
7. **Prova pulita.** Sul computer di Fabio, dopo aver tolto la copia attuale del plugin (altrimenti risulta già installato):

   ```sh
   omarchy plugin remove io.github.fabiocuccaro.unixlogic-mx
   omarchy plugin add https://github.com/FabioCuccaro/unixlogic_mx.git --enable
   omarchy plugin validate ~/.config/omarchy/plugins/io.github.fabiocuccaro.unixlogic-mx
   ```

   Provare barra orizzontale, verticale e trasparente, tema chiaro e scuro, servizio assente e rimozione completa.

## Controllo di sicurezza

Le regole del catalogo, eseguite in locale su `main` e sul branch della PR 7, danno `review-required`: nessun errore, una sola segnalazione, `service-management`, per i comandi `systemctl` nel README. Non blocca, ma un maintainer deve approvare a mano. `sudo` e il gestore di pacchetti nel README aggiungeranno `privilege` e `package-manager`: è normale, li hanno anche altri plugin per mouse già approvati.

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
