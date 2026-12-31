# Finestra

Finestra delle impostazioni (fase 4), come in [INTERFACCIA.md](../docs/INTERFACCIA.md). È un processo separato dalla barra e parla solo con `unixlogicd`.

```sh
quickshell -p app                                      # con il servizio
QML_XHR_ALLOW_FILE_READ=1 qml6 app/preview/Preview.qml # con dati di prova
qmltestrunner -input app/tests                         # test
```

| Cartella | Contenuto |
| --- | --- |
| `shell.qml`, `Service.qml`, `ThemeFile.qml` | collegamento a Quickshell: finestra, socket, tema |
| `ui/` | l'interfaccia, senza dipendenze da Quickshell o Omarchy |
| `preview/` | servizio simulato |
| `tests/` | test con il servizio simulato |

`ui/mouse.svg` è una copia di `docs/interfaccia/mouse.svg`.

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

Facoltativo: `{"result":"pressed","key":"thumb"}` quando si preme un pulsante sul mouse. Il segnale `pressed` è già gestito in `ui/Main.qml`, manca la lettura in `Service.qml`.

## Differenze dal design

- **Accelerazione** non c'è: dipende da Hyprland, non dal mouse.
- **Easy-Switch** mostra solo la posizione attuale: il servizio non sa ancora cambiare computer né leggere i nomi.
- **Impostazioni** mostra solo ciò che esiste: file, profili e stato. Mancano avvio automatico e notifiche.

## Non provato

- L'avvio con Quickshell e il tema letto da Omarchy.
- Il servizio vero con il mouse collegato: provato solo senza mouse, con un collegamento di prova al posto di `Service.qml`.
- Fluidità sul computer di Fabio.
