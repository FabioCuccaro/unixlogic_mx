# Interfaccia

Scelta di Fabio (31 dicembre 2026): **finestra con il mouse al centro** più **pannello nella barra**. Il layout è approvato. L'aspetto, "Cruscotto", è quello scelto il 1 gennaio 2027 e vale per entrambi.

Le immagini usano dati di esempio e il tema Tokyo Night.

## Pannello nella barra (fase 3)

![Pannello](interfaccia/pannello.png)

Serve ogni giorno. Dall'alto: disegno del mouse, batteria ad anello e carica; velocità e modalità della rotella affiancate; profilo attivo, se è automatico, con il riepilogo dei pulsanti; apertura della finestra. Un errore nelle impostazioni compare in una scheda propria sotto la prima.

La prima scheda prende il colore dello stato: verde in carica, avviso se scarica, errore se il servizio è fermo.

Un clic su un pulsante del riepilogo apre la finestra con quel pulsante già selezionato. In fondo, "Apri le impostazioni" la apre senza cambiare selezione. Riaprirla da un altro workspace la porta in quello attivo.

![Stati dell'icona](interfaccia/stati.png)

| Stato | Icona |
| --- | --- |
| Normale | percentuale |
| In carica | fulmine, percentuale, colore verde |
| Carica completa (stato 3 del mouse) | come in carica, più una notifica |
| Batteria scarica | colore di avviso e una notifica |
| Scollegato | "assente" |
| Servizio fermo | "errore"; un clic lo riavvia, o spiega come installarlo se manca |

Stesso componente della batteria di Omarchy, quindi stesse misure. Sulla barra verticale, stretta, resta la sola icona, come per la batteria: il mouse è barrato se assente o in errore, con un piccolo simbolo accanto se in carica o scarico.

Lo stato non è mai affidato al solo colore: c'è sempre un simbolo o una parola.

## Finestra (fase 4)

Aspetto scelto da Fabio il 1 gennaio 2027: "Cruscotto", con una prima pagina che riassume tutto. Le immagini sono la finestra vera con dati di esempio.

![Panoramica](interfaccia/panoramica.png)

- **A sinistra:** le pagine come icone: Panoramica, Pulsanti, Puntamento, Scorrimento, Easy-Switch, Impostazioni. Il nome compare passando sopra o con la tastiera.
- **In alto:** titolo della pagina, profili per applicazione, aggiunta di un'applicazione, batteria e carica.
- **Panoramica:** una scheda per argomento, sempre con le impostazioni valide per tutte le applicazioni. Il titolo porta alla pagina; velocità, soglia della rotella e profili si usano anche da qui. Un comando del mouse apre Pulsanti con quel comando scelto.
- **Pulsanti:** il mouse con l'azione di ogni comando collegata al suo punto e, a destra, l'editor. "Azione" mostra un elenco; "Gesti" mostra quattro direzioni e il clic.

| Pagina | Immagine |
| --- | --- |
| Pulsanti | [finestra.png](interfaccia/finestra.png) |
| Puntamento | [puntamento.png](interfaccia/puntamento.png) |
| Scorrimento | [scorrimento.png](interfaccia/scorrimento.png) |
| Easy-Switch | [easy-switch.png](interfaccia/easy-switch.png) |
| Impostazioni | [impostazioni.png](interfaccia/impostazioni.png) |
| Finestra affiancata, 640 px | [finestra-stretta.png](interfaccia/finestra-stretta.png) |
| Tema chiaro | [tema-chiaro.png](interfaccia/tema-chiaro.png) |

Comportamento:

- premere un pulsante sul mouse vero lo seleziona nella finestra (non per sinistro e destro);
- ogni modifica vale subito e Ctrl+Z la annulla;
- tutto si raggiunge da tastiera;
- i colori vengono dal `colors.toml` del tema Omarchy attivo, senza valori fissi nel codice. Va provata anche con un tema chiaro.

## Superfici e colori

`bg`, `fg` e `accent` sono i colori del tema. "Miscela 7%" significa 7% di `fg` e 93% di `bg`. Un tema è chiaro se `bg` è più luminoso di `fg`. Le regole sono le stesse per i temi scuri e chiari, senza ombre né sfumature.

| Elemento | Colore |
| --- | --- |
| Colonna delle pagine | miscela 4% |
| Scheda | miscela 7% |
| Pulsante, etichetta di un comando | miscela 14% |
| Linee, parte vuota di barre e anello | miscela 20% |
| Linee dal mouse alle etichette | miscela 50% |
| Testo secondario | miscela 80% |
| Parte incassata (selettori, campi di testo) | `bg` |

- Alcune schede hanno la tinta di un colore del tema al 13%: `accent` per il mouse, verde per la batteria in carica, giallo per la rotella.
- Angoli: schede 18 px, pulsanti 12 px, selettori 14 px, profili rotondi.
- L'elemento attivo è pieno di `accent`; quello selezionato ha un bordo `accent` di 2 px.

## Disegno del mouse

[`interfaccia/mouse.svg`](interfaccia/mouse.svg) è un disegno piatto e monocromo, a toni, scelto da Fabio il 1 gennaio 2027. Le due rotelle sono viste di tre quarti, come il mouse. È originale: segue le proporzioni dell'MX Master 3S ma non contiene immagini o loghi Logitech. La finestra e il pannello ne usano una copia (`app/ui/` e `plugin/`).

Tutti i colori seguono il tema. Nel file hanno i valori di Tokyo Night e vanno sostituiti prima di caricarlo:

| Nel file | Uso | Miscela di `fg` su `bg` |
| --- | --- | --- |
| `#21222e` | vano della rotellina | 4% |
| `#2b2c3b` | giunture | 10% |
| `#2e303f` | fascia della rotellina | 12% |
| `#363949` | bordo inferiore | 17% |
| `#3b3e4f` | fascia del pollice | 20% |
| `#4c5064` | corpo, righe delle rotelle | 30% |
| `#595e75` | tasti sinistro e destro | 38% |
| `#6d728e` | fianco delle rotelle | 50% |
| `#9ba4c7` | comandi | 78% |

Ogni comando è un gruppo con il suo nome (`middle`, `top`, `thumbwheel`, `forward`, `back`, `thumb`). In quello scelto `#9ba4c7` diventa `accent` e le righe `bg`.

Centro dei comandi nel riquadro di 360 × 480:

| Comando | x | y |
| --- | --- | --- |
| Rotellina | 240 | 98 |
| Pulsante superiore | 264 | 180 |
| Rotella del pollice | 179 | 229 |
| Avanti | 144 | 214 |
| Indietro | 158 | 268 |
| Pollice | 62 | 290 |

## Da rifinire

- [x] Fedeltà e resa del disegno del mouse
- [x] Pagine Puntamento, Scorrimento, Easy-Switch e Impostazioni
- [x] Finestra stretta o affiancata ad altre
- [ ] Icone, spaziature e proporzioni, confrontate con i pannelli di Omarchy sul computer di Fabio
- [x] Pannello nella barra con lo stesso aspetto della finestra
- [ ] Nuovo pannello provato nella barra vera
