# Piano di sviluppo

Obiettivo: gestire su Omarchy un MX Master 3S via Bluetooth come con Logi Options+, con un'interfaccia fluida e integrata nel desktop.

Studio completo: [UnixLogic MX: progetto e fattibilità](https://claude.ai/artifact/SqUs7qcbLL93C1mi3dxH4s) (documento privato di Fabio).

## Requisiti

Dallo screenshot di Options+:

- azione a scelta per rotellina, pulsante superiore, avanti, indietro, pollice e rotella del pollice;
- gesti: tenere premuto un pulsante e muovere in quattro direzioni;
- DPI, rotella a scatti o libera, SmartShift, direzione di scorrimento;
- profili diversi per applicazione;
- batteria, Easy-Switch.

Dalla prova di Mouse Master, che a Fabio non è bastato:

- finestra senza lag;
- stato **in carica** visibile, non solo la percentuale;
- disegno del mouse sempre visibile.

Prima si completa il 3S via Bluetooth. Il ricevitore USB e altri mouse Logitech vengono dopo, nella fase 6, ma il codice va predisposto da subito.

Fuori ambito: Flow, tastiere, altre marche, macOS e Windows.

## Architettura

```text
 Widget barra (QML)   Finestra (Qt 6/QML)   Riga di comando
          \                  |                  /
           +---- socket locale, righe JSON ----+
                             |
              unixlogicd (Rust, systemd --user)
               /             |              \
     mouse (hidraw)   finestra attiva    uinput, comandi
                        (Hyprland)
```

| Parte | Scelta |
| --- | --- |
| Servizio e riga di comando | Rust, workspace Cargo |
| Protocollo | `openlogi-hidpp` (0BSD), confermato in fase 1 |
| Configurazione | TOML in `~/.config/unixlogic/config.toml`, con `serde` e `toml` |
| Messaggi | JSON con `serde_json`, socket in `$XDG_RUNTIME_DIR` con permessi `0600` |
| Widget | plugin di Omarchy (versione 4 o successiva) |
| Finestra | Qt 6/QML, caricata dalla shell di Omarchy come `panel` del plugin, senza motore web |

```text
crates/hid/      comunicazione con il mouse
crates/core/     gesti, profili, configurazione: nessun accesso all'hardware
crates/daemon/   unixlogicd
crates/cli/      unixlogicctl
app/             finestra
manifest.json    il plugin: la repository intera
plugin/          widget per Omarchy
packaging/       udev, systemd, AUR
```

Regole:

- Il servizio è l'unico a parlare con il mouse.
- Ciò che è specifico del 3S (identificativo, nomi e posizione dei pulsanti, disegno) sta in una descrizione del modello, non sparso nel codice.
- Le funzioni disponibili si chiedono al mouse; finestra e pannello mostrano solo quelle presenti.
- Il tipo di collegamento e l'indice dispositivo (`0xFF` via Bluetooth, da 1 a 6 con un ricevitore) sono parametri, mai costanti nel resto del codice.
- `core` non dipende dall'hardware, così gesti e profili si provano con test automatici.
- Il mouse si legge a eventi: niente attese fisse in un ciclo. Gli eventi ricevuti durante una richiesta si mettono in coda.
- Ogni azione gestisce pressione **e** rilascio, così tenendo premuto "avanti" il volume continua a salire.
- Le impostazioni si riapplicano a ogni riconnessione, perché il mouse dimentica la cattura quando si spegne.
- Ciò che dipende da Hyprland o Omarchy sta in un solo modulo.

### Cosa riusare da omarchy-logi

| File | Uso |
| --- | --- |
| `udev/60-omarchy-logi.rules` | da adattare; il numero deve restare sotto 73 |
| `src/hyprland.rs` | lettura della finestra attiva |
| `src/hidpp.rs` | solo i comandi delle singole funzioni, come riferimento |
| `src/cids.rs` | nomi dei pulsanti |
| `BarWidget.qml`, `manifest.json` | struttura del plugin |

Da non riprendere: ciclo degli eventi, parser JSON e TOML scritti a mano, invio dei tasti.

## Fasi

Stato: `da fare`, `in corso`, `fatta`.

### Fase 1. Prova sul mouse reale (fatta)

Richiede il computer di Fabio. Un programma da terminale, `unixlogic-probe`, che:

1. trova il 3S ed elenca funzioni e pulsanti;
2. legge batteria, stato di carica e DPI;
3. cattura il pollice e stampa pressione, rilascio e movimenti;
4. restituisce il pulsante all'uscita.

Fatta quando:

- [x] i valori in `PROTOCOLLO.md` sono confermati o corretti (quelli non provati sono segnati);
- [x] lo stato cambia collegando e scollegando il cavo di ricarica;
- [x] la cattura riprende dopo una sospensione del mouse e dopo spegnimento e riaccensione;
- [x] dopo Ctrl+C il pulsante torna normale;
- [x] è deciso se usare `openlogi-hidpp`, con il motivo scritto qui.

Risultati e versioni in [PROVE.md](PROVE.md).

**Decisione: usare `openlogi-hidpp`, bloccato alla 0.9.1.** Copre le funzioni che servono, separa risposte ed eventi senza perderli e ha retto a tutte le prove. Limiti:

- non riconosce da solo il 3S via Bluetooth (pagina d'uso `0xFF43`): lo dichiara il nostro trasporto in `crates/hid`;
- lettura di hidraw, ricerca del mouse e riconnessione restano a noi;
- è giovane e richiede Rust 1.100: si aggiorna solo ripetendo le prove. Nella fase 2 va usato solo dentro `crates/hid`, così si può sostituire (oggi lo usa anche `unixlogic-probe`).

### Fase 2. Servizio (fatta)

Configurazione, azioni, gesti, rotelle, DPI, SmartShift, `unixlogicctl`, unità systemd e regola udev.

Azioni: tasto o combinazione, comando, volume, multimedia, workspace, menu di Omarchy, nessuna, predefinita.

Fatta quando:

- [x] avanti e indietro regolano il volume, anche tenuti premuti;
- [x] pollice con movimento a sinistra e a destra cambia workspace;
- [x] un file di configurazione errato dà un messaggio chiaro e resta attiva l'ultima configurazione valida;
- [x] fermando il servizio il mouse torna come prima;
- [x] gesti, profili e configurazione hanno test automatici.

Risultati in [PROVE.md](PROVE.md). Scelte da conoscere:

- volume e multimedia passano da una tastiera virtuale (`uinput`), quindi ripetizione e indicatore a schermo sono quelli di Omarchy;
- un'impostazione assente dal file non viene toccata; quelle cambiate tornano al valore originale quando si tolgono o il servizio si ferma;
- i profili si leggono e si controllano, ma il cambio in base alla finestra arriva con la fase 3;
- senza mouse il servizio lo cerca una volta al secondo; con il mouse collegato lavora solo a eventi.

### Fase 3. Profili e widget (fatta)

Cambio profilo in base alla finestra attiva e pannello nella barra, come in [INTERFACCIA.md](INTERFACCIA.md).

Fatta quando:

- [x] il profilo cambia passando da un'applicazione all'altra;
- [x] il widget mostra quando il mouse è in carica;
- [x] il widget segnala se il servizio è fermo o il mouse è scollegato;
- [x] il widget segue il tema attivo.

Risultati in [PROVE.md](PROVE.md). Scelte da conoscere:

- il pannello riceve lo stato dal servizio a ogni cambiamento (comando `watch`), senza interrogarlo di continuo;
- velocità e rotella cambiate dal pannello si salvano nel file mantenendo i commenti; se il profilo attivo ha già quel valore cambia lì, altrimenti nella base;
- se un pulsante è premuto, il cambio di profilo aspetta il rilascio: un pulsante restituito al mouse mentre è premuto non segnalerebbe più il rilascio;
- le notifiche di batteria scarica e carica completa le manda il servizio, una volta per ciclo;
- dopo una modifica ai file secondari del plugin serve `omarchy restart shell`.

### Fase 4. Finestra (in corso)

Finestra con il mouse al centro, come in [INTERFACCIA.md](INTERFACCIA.md). Il layout è approvato; l'aspetto grafico va rifinito con Fabio in questa fase.

Fatta quando:

- [x] si apre e si usa senza lag sul computer di Fabio;
- [ ] il disegno del mouse è sempre visibile;
- [x] ogni modifica vale subito e si può annullare;
- [x] tutto si raggiunge da tastiera.

Provata sul computer di Fabio: risultati e difetti da correggere in [PROVE.md](PROVE.md).

### Fase 5. Distribuzione (in corso)

Pacchetto AUR, plugin installabile con `omarchy plugin add`, guida all'uso e alla disinstallazione. Requisiti e passi in [MARKETPLACE.md](MARKETPLACE.md).

Fatta quando:

- [x] la repository è un plugin valido, con licenza, README e anteprima;
- [x] la finestra si apre dal plugin, senza un secondo processo Quickshell;
- [x] il pacchetto del servizio si costruisce;
- [ ] installazione, uso e rimozione sono provati sul computer di Fabio seguendo il README;
- [ ] finestra e messaggi del servizio sono anche in inglese;
- [ ] pacchetto su AUR e plugin nel catalogo, solo su richiesta di Fabio.

### Fase 6. Ricevitore USB e altri modelli (da fare)

Prima il 3S di Fabio con il suo ricevitore USB, poi altri mouse Logitech con HID++ 2.0. Ogni modello nuovo richiede la sua descrizione, il suo disegno e una prova su un mouse vero.

Fatta quando:

- [ ] è annotato in `PROVE.md` il tipo di ricevitore di Fabio, senza numero di serie;
- [ ] il 3S si trova tramite il ricevitore e si leggono funzioni, pulsanti, batteria e DPI;
- [ ] cattura, gesti e restituzione dei pulsanti funzionano come via Bluetooth;
- [ ] la cattura riprende dopo aver spento e riacceso il mouse, e dopo aver tolto e rimesso il ricevitore;
- [ ] passando dal Bluetooth al ricevitore restano le stesse impostazioni;
- [ ] un modello non riconosciuto dà un messaggio chiaro e non viene modificato.

## Chi fa cosa

| Lavoro | Dove |
| --- | --- |
| Fase 1 e ogni prova con mouse, barra o finestra | Claude Code sul computer di Fabio |
| `crates/core`, test, revisione, documentazione | anche una sessione senza accesso al mouse |

Una fase ha un solo responsabile alla volta. La fase 2 parte dopo l'esito della fase 1; il lavoro su `crates/core` può procedere in parallelo su un proprio branch.

## Da decidere

- [x] Licenza del progetto: MIT (Fabio, 31 dicembre 2026).
- [x] Versione di Omarchy installata: 4.6.3, adatta al widget.
