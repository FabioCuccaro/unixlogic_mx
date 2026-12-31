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
- Clic su "errore" per riavviare il servizio.
- Nome del profilo nel pannello mentre Brave è attivo: visto solo in anteprima.
- Barra verticale, più schermi, testi in italiano (Omarchy è in inglese).
- Cambio di tema con il pannello già caricato.
- Sospensione del computer e avvio automatico dopo un riavvio.
