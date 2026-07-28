pragma Singleton

import ".."
import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.utils

Searcher {
    id: root

    property int revision: 0
    property int gen: 0

    function transformSearch(search: string): string {
        return search.slice(`${GlobalConfig.launcher.actionPrefix}clipboard `.length)
    }

    function selector(item: var): string {
        return item.name
    }

    function reload(): void {
        if (proc.running) return
        root.gen++
        proc.running = true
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

    Process {
        id: proc
        command: [`${Paths.home}/.local/bin/caelestia-clipboard-json`, String(root.gen)]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    entries.model = []
                    entries.model = data
                    root.revision++
                } catch(e) {}
            }
        }
    }

    Timer {
        id: pollTimer
        interval: 2000
        repeat: true
        running: true
        onTriggered: root.reload()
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
            Quickshell.execDetached([`${Paths.home}/.local/bin/caelestia-clipboard-copy`, id])
        }
    }
}
