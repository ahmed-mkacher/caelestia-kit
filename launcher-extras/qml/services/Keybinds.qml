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
        return search.slice(`${GlobalConfig.launcher.actionPrefix}keybinds `.length)
    }

    function selector(item: var): string {
        return item.key + " " + item.desc
    }

    function reload(): void {
        fileView.path = ""
        fileView.path = "/tmp/caelestia-keybinds.json"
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
    keys: ["key", "desc"]
    weights: [0.6, 0.4]

    Variants {
        id: entries
        model: []
        Entry {}
    }

    FileView {
        id: fileView
        path: "/tmp/caelestia-keybinds.json"
        preload: true
        blockLoading: true

        Component.onCompleted: root.loadText(fileView.text())
    }

    component Entry: QtObject {
        required property var modelData
        readonly property string key: modelData.key ?? ""
        readonly property string desc: modelData.desc ?? ""
        readonly property string section: modelData.section ?? ""
        readonly property string name: key
        readonly property string icon: "keyboard"
    }
}
