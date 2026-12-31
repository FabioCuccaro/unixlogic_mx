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
