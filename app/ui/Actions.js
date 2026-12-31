.pragma library

// The actions as the configuration file writes them, with the words for them.

const LIST = [
  "default", "volume-up", "volume-down", "mute", "play-pause", "next-track", "previous-track",
  "workspace-next", "workspace-previous", "menu", "none"
]
// Actions that need a value.
const WITH_VALUE = [
  { kind: "key", name: "Tasto o combinazione", hint: "per esempio CTRL+C" },
  { kind: "command", name: "Esegui comando", hint: "per esempio omarchy-capture-screenshot" },
  { kind: "workspace", name: "Vai al workspace", hint: "un numero da 1 in su" },
  { kind: "menu", name: "Pagina del menu", hint: "per esempio system" }
]
const NAMES = {
  "default": "Predefinita", "none": "Nessuna", "volume-up": "Alza volume", "volume-down": "Abbassa volume",
  "mute": "Muto generale", "play-pause": "Play / pausa", "next-track": "Brano dopo", "previous-track": "Brano prima",
  "workspace-next": "Workspace dopo", "workspace-previous": "Workspace prima", "menu": "Menu Omarchy"
}
const DEFAULTS = {
  middle: "Clic centrale", top: "Scatti / libera", thumbwheel: "Scorri di lato",
  forward: "Avanti", back: "Indietro", thumb: "Predefinita"
}
const CONTROLS = [
  { key: "middle", name: "Rotellina" }, { key: "top", name: "Pulsante superiore" },
  { key: "thumbwheel", name: "Rotella pollice" }, { key: "forward", name: "Avanti" },
  { key: "back", name: "Indietro" }, { key: "thumb", name: "Pollice" }
]
const DIRECTIONS = [
  { key: "up", name: "Su" }, { key: "left", name: "Sinistra" }, { key: "click", name: "Clic" },
  { key: "right", name: "Destra" }, { key: "down", name: "Giù" }
]
// What the thumb wheel can do, as its two directions.
const THUMBWHEEL = [
  { value: "scroll", name: "Di lato", left: "default", right: "default" },
  { value: "volume", name: "Volume", left: "volume-down", right: "volume-up" },
  { value: "zoom", name: "Zoom", left: "key:CTRL+MINUS", right: "key:CTRL+EQUAL" },
  { value: "tabs", name: "Schede", left: "key:CTRL+PAGEUP", right: "key:CTRL+PAGEDOWN" }
]

function kind(action) { return action.indexOf(":") < 0 ? "" : action.slice(0, action.indexOf(":")) }
function argument(action) { return action.slice(action.indexOf(":") + 1) }

function name(action, control) {
  if (action === "default" && control) return DEFAULTS[control]
  if (NAMES[action]) return NAMES[action]
  switch (kind(action)) {
    case "workspace": return "Workspace " + argument(action)
    case "menu": return "Menu " + argument(action)
    default: return argument(action)
  }
}

function thumbwheel(settings) {
  const left = settings && settings.left || "default", right = settings && settings.right || "default"
  const found = THUMBWHEEL.find(entry => entry.left === left && entry.right === right)
  return found ? found.value : "custom"
}
