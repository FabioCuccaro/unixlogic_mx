# Finestra

Finestra delle impostazioni (fase 4), come in [INTERFACCIA.md](../docs/INTERFACCIA.md). La carica la shell di Omarchy come `panel` del plugin, nello stesso processo della barra, e parla solo con `unixlogicd`. Il catalogo dei plugin vieta un secondo processo Quickshell: per questo `quickshell -p app` non esiste più.

```sh
omarchy-shell shell toggle io.github.fabiocuccaro.unixlogic-mx '{}'                  # con il servizio
omarchy-shell shell summon io.github.fabiocuccaro.unixlogic-mx '{"control":"thumb"}' # con un pulsante già scelto
QML_XHR_ALLOW_FILE_READ=1 qml6 app/preview/Preview.qml # con dati di prova
QML_XHR_ALLOW_FILE_READ=1 /usr/lib/qt6/bin/qmltestrunner -input app/tests # test (su Arch; senza percorso è quello di Qt 5)
```

| Cartella | Contenuto |
| --- | --- |
| `SettingsWindow.qml`, `Service.qml`, `ThemeFile.qml`, `OpenApps.qml` | collegamento a Quickshell: finestra, socket, tema, applicazioni aperte |
| `ui/` | l'interfaccia, senza dipendenze da Quickshell o Omarchy |
| `i18n/` | i testi in inglese e in italiano: una chiave nuova va in entrambi i file |
| `preview/` | servizio e testi senza la shell |
| `tests/` | test con il servizio simulato |

`ui/mouse.svg` è una copia di `docs/interfaccia/mouse.svg`.

Serve il plugin installato e attivo: vedi [Prova sul computer](#prova-sul-computer). `SettingsWindow.qml` condivide il processo della barra: mai `Qt.quit()`, che chiuderebbe tutto.

## Prova sul computer

Il plugin è l'intera repository. Per provare un branch prima dell'unione, da una copia locale:

```sh
omarchy plugin remove io.github.fabiocuccaro.unixlogic-mx   # toglie la copia precedente
git clone -b NOME-BRANCH https://github.com/FabioCuccaro/unixlogic_mx.git ~/.config/omarchy/plugins/io.github.fabiocuccaro.unixlogic-mx
omarchy-shell shell rescanPlugins
omarchy plugin enable io.github.fabiocuccaro.unixlogic-mx --section right
```

Dopo una modifica ai file: `omarchy restart shell`.

## Comandi del servizio

Oltre a `status`, `watch` e `reload`, la finestra usa due comandi aggiunti con la PR #8. Con un servizio precedente si apre ma non legge né cambia la configurazione.

```json
{"command":"config"}
{"result":"config","file":"/home/…/config.toml","config":{"buttons":{"forward":"volume-up"}}}

{"command":"set","profile":null,"path":["buttons","thumb"],"value":{"click":"menu"}}
{"command":"set","profile":"browser","path":["pointer","dpi"],"value":1600}
```

- `profile` nullo indica le impostazioni di base; `value` nullo toglie la voce; `path` vuoto con `value` nullo toglie il profilo.
- Il servizio controlla l'intero file prima di salvarlo e conserva i commenti.
- Limiti (`crates/daemon/src/server.rs`): 32 collegamenti, 16 dei quali con `watch`, uno per collegamento. Senza `watch` un collegamento muto si chiude dopo 5 secondi; chi non legge gli aggiornamenti viene scollegato e può ricollegarsi.

Facoltativo: `{"result":"pressed","key":"thumb"}` quando si preme un pulsante sul mouse. Il segnale `pressed` è già gestito in `ui/Main.qml`, manca la lettura in `Service.qml`.

## Differenze dal design

- **Accelerazione** non c'è: dipende da Hyprland, non dal mouse. Al posto della curva della proposta ci sono le velocità rapide.
- **Easy-Switch** mostra solo la posizione attuale: il servizio non sa ancora cambiare computer né leggere i nomi.
- **Impostazioni** mostra solo ciò che esiste: file, profili e stato. Mancano avvio automatico e notifiche.

## Profili

Il + in alto propone le applicazioni con una finestra aperta. Le altre si aggiungono scrivendo la classe; se nessuna finestra aperta la usa, la finestra avvisa. Il nome mostrato è quello dell'applicazione, a meno che nel file il profilo abbia un nome scelto a mano.

## Prove

Risultati sul computer di Fabio in [PROVE.md](../docs/PROVE.md). Non ancora provato: l'elenco delle applicazioni aperte (`OpenApps.qml`).
