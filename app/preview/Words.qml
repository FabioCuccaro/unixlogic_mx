import QtQuick

// Stands in for Translations of the Omarchy shell: reads a file of app/i18n.
QtObject {
  property string language: "en"
  readonly property var strings: JSON.parse(read("../i18n/" + language + ".json"))

  // Needs QML_XHR_ALLOW_FILE_READ=1.
  function read(path) {
    const request = new XMLHttpRequest()
    request.open("GET", Qt.resolvedUrl(path), false)
    request.send()
    return request.responseText
  }
}
