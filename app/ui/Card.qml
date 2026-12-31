import QtQuick

// Raised surface that grows with the column inside it.
Raised {
  id: root
  default property alias content: column.data
  property int padding: 18
  property alias spacing: column.spacing
  width: parent ? parent.width : 0
  implicitHeight: column.implicitHeight + 2 * column.y
  Column {
    id: column
    x: root.padding
    y: 6
    width: root.width - 2 * root.padding
  }
}
