# Interfaccia

Scelta di Fabio (31 dicembre 2026): **finestra con il mouse al centro** più **pannello nella barra**. Il layout è approvato. L'aspetto grafico è una bozza **da rifinire** nella fase 4.

Le immagini usano dati di esempio e il tema Tokyo Night.

## Pannello nella barra (fase 3)

![Pannello](interfaccia/pannello.png)

Serve ogni giorno. Dall'alto: disegno del mouse, batteria e carica; profilo attivo e se è automatico; velocità; modalità della rotella; riepilogo dei pulsanti; apertura della finestra.

Un clic su un pulsante del riepilogo apre la finestra con quel pulsante già selezionato. Se la fase 4 non è pronta, il comando della finestra resta nascosto.

![Stati dell'icona](interfaccia/stati.png)

| Stato | Icona |
| --- | --- |
| Normale | percentuale |
| In carica | fulmine, percentuale, colore verde |
| Batteria scarica | colore di avviso e una notifica |
| Scollegato | "assente" |
| Servizio fermo | "errore"; un clic lo riavvia |

Lo stato non è mai affidato al solo colore: c'è sempre un simbolo o una parola.

## Finestra (fase 4)

![Finestra](interfaccia/finestra.png)

- **In alto:** nome del mouse, profili per applicazione, aggiunta di un'applicazione, batteria e carica.
- **A sinistra:** Pulsanti, Puntamento, Scorrimento, Easy-Switch, Impostazioni.
- **Al centro:** disegno del mouse, sempre visibile, con l'azione di ogni pulsante collegata al suo punto.
- **A destra:** editor del pulsante selezionato. "Azione" mostra un elenco; "Gesti" mostra quattro direzioni e il clic.

Comportamento:

- premere un pulsante sul mouse vero lo seleziona nella finestra (non per sinistro e destro);
- ogni modifica vale subito e Ctrl+Z la annulla;
- tutto si raggiunge da tastiera;
- i colori vengono dal `colors.toml` del tema Omarchy attivo, senza valori fissi nel codice. Va provata anche con un tema chiaro.

## Disegno del mouse

[`interfaccia/mouse.svg`](interfaccia/mouse.svg) è un disegno originale, non derivato da immagini Logitech. I colori del file sono quelli di Tokyo Night: nell'app ogni tinta è una miscela di `foreground` e `background` del tema.

Centro dei comandi nel riquadro di 320 × 460:

| Comando | x | y |
| --- | --- | --- |
| Rotellina | 186 | 98 |
| Pulsante superiore | 186 | 169 |
| Rotella del pollice | 92 | 222 |
| Avanti | 77 | 271 |
| Indietro | 69 | 300 |
| Pollice | 66 | 356 |

## Da rifinire

- [ ] Fedeltà e resa del disegno del mouse
- [ ] Icone, spaziature e proporzioni, confrontate con i pannelli di Omarchy
- [ ] Pagine Puntamento, Scorrimento, Easy-Switch e Impostazioni, non ancora disegnate
- [ ] Finestra stretta o affiancata ad altre
