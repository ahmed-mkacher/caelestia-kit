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

    property int generation: 0

    Process {
        id: proc
        command: [`${Paths.home}/.local/bin/caelestia-keybinds-json`, "--out", "/tmp/caelestia-keybinds.json", String(root.generation)]
    }

    Timer {
        id: regenerateTimer
        interval: 200
        repeat: false
        onTriggered: {
            root.generation++
            proc.running = true
        }
    }

    Timer {
        id: reloadTimer
        interval: 500
        repeat: false
        onTriggered: root.reload()
    }

    Connections {
        target: proc
        function onExited() {
            reloadTimer.start()
        }
    }

    FileView {
        id: fileView
        path: "/tmp/caelestia-keybinds.json"
        preload: true
        blockLoading: true

        Component.onCompleted: {
            root.reload()
            regenerateTimer.start()
        }
    }

    FileView {
        id: keybindsWatch
        path: `${Paths.home}/.config/hypr/hyprland/keybinds.lua`
        watchChanges: true

        onFileChanged: regenerateTimer.restart()
    }

    FileView {
        id: varsWatch
        path: `${Paths.home}/.config/hypr/variables.lua`
        watchChanges: true

        onFileChanged: regenerateTimer.restart()
    }

    component Entry: QtObject {
        required property var modelData
        readonly property string key: modelData.key ?? ""
        readonly property string desc: modelData.desc ?? ""
        readonly property string section: modelData.section ?? ""
        readonly property string name: key
        readonly property string icon: "keyboard"

        function onClicked(list: AppList): void {}
    }
}
