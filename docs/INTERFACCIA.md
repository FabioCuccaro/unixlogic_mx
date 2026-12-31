# Interfaccia

Scelta di Fabio (31 dicembre 2026): **finestra con il mouse al centro** più **pannello nella barra**. Il layout è approvato. L'aspetto è stato rifinito con Fabio lo stesso giorno: ha chiesto più profondità; restano possibili ritocchi.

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
| Carica completa (stato 3 del mouse) | come in carica, più una notifica |
| Batteria scarica | colore di avviso e una notifica |
| Scollegato | "assente" |
| Servizio fermo | "errore"; un clic lo riavvia |

La percentuale non è precisa: accanto ci sono quattro tacche e, dove c'è spazio, la parola "circa".

Lo stato non è mai affidato al solo colore: c'è sempre un simbolo o una parola.

## Finestra (fase 4)

![Finestra](interfaccia/finestra.png)

- **In alto:** nome del mouse, profili per applicazione, aggiunta di un'applicazione, batteria e carica.
- **A sinistra:** Pulsanti, Puntamento, Scorrimento, Easy-Switch, Impostazioni.
- **Al centro:** disegno del mouse, sempre visibile, con l'azione di ogni pulsante collegata al suo punto.
- **A destra:** editor del pulsante selezionato. "Azione" mostra un elenco; "Gesti" mostra quattro direzioni e il clic.

| Pagina | Immagine |
| --- | --- |
| Puntamento | [puntamento.png](interfaccia/puntamento.png) |
| Scorrimento | [scorrimento.png](interfaccia/scorrimento.png) |
| Easy-Switch, con la conferma prima di cambiare computer | [easy-switch.png](interfaccia/easy-switch.png) |
| Impostazioni | [impostazioni.png](interfaccia/impostazioni.png) |
| Finestra affiancata, 640 px | [finestra-stretta.png](interfaccia/finestra-stretta.png) |
| Tema chiaro | [tema-chiaro.png](interfaccia/tema-chiaro.png) |

Comportamento:

- premere un pulsante sul mouse vero lo seleziona nella finestra (non per sinistro e destro);
- ogni modifica vale subito e Ctrl+Z la annulla;
- tutto si raggiunge da tastiera;
- i colori vengono dal `colors.toml` del tema Omarchy attivo, senza valori fissi nel codice. Va provata anche con un tema chiaro.

## Rilievo e colori

`bg`, `fg` e `accent` sono i colori del tema. "Miscela 9%" significa 9% di `fg` e 91% di `bg`. Un tema è chiaro se `bg` è più luminoso di `fg`.

| Elemento | Tema scuro | Tema chiaro |
| --- | --- | --- |
| Scheda, dall'alto al basso | miscela da 9% a 5% | `bg` con bianco, da 45% a 25% |
| Pulsante, dall'alto al basso | miscela da 17% a 9% | `bg` con bianco, da 85% a 45% |
| Parte incassata (selettori, barre) | `bg` con nero al 34% | `bg` con nero al 12% |
| Filo di luce sul bordo alto | bianco al 9% | bianco all'85% |
| Ombra sotto le schede | nero al 55% | nero al 19% |

- Angoli: schede 10 px, pulsanti 7 px, selettori 9 px.
- Il pulsante attivo è `accent` con una sfumatura leggera; quello selezionato ha un bordo `accent` di 2 px.
- Dietro al mouse c'è una luce morbida: miscela 20% al centro, `bg` ai bordi.
- Testo secondario: miscela 80%. Linee: miscela 26%.
- Le ombre sono fisse e senza animazioni, per non pesare sulla scheda grafica.

## Disegno del mouse

[`interfaccia/mouse.svg`](interfaccia/mouse.svg) è un disegno originale con le proporzioni dell'MX Master 3S; non contiene immagini o loghi Logitech. `QSvgRenderer` di Qt 6.12.1 lo disegna correttamente, sfocature e maschere comprese; altre versioni di Qt non sono state provate.

Solo cinque tinte seguono il tema. Nel file hanno i valori di Tokyo Night e vanno sostituite prima di caricarlo:

| Nel file | Miscela di `fg` su `bg` |
| --- | --- |
| `#363949` | 17% |
| `#45485c` | 26% |
| `#474a5e` | 27% |
| `#565a71` | 36% |
| `#777d9a` | 56% |

Luci, ombre e rotelle metalliche restano uguali in ogni tema. Con un tema chiaro si sostituisce anche `opacity="1"`, presente sulle ombre, con `opacity="0.34"`.

Le altre immagini di questa pagina mostrano la prima versione del disegno.

Le sfocature costano: conviene disegnarlo una volta in un'immagine e rifarlo solo quando cambiano tema o dimensione.

Centro dei comandi nel riquadro di 360 × 480:

| Comando | x | y |
| --- | --- | --- |
| Rotellina | 214 | 112 |
| Pulsante superiore | 214 | 192 |
| Rotella del pollice | 119 | 226 |
| Avanti | 93 | 276 |
| Indietro | 81 | 312 |
| Pollice | 74 | 372 |

## Da rifinire

- [x] Fedeltà e resa del disegno del mouse
- [x] Pagine Puntamento, Scorrimento, Easy-Switch e Impostazioni
- [x] Finestra stretta o affiancata ad altre
- [ ] Icone, spaziature e proporzioni, confrontate con i pannelli di Omarchy sul computer di Fabio
- [ ] Angoli arrotondati o squadrati: da confermare con Fabio
