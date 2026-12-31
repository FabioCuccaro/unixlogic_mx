import QtQuick
import qs.Commons
import qs.Commons as Commons

// The original drawing in docs/interfaccia/mouse.svg. Each @NN@ is a tint: how
// far, in percent, from the theme's background towards its foreground.
Image {
  id: root

  property color background: Commons.Color.popups.background
  property color foreground: Commons.Color.popups.text

  readonly property string template: '<svg viewBox="0 0 320 460" xmlns="http://www.w3.org/2000/svg" width="320" height="460">'
    + '<ellipse cx="172" cy="438" rx="128" ry="16" fill="@100@" opacity="0.08"></ellipse>'
    + '<path d="M124 42C160 8 236 14 263 72C290 132 300 232 288 318C277 398 232 436 180 436C116 436 56 418 40 368C28 330 40 292 62 262C88 228 98 200 98 158C98 112 100 64 124 42Z" fill="@24@" stroke="@55@" stroke-width="2"></path>'
    + '<path d="M98 158C98 200 88 228 62 262C40 292 28 330 40 368C52 404 88 424 130 432C104 392 100 340 112 292C122 250 120 204 98 158Z" fill="@13@"></path>'
    + '<path d="M98 158C120 204 122 250 112 292C100 340 104 392 130 432" fill="none" stroke="@45@" stroke-width="1.5"></path>'
    + '<path d="M263 72C290 132 300 232 288 318C277 398 232 436 180 436C236 410 262 350 264 268C266 190 262 118 236 40C248 48 257 59 263 72Z" fill="@34@"></path>'
    + '<path d="M186 24V54M186 142V152M186 186V214C160 222 136 222 118 214M186 214C216 222 244 216 264 204" fill="none" stroke="@50@" stroke-width="1.5"></path>'
    + '<rect x="172" y="54" width="28" height="88" rx="13" fill="@0@" stroke="@60@" stroke-width="1.5"></rect>'
    + '<rect x="177" y="60" width="18" height="76" rx="8" fill="@62@"></rect>'
    + '<path d="M177 72H195M177 82H195M177 92H195M177 102H195M177 112H195M177 122H195" stroke="@0@" stroke-width="2"></path>'
    + '<rect x="175" y="152" width="22" height="34" rx="6" fill="@12@" stroke="@55@" stroke-width="1.5"></rect>'
    + '<g transform="rotate(14 92 222)"><rect x="80" y="196" width="24" height="50" rx="9" fill="@62@"></rect><path d="M80 206H104M80 214H104M80 222H104M80 230H104M80 238H104" stroke="@0@" stroke-width="2"></path></g>'
    + '<path d="M66 262L96 258L92 280L56 284Z" fill="@40@"></path>'
    + '<path d="M53 290L90 286L87 310L46 314Z" fill="@40@"></path>'
    + '<ellipse cx="66" cy="356" rx="20" ry="26" fill="@22@" stroke="@45@" stroke-width="1.5" stroke-dasharray="3 3"></ellipse>'
    + '</svg>'

  // Qt writes a color that is not opaque with its alpha first, which SVG
  // would misread.
  function hex(color) {
    return String(Qt.rgba(color.r, color.g, color.b, 1))
  }

  fillMode: Image.PreserveAspectFit
  sourceSize.width: width
  sourceSize.height: height
  source: "data:image/svg+xml;utf8," + encodeURIComponent(template.replace(/@(\d+)@/g,
    (match, tint) => root.hex(Util.mix(root.background, root.foreground, Number(tint) / 100))))
}
