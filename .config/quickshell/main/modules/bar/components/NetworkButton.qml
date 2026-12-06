pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import qs.components
import qs.config

Controls.Button {
    id: root

    padding: 8
    hoverEnabled: true

    background: StyledRect {
        color: root.highlighted || root.hovered || root.activeFocus ? Colors.emph : Colors.bg
        opacity: root.enabled ? 1 : 0.5
    }

    contentItem: StyledText {
        text: root.text
        textFormat: Text.PlainText
        color: Colors.textColor(root.background.color)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
