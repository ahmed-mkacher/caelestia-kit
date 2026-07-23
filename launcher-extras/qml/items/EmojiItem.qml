import QtQuick
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    required property var modelData
    required property var list

    implicitHeight: Tokens.sizes.launcher.itemHeight

    anchors.left: parent?.left
    anchors.right: parent?.right

    StateLayer {
        radius: Tokens.rounding.large
        onClicked: root.modelData?.onClicked(root.list)
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.medium
        anchors.rightMargin: Tokens.padding.medium
        anchors.margins: Tokens.padding.small

        Text {
            id: glyph
            text: root.modelData?.glyph ?? ""
            font.family: "Noto Color Emoji"
            font.pixelSize: Tokens.font.headline.large.pixelSize
            renderType: Text.NativeRendering
            color: Colours.palette.m3onSurface
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
        }

        StyledText {
            id: desc
            text: root.modelData?.desc ?? ""
            font: Tokens.font.body.medium
            color: Colours.palette.m3onSurfaceVariant
            elide: Text.ElideRight
            width: parent.width - glyph.width - Tokens.spacing.medium
            anchors.left: glyph.right
            anchors.leftMargin: Tokens.spacing.medium
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
