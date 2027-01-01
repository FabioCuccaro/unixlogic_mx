# Finestra

Finestra delle impostazioni (fase 4), come in [INTERFACCIA.md](../docs/INTERFACCIA.md). È un processo separato dalla barra e parla solo con `unixlogicd`.

```sh
quickshell -p app                                      # con il servizio
QML_XHR_ALLOW_FILE_READ=1 qml6 app/preview/Preview.qml # con dati di prova
/usr/lib/qt6/bin/qmltestrunner -input app/tests         # test (su Arch; senza percorso è quello di Qt 5)
```

| Cartella | Contenuto |
| --- | --- |
| `shell.qml`, `Service.qml`, `ThemeFile.qml`, `OpenApps.qml` | collegamento a Quickshell: finestra, socket, tema, applicazioni aperte |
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

- **Accelerazione** non c'è: dipende da Hyprland, non dal mouse. Al posto della curva della proposta ci sono le velocità rapide.
- **Easy-Switch** mostra solo la posizione attuale: il servizio non sa ancora cambiare computer né leggere i nomi.
- **Impostazioni** mostra solo ciò che esiste: file, profili e stato. Mancano avvio automatico e notifiche.

## Profili

Il + in alto propone le applicazioni con una finestra aperta. Le altre si aggiungono scrivendo la classe; se nessuna finestra aperta la usa, la finestra avvisa. Il nome mostrato è quello dell'applicazione, a meno che nel file il profilo abbia un nome scelto a mano.

## Prove

Risultati sul computer di Fabio in [PROVE.md](../docs/PROVE.md). Non ancora provato: l'elenco delle applicazioni aperte (`OpenApps.qml`).
