# Prove sul mouse reale

Solo ciò che è stato visto accadere. Il resto è segnato **non provato**.

## Fase 1 (31 dicembre 2026)

Programma: `unixlogic-probe`, con `openlogi-hidpp` 0.9.1. Mouse: MX Master 3S via Bluetooth (`046D:B034`).

| Ambiente | Versione |
| --- | --- |
| Omarchy | 4.6.3-1 |
| Hyprland | 0.57.2 |
| Kernel | 7.3.11-2-omarchy |
| Rust | 1.101.0 |
| Scheda grafica | AMD Krackan2 (integrata) |

Solaar 1.1.20 è installato ma non era in esecuzione. Mouse Master e logiops non erano in esecuzione.

**Accesso:** l'utente legge e scrive il nodo hidraw senza `sudo`. Il permesso viene dalla regola `42-logitech-unify-permissions.rules` del pacchetto Solaar. Senza Solaar serve una regola nostra: non provato.

### Come ripetere

```sh
cargo run -p unixlogic-probe -- info      # sola lettura
cargo run -p unixlogic-probe -- capture   # cattura il pollice fino a Ctrl+C
```

### Letture

| Lettura | Risultato |
| --- | --- |
| Protocollo | HID++ 4.5, solo messaggi lunghi |
| Funzioni | 35, di cui 16 interne o nascoste (mai chiamate) |
| Pulsanti | 8, compreso `0x00D7` (virtuale) |
| DPI | 1000; da 200 a 8000, passo 50; un sensore |
| SmartShift | a scatti, soglia 10, predefinita 10 |
| Rotella | non invertita, alta risoluzione, nativa |
| Rotella del pollice | nativa, non invertita |
| Easy-Switch | 3 posizioni, attuale 1 contando da 0; nomi non letti |

### Prove manuali

| Prova | Esito |
| --- | --- |
| Pressione e rilascio | Riuscita: ogni pressione ha il suo rilascio |
| Movimenti con il pollice premuto | Riuscita: sinistra dx -2307, destra dx +4257, alto dy -3827, basso dy +4065 |
| Puntatore | Fermo con il pollice premuto, normale altrimenti |
| Cavo scollegato | Evento spontaneo: stato 0, alimentazione esterna 0 |
| Cavo ricollegato | Evento spontaneo: stato 1, alimentazione esterna 1 |
| Mouse fermo per almeno 11 minuti, senza cavo | Cattura ancora attiva al risveglio; nessuna disconnessione e nessun evento `0x1D4B`; ritardo minimo del puntatore |
| Carica dal 50% al 100% | Eventi spontanei ogni 5%; a 100% stato 3, dopo circa 1 ora e 45 minuti. Stato 2 mai comparso |
| Mouse lasciato in carica, circa 3 ore e mezza | Cattura ancora attiva; nessuna disconnessione, nessun evento `0x1D4B`, nessun ritardo del puntatore |
| Spento e riacceso | Nodo hidraw sparito e tornato; cattura **dimenticata** dal mouse e riapplicata dal programma |
| Ctrl+C dal terminale di Fabio | Pulsante restituito, verificato rileggendo lo stato |
| SIGINT, SIGTERM, SIGHUP | Pulsante restituito, verificato rileggendo lo stato da un altro processo |

### Osservazioni per la fase 2

- **Primo movimento anomalo.** Il primo movimento dopo una pressione è spesso un salto isolato, anche a mouse fermo: visti dy -1080, dx +920, dx 165 dy 193, dx -82 dy -1036. Sembra spostamento accumulato prima della pressione (ipotesi). Va scartato o limitato, altrimenti fa partire un gesto sbagliato.
- **Percentuale a passi di 5%.** Una volta, dopo spegnimento e riaccensione, è passata da 30% a 50%: non va mostrata come misura precisa.
- **Livello poco utile.** Il mouse dichiara `Full` già dal 55%: per la carica completa vale solo lo stato 3.
- **Riconnessione.** Dopo lo spegnimento il nodo hidraw sparisce: va cercato di nuovo, non basta attendere `0x1D4B`.

### Non provato

- Pausa più lunga di circa 11 minuti senza cavo (in carica il mouse potrebbe non addormentarsi) e sospensione del computer.
- Evento `0x1D4B`: mai ricevuto.
- Stato batteria 2.
- Scrittura di DPI, SmartShift, rotelle e cambio computer.
- Cattura di pulsanti diversi dal pollice e di più pulsanti insieme.
- Effetto abituale del pollice dopo la restituzione: verificato solo lo stato letto dal mouse.
- Chiusura forzata (`SIGKILL`): il programma non può restituire il pulsante. Spegnere e riaccendere il mouse annulla la cattura.

## Ricevitore USB (1 gennaio 2027)

Solo lettura, per preparare la fase 6. Il ricevitore di Fabio è un **Logi Bolt** (`046d:c548`, firmware 05.03). Ha quattro interfacce; quella HID++ usa la pagina `FF00`, con messaggi corti e lunghi, ed è accessibile senza `sudo` (Solaar installato). Su questo computer il mouse non è abbinato al ricevitore. Non provato: collegamento e comandi tramite il ricevitore.

## Fase 2 (31 dicembre 2026)

Stesso ambiente della fase 1. Servizio `unixlogicd` con la configurazione di esempio, salvo dove indicato.

| Prova | Esito |
| --- | --- |
| Avanti e indietro, premuti e tenuti premuti | Il volume sale e scende e si ferma al rilascio; 5% a scatto, il passo di Omarchy |
| Pollice premuto e rilasciato | Apre il menu di Omarchy |
| Pollice con movimento a destra e a sinistra | Workspace successivo e precedente, anche vuoti come con il touchpad |
| Rotella del pollice con azioni (volume) | Funziona nei due versi; sensibilità giusta per Fabio |
| Mouse spento con "indietro" premuto | Il volume si ferma; alla riaccensione tutto riprende da solo |
| Configurazione errata | Messaggio con riga e azione sbagliata; le impostazioni valide restano attive |
| DPI non disponibile (1234) | Rifiutato con l'elenco dei valori possibili |
| Scrittura di DPI 1600, soglia SmartShift 25, rotella libera, rotelle invertite | Rilette dal mouse |
| Arresto con SIGTERM e SIGINT | Stato del mouse identico a prima, confrontando tutte le letture |
| Servizio systemd: avvio, arresto, `kill -9` | Riparte da solo; all'arresto il pollice è restituito |
| Seconda copia del servizio | Rifiutata |

### Osservazioni

- Appena il mouse torna, il nodo hidraw può rispondere "permesso negato" per un attimo: il servizio riprova.
- Un solo gesto per pressione: per cambiare più workspace si ripete il gesto.

### Non provato

- La nostra regola udev su un sistema senza Solaar: controllata solo la sintassi.
- Avvio automatico all'accesso.
- Sospensione del computer con il servizio attivo.
- Effetto percepito di rotella libera, soglia SmartShift e inversione: verificati solo i valori letti dal mouse.
- Azioni mute, multimedia, `key:`, `command:` e `workspace:N`; gesti in alto e in basso; pulsanti rotellina e superiore.
- Ripristino dopo `kill -9` di DPI e rotelle: i valori originali vanno persi con il processo.

## Fase 3 (31 dicembre 2026)

Stesso ambiente, con il pannello sulla barra di Omarchy e il servizio avviato da systemd.

| Prova | Esito |
| --- | --- |
| Profilo per Brave con avanti e indietro predefiniti | In Brave navigano tra le pagine, nelle altre finestre regolano il volume |
| Cambio di finestra con "indietro" premuto | Il volume si ferma al rilascio |
| Pannello: velocità | Il puntatore cambia subito; valore salvato nel file con i commenti intatti |
| Pannello: rotella Scatti, SmartShift, Libera | Effetto sentito sulla rotella e salvato |
| Pulsante superiore con il pannello aperto | La scelta si aggiorna da sola, tra Libera e SmartShift (o Scatti, se era la scelta salvata) |
| Cavo collegato e scollegato | Il fulmine compare e scompare |
| Mouse spento e riacceso | La barra mostra "assente", poi di nuovo la percentuale |
| Servizio fermato e riavviato | La barra mostra "errore", poi si ricollega da sola |
| DPI non disponibile | Rifiutato prima di scrivere il file |
| Tema | Colori del tema attivo; tema chiaro guardato solo in anteprima |

### Osservazioni

- `openlogi-hidpp` segnala il passaggio tra scatti e rotella libera (`0x2121`, evento 1): il pannello lo usa per restare aggiornato.
- Le web app hanno una classe propria (`brave-web.whatsapp.com__-Default`), quindi non seguono il profilo del browser.

### Non provato

- Notifica di batteria scarica: solo test automatici. Notifica di carica completa: non confermata sul computer.
- Nome del profilo nel pannello mentre Brave è attivo: visto solo in anteprima.
- Barra verticale, più schermi, testi in italiano (Omarchy è in inglese).
- Sospensione del computer e avvio automatico dopo un riavvio.

## Fase 4: finestra (31 dicembre 2026)

Finestra avviata con `quickshell -p app`, servizio vero e mouse collegato via Bluetooth. Prove fatte con Fabio.

| Prova | Esito |
| --- | --- |
| Apertura, disegno e collegamento al servizio | Riuscita, con i dati veri del mouse |
| Fluidità: ridimensionare, cambiare pagina, scorrere | Giudicata fluida da Fabio; nessuna misura |
| Cambiare un'azione e un gesto | Valgono subito sul mouse |
| Annulla e Ctrl+Z | Il file torna identico all'originale, commenti compresi |
| Velocità e rotella | Valgono subito; la velocità cambiata dal pannello si aggiorna nella finestra |
| Profilo per Telegram: creato, provato, tolto | L'azione vale solo in Telegram; tolto il profilo, il file torna identico |
| Servizio fermato a finestra aperta | La barra mostra "errore"; un clic lo riavvia, poi barra e finestra si ricollegano da sole |
| Cambio di tema a finestra aperta | I colori cambiano da soli, dopo la correzione qui sotto |
| Uso da tastiera | Riuscito |
| Chiusura | Il processo termina |

### Corretto

La finestra cercava il tema in `~/.config/omarchy/current`, che in Omarchy 4.6.3 non esiste, e usava i colori predefiniti. Il percorso giusto è `~/.local/state/omarchy/current`. A ogni cambio Omarchy sostituisce la cartella del tema, quindi si sorveglia `theme.name`, scritto subito dopo.

### Da correggere in `app/ui/`

Punti 1-6 corretti nella PR #12 e riprovati sul computer: vedi "Seconda prova". Il punto 7 è nella PR #10.

1. **Passare da Gesti ad Azione cancella tutti i gesti, senza conferma.** Pulsanti, Pollice con dei gesti, clic su "Azione": nel file resta solo l'azione del clic, e tornando a "Gesti" le direzioni sono perse. "Annulla" li recupera solo finché la finestra è aperta. Durante le prove i gesti di Fabio sono spariti così un secondo dopo l'apertura, probabilmente per un clic involontario: in sette aperture di controllo la finestra non ha chiesto modifiche da sola.
2. **Cornice tagliata nelle schede dei profili.** Aggiungere un profilo e guardare la sua scheda: la cornice sporge di 4 px (`Control.qml`) e l'area delle schede la taglia (`clip` in `Header.qml`).
3. **Nome tecnico del profilo.** Aggiungendo `org.telegram.desktop` la scheda dice "Org-telegram-desktop".
4. **La classe della finestra va scritta a mano, senza controllo.** Con "Telegram" si crea un profilo che non si attiva mai, senza avvisi. Meglio un elenco delle applicazioni aperte.
5. **"Muto" è ambiguo.** Silenzia tutto il computer, mentre in un profilo ci si aspetta l'applicazione. Proposta: chiamarlo "Muto generale".
6. **"Predefinita (predefinita)"** compare per il pollice nell'elenco delle azioni.
7. **Disegno del mouse da affinare**, su richiesta di Fabio.

### Seconda prova (1 gennaio 2027)

Con le correzioni della PR #12.

| Prova | Esito |
| --- | --- |
| Il + elenca le applicazioni aperte (`app/OpenApps.qml`) | Riuscita |
| Profilo scelto dall'elenco, provato e tolto | Riuscita; il file torna identico all'originale |
| Da Gesti ad Azione | Elenca i gesti che si perdono e chiede conferma; tornando a Gesti ricompaiono |
| Cornice da tastiera su schede e pagine | Intera |
| Mouse spento e riacceso a finestra aperta | Avviso e ritorno automatico |
| Servizio fermato a finestra aperta | Mostra "servizio fermo"; "Riavvia il servizio" lo riavvia e la finestra si ricollega |
| Pannello della barra con due schermi | Si apre subito dallo schermo dove si fa clic |
| File con errori a finestra aperta | L'errore si vede e le modifiche sono rifiutate. L'avviso restava anche a file riparato: corretto in `app/Service.qml` |
| Tasto (`CTRL+T` in Firefox) e workspace | Funzionano, ma solo con la correzione del punto 1 qui sotto, applicata a una copia |

### Terza prova: Cruscotto e plugin (1 gennaio 2027)

Hyprland, servizio e mouse veri. La finestra è quella della PR #16, che contiene la #15.

| Prova | Esito |
| --- | --- |
| Panoramica e mouse nuovo | Si vedono, con i dati veri del mouse |
| Colori del tema | Giusti con Kanagawa e Tokyo Night |
| Fluidità | Giudicata fluida da Fabio; nessuna misura |
| "Esegui comando" (`notify-send Prova`) | Il comando parte a ogni pressione |
| "Pagina del menu" (`system`) | Il menu si apre |
| "Tasto" e "Vai al workspace" | Non rifatti sul mouse con questa versione: provati nella seconda prova con la stessa correzione, qui coperti dai test |

Plugin della PR #13, poi combinato in locale con la #16 (nessun conflitto, 71 test della finestra riusciti):

| Prova | Esito |
| --- | --- |
| `omarchy plugin remove`, poi `omarchy plugin add --enable` da una copia locale del branch | Riuscita; l'icona riparte dalla posizione predefinita |
| Finestra aperta con `summon`, nel processo della barra | Si apre, con i colori del tema |
| Pannello dalla barra, finestra dal pannello, riga di un pulsante, chiusura | Provati da Fabio: "sembra ok"; nessun errore nuovo nel registro della barra |

Osservazioni:

- **Dopo un aggiornamento del plugin serve `omarchy restart shell`.** Senza, la barra usa il disegno nuovo con i file QML vecchi. Nel README della #13 il passaggio manca.
- **Il pannello della barra mostra ancora il mouse a linee**, diverso da quello della finestra: con la #16 `plugin/mouse.svg` e le tinte in `plugin/MouseDrawing.qml` restano quelli vecchi.
- Nel registro della barra compare `QString::arg: Argument missing` all'avvio e alla ricarica: il suggerimento "servizio fermo" riceve una percentuale che non usa. Nessun effetto visibile.
- Le notifiche, comprese quelle della batteria, richiedono il componente Notifiche di Omarchy attivo. Su questo computer era disattivato e `notify-send` falliva; riattivato, l'errore non c'è più.

Non provato: installazione dall'indirizzo di GitHub, pacchetto AUR e regola udev, barra verticale, servizio non installato, avvisi di batteria.

### Quarta prova: pannello della barra (1 gennaio 2027)

Hyprland, servizio e mouse veri, schermo del portatile. Plugin installato da GitHub nella versione di `main` (#18), poi con le due correzioni qui sotto.

| Prova | Esito |
| --- | --- |
| Installazione dall'indirizzo di GitHub, poi `omarchy restart shell` | Riuscita; l'icona resta al suo posto |
| `QString::arg: Argument missing` nel registro della barra | Non compare più |
| Altezza del pannello | "Apri le impostazioni" era tagliato in basso. Corretto: su schermi bassi i riquadri sono più compatti e, se non basta, il pannello scorre. Ora si vede tutto |
| Cursore della velocità | Il mouse cambia velocità, ma al rilascio il cursore tornava per un attimo al valore vecchio. Corretto e riprovato: resta dove lo si lascia |
| Rotella: sempre a scatti, libera, SmartShift | Riuscita; il servizio riporta i tre cambi |
| Clic su un pulsante dell'elenco | La finestra si apre con quel pulsante già selezionato |
| "Apri le impostazioni" | La finestra si apre |

Non provato: scorrimento del pannello con un messaggio d'errore, pannello corretto su uno schermo più alto, barra verticale.

### Ancora da correggere in `app/ui/`

Punti 1 e 2 corretti dopo questa prova, ciascuno con un test che prima falliva: **da riprovare sul computer**.

1. **"Tasto o combinazione", "Esegui comando", "Vai al workspace" e "Pagina del menu" non si possono usare.** Scegliere Avanti, poi una delle quattro voci: il campo di testo non si apre. In `Editor.qml`, `open: root.pending === modelData` confronta due copie dello stesso elemento, mai uguali. Basta confrontare il tipo: `root.pending !== null && root.pending.kind === modelData.kind`. Riprodotto con `QtTest` per tutte e quattro; con quella riga si aprono tutte. Manca un test.
2. **La barra delle pagine si sposta.** A finestra stretta, passando a Easy-Switch o Impostazioni l'intestazione scende da 108 a 64 px (`Header.qml`) e le icone salgono sotto il puntatore. Proposta: altezza fissa, con "Vale per tutte le applicazioni" al posto dei profili.
3. **Disegno del mouse non definitivo.** Fabio ha visto quello a linee della PR #10 e chiede altre proposte.

### Non provato

- "Esegui comando" e "Pagina del menu" sul mouse vero.

## Fase 5: plugin e pacchetto (31 dicembre 2026)

Prove **senza mouse e senza Hyprland**, in un ambiente di prova: la vera shell di Omarchy (ramo `quattro`, commit `3ea055a`) con Quickshell 0.3.2 e Qt 6.12.1 dentro Sway, e un servizio simulato.

| Prova | Esito |
| --- | --- |
| `omarchy plugin validate` sulla repository | Valida |
| Icona e pannello nella barra | Compaiono, con "Apri le impostazioni" in fondo |
| Finestra aperta dal pannello e con `summon` | Si apre con il pulsante chiesto già selezionato |
| Chiusura dalla finestra, e con `toggle` | Si chiude; barra e shell restano in funzione |
| Finestra richiamata da un altro workspace | Passa in quello attivo |
| Servizio non installato (`systemctl` simulato, uscita 5) | Il pannello lo dice e rimanda alla guida |
| Barra verticale a sinistra | Il pannello si apre; "errore" usciva dal bordo, ora è "!" |
| Test della finestra | 55 riusciti |
| `makepkg` in un contenitore Arch | Pacchetto creato, test del servizio riusciti; tag simulato e dipendenze non installate da pacman |

### Non provato

- Tutto questo su Hyprland, con il mouse vero e il servizio del pacchetto.
- Clic veri sul pannello: nell'ambiente di prova i comandi sono stati chiamati direttamente.
- Installazione e rimozione del pacchetto, regola udev compresa.
- Fluidità della finestra ora che condivide il processo della barra.

## Fase 5: inglese e italiano (1 gennaio 2027)

Prove **senza mouse e senza Hyprland**, nello stesso ambiente di prova: la vera shell di Omarchy in Sway, con un servizio simulato.

| Prova | Esito |
| --- | --- |
| Pannello e finestra senza lingua scelta | In inglese |
| Lingua cambiata in italiano e di nuovo in inglese, a finestra aperta | I testi cambiano subito, senza riavvio |
| Test della finestra, con le dimensioni provate in entrambe le lingue | Riusciti; nessuna sovrapposizione |
| `unixlogicctl` nelle due lingue: aiuto, `check` con un errore e con un file valido | Testi giusti in entrambe |

### Non provato

- Le notifiche della batteria e gli errori del servizio vero in inglese.
- Tutto questo sul computer di Fabio.

### Prova sul computer di Fabio

Plugin con le PR #19, #20 e #21 insieme, Omarchy in inglese, mouse vero. Il servizio è ancora quello precedente alla #19.

| Prova | Esito |
| --- | --- |
| Pannello della barra | In inglese, con "Bluetooth, channel 2" e "Open settings" per intero |
| "Collegato al computer 2" e "Bluetooth, computer 2" | Sembrava il computer numero 2: ora "canale 2" |
| "about" sotto la percentuale della batteria | Tolto, come "circa" in italiano: resta la percentuale |
| Registro della barra dopo il riavvio | Nessun errore nuovo |

Le sei pagine della finestra in inglese, disegnate a parte con dati simulati a 1256 e 640 px di larghezza: nessun testo tagliato, sovrapposto o in italiano.

Non provato: le pagine della finestra vera in inglese, il pannello dopo aver tolto "about", la notifica di batteria scarica.

## Fase 5: pacchetto 0.1.0 (1 gennaio 2027)

Omarchy in inglese, mouse vero, plugin e README di `main`. Ricetta della PR #23, che scarica il tag `v0.1.0`: con quella di `main` `makepkg` si ferma (punto 1). Solaar disinstallato prima di iniziare; programmi in `~/.local/bin` e unità in `~/.config/systemd/user` tolti.

| Prova | Esito |
| --- | --- |
| `makepkg -si` | Pacchetto creato e installato, test del servizio riusciti |
| Avvio con `systemctl --user enable --now unixlogicd` | Attivo da `/usr/bin` con l'utente normale; trova il mouse, messaggi in inglese, configurazione invariata |
| Mouse spento e riacceso | Si ricollega; il permesso viene dalla regola del pacchetto, senza Solaar |
| Pannello e finestra in inglese, con il servizio nuovo | Provati da Fabio, tutte e sei le pagine: "ok" |
| Barra verticale a sinistra | Il pannello si apre, "ok" per Fabio. "!" con il mouse rosso se manca il servizio |
| Rimozione del plugin, del servizio e del pacchetto | Non restano file, processi o unità; mouse ripristinato, `~/.config/unixlogic` conservata |
| Mouse riacceso senza regola, poi reinstallazione | Il permesso arriva con l'installazione, senza `udevadm trigger`: ci pensa `pacman` |
| Plugin reinstallato da GitHub | Riuscito, nessun errore nuovo nel registro della barra |

Osservazioni:

1. **Con `rustup` la ricetta di `main` non parte:** `rust>=1:1.100` non è soddisfatto. Corretto nella PR #23.
2. **`makepkg -si` installava anche `unixlogic-mx-debug`**, che il comando di rimozione del README lasciava sul computer. Corretto nella PR #23; la reinstallazione è fatta con un solo pacchetto.
3. **Nella barra verticale "100%" è troppo largo:** il simbolo % tocca il bordo. Da correggere.

Dopo un riavvio del computer, senza Solaar: il pulsante del volume funziona, quindi il permesso di `/dev/uinput` resta. All'inizio la barra diceva "away": il mouse si è collegato appena Fabio l'ha mosso.

Non provato: la notifica di batteria scarica, l'aggiornamento del pacchetto.

## Fase 5: pacchetto 0.1.1, correzioni chieste dal revisore (2 gennaio 2027)

Prove **senza mouse**, in un contenitore Arch e con i test automatici.

| Prova | Esito |
| --- | --- |
| `makepkg` con il commit e il checksum scritti nella ricetta | Pacchetto creato, test riusciti; dipendenze non controllate da pacman |
| Lo stesso con un checksum sbagliato | Si ferma prima di compilare |
| Comando del README con i file giusti | Il controllo passa |
| Collegamenti muti, lenti o oltre il limite; chi non legge gli aggiornamenti | Chiusi o rifiutati, e i comandi degli altri funzionano (test in `server.rs`) |

### Non provato

- Il servizio 0.1.1 con il mouse vero, la barra e la finestra.
- L'aggiornamento del pacchetto dalla 0.1.0.
