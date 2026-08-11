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
        return search.slice(`${GlobalConfig.launcher.actionPrefix}emoji `.length)
    }

    function selector(item: var): string {
        return item.glyph + " " + item.desc
    }

    list: glyphs.instances
    useFuzzy: false
    keys: ["desc"]
    weights: [1.0]

    Variants {
        id: glyphs
        model: []
        EmojiEntry {}
    }

    Process {
        id: getData
        running: true
        command: [`${Paths.home}/.local/bin/caelestia-emoji-json`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    glyphs.model = data
                } catch(e) {}
            }
        }
    }

    component EmojiEntry: QtObject {
        required property var modelData
        readonly property string glyph: modelData.glyph ?? ""
        readonly property string desc: modelData.desc ?? ""
        readonly property string name: glyph
        readonly property string icon: "insert_emoticon"

        function onClicked(list: AppList): void {
            list.screenState.launcher = false
            Quickshell.execDetached([`${Paths.home}/.local/bin/caelestia-emoji-copy`, glyph])
        }
    }
}
