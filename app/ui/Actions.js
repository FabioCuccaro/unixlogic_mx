.pragma library

// The actions as the configuration file writes them. Main.qml has the words.

const LIST = [
  "default", "volume-up", "volume-down", "mute", "play-pause", "next-track", "previous-track",
  "workspace-next", "workspace-previous", "menu", "none"
]
// Actions that need a value.
const WITH_VALUE = ["key", "command", "workspace", "menu"]
const CONTROLS = ["middle", "top", "thumbwheel", "forward", "back", "thumb"]
const DIRECTIONS = ["up", "left", "click", "right", "down"]
// What the thumb wheel can do, as its two directions.
const THUMBWHEEL = [
  { value: "scroll", left: "default", right: "default" },
  { value: "volume", left: "volume-down", right: "volume-up" },
  { value: "zoom", left: "key:CTRL+MINUS", right: "key:CTRL+EQUAL" },
  { value: "tabs", left: "key:CTRL+PAGEUP", right: "key:CTRL+PAGEDOWN" }
]

function kind(action) { return action.indexOf(":") < 0 ? "" : action.slice(0, action.indexOf(":")) }
function argument(action) { return action.slice(action.indexOf(":") + 1) }

function thumbwheel(settings) {
  const left = settings && settings.left || "default", right = settings && settings.right || "default"
  const found = THUMBWHEEL.find(entry => entry.left === left && entry.right === right)
  return found ? found.value : "custom"
}
