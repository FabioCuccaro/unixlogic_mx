# Protocollo del mouse

Riferimento per HID++ 2.0 sull'MX Master 3S (Bluetooth `046D:B034`). I valori vengono da fonti pubbliche; la colonna "Verifica" e le note indicano cosa è stato controllato sul mouse di Fabio nella fase 1. Dettagli in [PROVE.md](PROVE.md).

Fonti: [rapporto di Solaar su un 3S](https://raw.githubusercontent.com/pwr-Solaar/Solaar/master/docs/devices/MX%20Master%203S%20B034.text), [codice di Solaar](https://github.com/pwr-Solaar/Solaar/tree/master/lib/logitech_receiver), [omarchy-logi, commit 43506a0](https://github.com/cfarfan/omarchy-logi/tree/43506a00e35ceb4c70352abb3b27a9aaf319ef96), [documentazione Logitech](https://github.com/Logitech/cpg-docs).

## Messaggi

Un messaggio lungo è di 20 byte: `0x11`, indice dispositivo, indice funzione, `(comando << 4) | id software`, 16 byte di parametri.

- Via Bluetooth il 3S dichiara **solo** il messaggio lungo, sotto la pagina d'uso HID `0xFF43` (non `0xFF00`). I messaggi corti (`0x10`) non esistono.
- L'indice dispositivo è `0xFF` via Bluetooth, da 1 a 6 con un ricevitore.
- L'indice di una funzione cambia da un mouse all'altro. Si ottiene interrogando la funzione radice `0x0000`, sempre all'indice 0, con comando 0 e il codice cercato.
- L'id software non è mai 0. Un messaggio con id 0 è un evento spontaneo del mouse.
- Mentre si attende una risposta possono arrivare eventi: vanno messi in coda, non scartati.
- Un errore ha `0xFF` al posto dell'indice funzione.

## Funzioni

| Codice | Funzione | Lettura | Scrittura | Verifica |
| --- | --- | --- | --- | --- |
| `0x1004` | Batteria | comando 1: percentuale nel byte 0, livello nel byte 1, stato nel byte 2, alimentazione esterna nel byte 3; evento 0 con gli stessi byte | – | lettura ed evento |
| `0x1B04` | Pulsanti | comando 0: quanti; comando 1: descrizione; comando 2: stato della cattura | comando 3: cattura | lettura; cattura di pollice, avanti e indietro |
| `0x2201` | DPI | comando 2, parametro sensore 0; valore nei byte 1-2 | comando 3: sensore, DPI in 2 byte | lettura e scrittura |
| `0x2110` | SmartShift | comando 0: modalità, soglia, soglia predefinita | comando 1: modalità, soglia | lettura e scrittura |
| `0x2121` | Rotella | comando 1; bit `0x04` = invertita; evento 1: passaggio tra scatti e libera | comando 2 | lettura, scrittura ed evento 1 |
| `0x2150` | Rotella del pollice | comando 1; byte 0 = cattura, byte 1 bit 0 = invertita | comando 2; evento 0: rotazione nei byte 0-1, con segno | lettura, scrittura ed evento |
| `0x1814` | Cambio computer | comando 0: numero e computer attuale (da 0) | comando 1, senza risposta | lettura |
| `0x1815` | Nomi dei computer | comandi 1 e 3 | – | presente, non letta |
| `0x1D4B` | Stato della connessione | evento alla riconnessione | – | presente, evento mai ricevuto |

Stato batteria: 0 in scarica, 1 in carica e 3 carica completa, confermati. 2 in carica quasi piena: mai visto, nemmeno in una carica dal 50% al 100%. Il livello (byte 1) vale `Full` già dal 55%.
DPI: da 200 a 8000 a passi di 50.
Modalità SmartShift: 1 rotella libera, 2 a scatti. Nella scrittura va sempre indicata la modalità: il mouse ripete il valore ricevuto e `openlogi-hidpp` rifiuta lo 0 ("non cambiare"). Il 3S ha `0x2110`, confermato; altri modelli MX usano `0x2111`.

## Pulsanti del 3S

| Codice | Pulsante | Catturabile |
| --- | --- | --- |
| `0x0050`, `0x0051` | Sinistro, destro | No |
| `0x0052` | Rotellina | Sì |
| `0x0053` | Indietro | Sì |
| `0x0056` | Avanti | Sì |
| `0x00C3` | Pollice | Sì |
| `0x00C4` | Superiore | Sì |
| `0x00D7` | Virtuale, nessun tasto fisico | Sì |

Confermato sul mouse: tutti quelli catturabili dichiarano di saper inviare anche i movimenti ("raw XY"), quindi ognuno può avere i gesti.

## Cattura e gesti

Comando 3 di `0x1B04`: codice del pulsante in 2 byte, poi un byte di opzioni. Ogni opzione ha accanto il suo bit "valido", che va sempre impostato.

| Opzioni | Effetto |
| --- | --- |
| `0x03` | cattura il pulsante |
| `0x33` | cattura il pulsante e i movimenti |
| `0x22` | restituisce pulsante e movimenti al mouse |

Eventi:

- comando 0: elenco fino a 4 codici dei pulsanti premuti **in questo momento**. Pressione e rilascio si ricavano dal confronto con l'elenco precedente.
- comando 1: spostamento `dx`, `dy`, due interi con segno da 16 bit (big endian). Mentre arrivano questi eventi il puntatore sta fermo. Destra e basso sono positivi. Il primo dopo una pressione può essere un salto anomalo: vedi [PROVE.md](PROVE.md).

La cattura è rimasta attiva dopo 11 minuti di inattività senza cavo e circa 3 ore e mezza in carica, mentre spegnendo il mouse si perde. `0x33` e `0x22` sono confermati sul pollice; `0x03` su avanti e indietro (inviato come `0x23`, che esclude i movimenti).
