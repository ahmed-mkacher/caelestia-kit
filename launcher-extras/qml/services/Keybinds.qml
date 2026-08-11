pragma Singleton

import ".."
import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.utils

Searcher {
    id: root

    property int generation: 0
    property string _lastData: ""

    function transformSearch(search: string): string {
        return search.slice(`${GlobalConfig.launcher.actionPrefix}keybinds `.length)
    }

    function selector(item: var): string {
        return item.key + " " + item.desc
    }

    function reload(): void {
        if (proc.running) return
        root.generation++
        proc.running = true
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

    Process {
        id: proc
        command: [`${Paths.home}/.local/bin/caelestia-keybinds-json`, "--out", "/tmp/caelestia-keybinds.json", String(root.generation)]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    // Skip identical data; rebuild the whole list on real
                    // changes so instances stay in the file's order (Variants
                    // would otherwise move changed binds to the end).
                    if (text === root._lastData) return
                    const data = JSON.parse(text)
                    entries.model = []
                    entries.model = data
                    root._lastData = text
                } catch(e) {}
            }
        }
    }

    Timer {
        id: regenerateTimer
        interval: 200
        repeat: false
        onTriggered: root.reload()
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

    Component.onCompleted: root.reload()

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
