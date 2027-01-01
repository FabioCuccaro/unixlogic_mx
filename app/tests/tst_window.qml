import QtQuick
import QtTest
import "../ui"
import "../preview"

// Drives the window with made-up data, in Italian unless a test says otherwise:
// QML_XHR_ALLOW_FILE_READ=1 qmltestrunner -input app/tests
Item {
  id: scene
  width: 1280
  height: 800

  FakeService { id: service }
  Words { id: english }
  Words { id: italian; language: "it" }
  Main {
    id: main
    anchors.fill: parent
    service: service
    theme: Theme {}
    words: italian.strings
  }

  TestCase {
    name: "Window"
    when: windowShown
    property string original

    function initTestCase() { original = JSON.stringify(service.config) }

    function init() {
      service.config = JSON.parse(original)
      service.online = true
      main.history = []
      main.kept = ({})
      main.applications = [{ app: "org.telegram.desktop", name: "Telegram" }, { app: "chromium", name: "Chromium" },
                           { app: "com.mitchellh.ghostty", name: "" }]
      main.words = italian.strings
      main.profile = ""
      main.page = "buttons"
      main.selected = "thumb"
      scene.width = 1280
      scene.height = 800
      waitForRendering(scene)
    }

    // The visible control with this accessible name.
    function find(name, item) {
      item = item || main
      if (!item.visible) return null
      if (item.clicked !== undefined && item.name === name) return item
      for (const child of item.children) {
        const found = find(name, child)
        if (found) return found
      }
      return null
    }
    // The visible text field with this name.
    function field(name, item) {
      item = item || main
      if (!item.visible) return null
      if (item.focusInput !== undefined && item.name === name) return item
      for (const child of item.children) {
        const found = field(name, child)
        if (found) return found
      }
      return null
    }
    function press(name) {
      // Lets the last change settle, as a hand would.
      wait(50)
      const item = find(name)
      verify(item, name)
      mouseClick(item)
    }

    function test_an_action_is_changed_and_undone() {
      press("Avanti: Alza volume")
      compare(main.selected, "forward")
      press("Muto generale")
      compare(service.config.buttons.forward, "mute")
      press("Annulla")
      compare(service.config.buttons.forward, "volume-up")
      compare(main.history.length, 0)
    }

    function test_a_gesture_leaves_the_others() {
      press("Destra: Workspace dopo")
      press("Play / pausa")
      compare(service.config.buttons.thumb.right, "play-pause")
      compare(service.config.buttons.thumb.click, "menu")
    }

    function test_gestures_on_and_off() {
      const before = JSON.stringify(service.config.buttons.thumb)
      press("Azione")
      compare(JSON.stringify(service.config.buttons.thumb), before)
      press("Tieni i gesti")
      compare(JSON.stringify(service.config.buttons.thumb), before)
      press("Azione")
      press("Togli i gesti")
      compare(service.config.buttons.thumb, "menu")
      // The gestures come back, with the action chosen meanwhile as the click.
      press("Play / pausa")
      press("Gesti")
      compare(service.config.buttons.thumb.click, "play-pause")
      compare(service.config.buttons.thumb.left, "workspace-previous")
      for (let step = 0; step < 3; step++) keyClick(Qt.Key_Z, Qt.ControlModifier)
      compare(JSON.stringify(service.config.buttons.thumb), before)
    }

    function test_the_question_about_gestures_goes_away() {
      press("Azione")
      verify(find("Togli i gesti"))
      press("Avanti: Alza volume")
      verify(!find("Togli i gesti"))
      press("Pollice: Gesti")
      verify(!find("Togli i gesti"))
    }

    function test_a_profile_changes_only_itself() {
      press("Chromium")
      press("Pollice: Gesti")
      press("Azione")
      press("Togli i gesti")
      compare(service.config.profiles.chromium.buttons.thumb, "menu")
      compare(service.config.buttons.thumb.click, "menu")
      press("Come in Tutte")
      compare(service.config.profiles.chromium.buttons.thumb, undefined)
    }

    function test_a_new_profile() {
      main.addProfile("Brave-Browser")
      compare(service.config.profiles["brave-browser"].apps, ["Brave-Browser"])
      compare(main.profile, "brave-browser")
    }

    function test_names_of_applications() {
      compare(main.appName("org.telegram.desktop"), "Telegram")
      compare(main.appName("com.mitchellh.ghostty"), "Ghostty")
      compare(main.appName("brave-web.whatsapp.com__-Default"), "Whatsapp")
      compare(main.appName("brave-browser"), "Brave browser")
      compare(main.appName("code"), "Code")
      main.applications = [{ app: "code", name: "Visual Studio Code" }]
      compare(main.appName("Code"), "Visual Studio Code")
      service.set("lavoro", ["apps"], ["code"])
      compare(main.profileName("lavoro"), "Lavoro")
    }

    function test_an_open_application_is_chosen() {
      press("Aggiungi applicazione")
      verify(!find("Chromium", find("Telegram").parent))
      press("Telegram")
      compare(service.config.profiles["org-telegram-desktop"].apps, ["org.telegram.desktop"])
      compare(main.profile, "org-telegram-desktop")
      verify(find("Telegram"))
      verify(!find("Ghostty"))
    }

    function type(text) { for (const letter of text) keyClick(letter) }
    function test_a_typed_application() {
      // The name leads to the class.
      press("Aggiungi applicazione")
      type("telegram")
      keyClick(Qt.Key_Return)
      compare(service.config.profiles["org-telegram-desktop"].apps, ["org.telegram.desktop"])
      // One that is not open is added as written.
      press("Aggiungi applicazione")
      type("gimp")
      keyClick(Qt.Key_Return)
      compare(service.config.profiles.gimp.apps, ["gimp"])
      // One with a profile is only shown.
      main.addProfile("Chromium")
      compare(main.profile, "chromium")
      press("Aggiungi applicazione")
      keyClick(Qt.Key_Escape)
      compare(main.profiles.length, 3)
      verify(!find("Ghostty"))
    }

    function test_actions_with_a_value_data() {
      return [
        { tag: "key", name: "Tasto o combinazione", text: "ctrl+t", saved: "key:ctrl+t" },
        { tag: "command", name: "Esegui comando", text: "foot", saved: "command:foot" },
        { tag: "workspace", name: "Vai al workspace", text: "3", saved: "workspace:3" },
        { tag: "menu", name: "Pagina del menu", text: "system", saved: "menu:system" }
      ]
    }
    function test_actions_with_a_value(data) {
      press("Avanti: Alza volume")
      // Clicked without the mouse, as the line may be below the fold.
      find(data.name).clicked()
      // A hidden field would take the keys all the same.
      verify(field(data.name), "the field is open")
      wait(50)
      const at = field(data.name).mapToItem(main, 0, 0)
      verify(at.y + field(data.name).height < find("Annulla").mapToItem(main, 0, 0).y, "the field is in view")
      type(data.text)
      keyClick(Qt.Key_Return)
      compare(service.config.buttons.forward, data.saved)
      verify(find(data.name + ": " + data.text))
    }

    function test_the_pages_do_not_move() {
      scene.width = 640
      const before = find("Regolazioni").mapToItem(scene, 0, 0).y
      for (const page of main.pages) {
        main.page = page.key
        waitForRendering(scene)
        compare(find("Regolazioni").mapToItem(scene, 0, 0).y, before)
      }
    }

    function test_a_profile_is_chosen_and_removed() {
      press("Regolazioni")
      verify(texts(main, []).indexOf("2 differenze · chromium") >= 0)
      press("Profilo Chromium")
      compare(main.page + " " + main.profile, "settings chromium")
      press("1600 DPI")
      compare(service.config.profiles.chromium.pointer.dpi, 1600)
      compare(service.config.pointer, undefined)
      press("Rimuovi")
      verify(service.config.profiles.chromium)
      press("Conferma")
      compare(service.config.profiles.chromium, undefined)
      compare(main.profile, "")
    }

    function test_a_speed_of_its_own() {
      main.page = "settings"
      press("800 DPI")
      compare(service.config.pointer.dpi, 800)
      service.set("", ["pointer", "dpi"], 2400)
      verify(find("2400 DPI").checked)
      verify(find("800 DPI"))
    }

    function test_differences_of_a_profile() {
      compare(main.differences("chromium"), 2)
      service.set("chromium", ["pointer", "dpi"], 1600)
      compare(main.differences("chromium"), 3)
      compare(main.differences(""), 0)
    }

    function test_the_default_action_has_one_name() {
      press("Avanti: Alza volume")
      verify(find("Avanti (predefinita)"))
      press("Pollice: Gesti")
      press("Azione")
      press("Togli i gesti")
      verify(find("Predefinita"))
    }

    function test_the_wheel_mode() {
      press("Regolazioni")
      press("Scatti")
      compare(JSON.stringify(service.config.wheel), '{"mode":"ratchet","smartshift":255}')
      press("SmartShift")
      compare(service.config.wheel.smartshift, 10)
      press("Libera")
      compare(service.config.wheel.mode, "free")
      press("Volume")
      compare(service.config.thumbwheel.left + " " + service.config.thumbwheel.right, "volume-down volume-up")
    }

    function test_nothing_changes_without_the_service() {
      service.online = false
      press("Avanti: Alza volume")
      const before = JSON.stringify(service.config)
      main.change(["buttons", "forward"], "mute")
      compare(JSON.stringify(service.config), before)
    }

    function test_the_keyboard_reaches_the_controls() {
      const item = find("Regolazioni")
      item.forceActiveFocus()
      keyClick(Qt.Key_Space)
      compare(main.page, "settings")
      press("1600 DPI")
      compare(service.config.pointer.dpi, 1600)
    }

    function test_the_catalogs_match() {
      compare(Object.keys(italian.strings).sort(), Object.keys(english.strings).sort())
      for (const key in english.strings)
        compare((italian.strings[key].match(/%[0-9]/g) || []).join(), (english.strings[key].match(/%[0-9]/g) || []).join(), key)
    }
    function test_the_language_changes_while_open() {
      verify(find("Pollice: Gesti"))
      main.words = english.strings
      verify(find("Thumb: Gestures"))
      press("Forward: Volume up")
      press("Mute")
      compare(service.config.buttons.forward, "mute")
    }
    // Every text shown, on every page, has its words.
    function texts(item, found) {
      for (const text of [item.text, item.name, item.hint]) if (typeof text === "string") found.push(text)
      for (const child of item.children) texts(child, found)
      return found
    }
    function test_no_key_is_shown() {
      const keys = new RegExp("(^|[^a-z])(" + [...new Set(Object.keys(english.strings).map(key => key.split(".")[0]))].join("|") + ")\\.[a-z]")
      main.words = english.strings
      for (const online of [true, false])
        for (const page of main.pages) {
          service.online = online
          main.page = page.key
          waitForRendering(scene)
          for (const text of texts(main, [])) {
            verify(!keys.test(text), text)
            verify(!/%[0-9]/.test(text), text)
          }
        }
    }

    // Controls of one page never cover each other, at any size.
    function overlaps(item, found) {
      if (!item.visible) return found
      if (item.clicked !== undefined && item.name) found.push(item)
      else for (const child of item.children) overlaps(child, found)
      return found
    }
    function test_no_overlaps_data() {
      const rows = []
      for (const size of [[1280, 800], [1920, 1050], [1080, 620], [900, 700], [1000, 480], [640, 800], [480, 700], [420, 400]])
        for (const page of main.pages)
          for (const words of [italian, english])
            rows.push({ tag: page.key + " " + size.join("x") + " " + words.language, page: page.key, size: size, words: words.strings })
      return rows
    }
    function test_no_overlaps(data) {
      main.words = data.words
      main.page = data.page
      scene.width = data.size[0]
      scene.height = data.size[1]
      waitForRendering(scene)
      const items = overlaps(main, []).map(item => ({ name: item.name, at: item.mapToItem(scene, 0, 0, item.width, item.height), scrolls: scrolls(item) }))
      verify(items.length > 4)
      for (let i = 0; i < items.length; i++)
        for (let j = i + 1; j < items.length; j++) {
          // What scrolls is clipped by its list.
          if (items[i].scrolls !== items[j].scrolls) continue
          const a = items[i].at, b = items[j].at
          const apart = a.x + a.width <= b.x + 1 || b.x + b.width <= a.x + 1 || a.y + a.height <= b.y + 1 || b.y + b.height <= a.y + 1
          verify(apart, items[i].name + " / " + items[j].name)
        }
    }
    function scrolls(item) {
      for (let up = item.parent; up; up = up.parent) if (up.contentHeight !== undefined && up.flick !== undefined) return up
      return null
    }
  }
}
