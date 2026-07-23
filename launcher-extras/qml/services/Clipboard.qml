pragma Singleton

import ".."
import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.utils

Searcher {
    id: root

    function transformSearch(search: string): string {
        return search.slice(`${GlobalConfig.launcher.actionPrefix}clipboard `.length)
    }

    function selector(item: var): string {
        return item.name
    }

    function reload(): void {
        fileView.path = ""
        fileView.path = "/tmp/cliphist-launcher.json"
        root.loadText(fileView.text())
    }

    function loadText(text: string): void {
        try {
            const data = JSON.parse(text)
            entries.model = data
        } catch(e) {}
    }

    list: entries.instances
    useFuzzy: false
    keys: ["name", "desc"]
    weights: [0.6, 0.4]

    Variants {
        id: entries
        model: []
        ClipEntry {}
    }

    FileView {
        id: fileView
        path: "/tmp/cliphist-launcher.json"
        preload: true
        blockLoading: true

        Component.onCompleted: root.loadText(fileView.text())
    }

    component ClipEntry: QtObject {
        required property var modelData
        readonly property string id: modelData.id ?? ""
        readonly property string name: modelData.is_image ? "[Image] " + (modelData.id ?? "") : (modelData.preview ?? "")
        readonly property string desc: modelData.id ?? ""
        readonly property string icon: modelData.is_image ? "image" : "content_paste"
        readonly property bool isImage: modelData.is_image ?? false
        readonly property string thumb: modelData.thumb ?? ""

        function onClicked(list: AppList): void {
            list.screenState.launcher = false
            Quickshell.execDetached(["/home/ahmed/.local/bin/caelestia-clipboard-copy", id])
        }
    }
}
