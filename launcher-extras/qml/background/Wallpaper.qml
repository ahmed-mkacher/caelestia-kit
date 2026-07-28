pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.components.filedialog
import qs.components.images
import qs.services
import qs.utils

Item {
    id: root

    property string source: Wallpapers.current
    property Image current: one
    property bool completed
    readonly property bool sourceIsVideo: Wallpapers.isVideo(source)
    readonly property url videoSource: sourceIsVideo ? toFileUrl(source) : ""

    function fileExtension(path) {
        const clean = String(path || "").split(/[?#]/)[0].toLowerCase();
        const index = clean.lastIndexOf(".");
        return index >= 0 ? clean.slice(index + 1) : "";
    }

    function toFileUrl(path) {
        const clean = String(path || "").trim();

        if (!clean)
            return "";
        if (clean.indexOf("file://") === 0)
            return clean;
        if (clean[0] === "/")
            return "file://" + clean;

        return Qt.resolvedUrl(clean);
    }

    Timer {
        id: videoUpdateTimer
        interval: 50
        repeat: false
        onTriggered: {
            if (videoLoader.item && root.sourceIsVideo) {
                videoLoader.item.videoSource = root.videoSource;
                videoLoader.item.autoStart = !WallpaperPauser.paused;
            }
        }
    }

    Timer {
        id: videoRetryTimer
        interval: 300
        repeat: false
        onTriggered: {
            if (!root.sourceIsVideo) return
            if (videoLoader.item) {
                videoLoader.item.videoSource = root.videoSource;
                videoLoader.item.autoStart = !WallpaperPauser.paused;
            } else {
                videoLoader.source = "";
                videoLoader.source = "VideoWallpaper.qml";
            }
        }
    }

    Connections {
        target: WallpaperPauser
        ignoreUnknownSignals: true
        function onPausedChanged() {
            if (videoLoader.item && root.sourceIsVideo) {
                videoLoader.item.autoStart = !WallpaperPauser.paused;
                if (WallpaperPauser.paused) {
                    videoLoader.item.pause();
                } else {
                    videoLoader.item.play();
                }
            }
        }
    }

    onSourceChanged: {
        if (sourceIsVideo) {
            videoUpdateTimer.restart();
            videoRetryTimer.restart();
            if (current === one)
                two.update();
            else
                one.update();
        } else if (!source) {
            current = null;
        } else if (current === one) {
            two.update();
        } else {
            one.update();
        }
    }

    Component.onCompleted: {
        if (sourceIsVideo) {
            completed = true;
        } else if (source) {
            Qt.callLater(() => {
                one.update();
                completed = true;
            });
        }
    }

    Loader {
        asynchronous: true
        anchors.fill: parent

        active: root.completed && !root.source

        sourceComponent: StyledRect {
            color: Colours.palette.m3surfaceContainer

            Row {
                anchors.centerIn: parent
                spacing: Tokens.spacing.largeIncreased

                MaterialIcon {
                    text: "sentiment_stressed"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.builders.extraLarge.scale(5).build()
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Tokens.spacing.small

                    StyledText {
                        text: qsTr("Wallpaper missing?")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.builders.large.size(28 * 2).weight(Font.Bold).build()
                    }

                    StyledRect {
                        implicitWidth: selectWallText.implicitWidth + Tokens.padding.extraLargeIncreased
                        implicitHeight: selectWallText.implicitHeight + Tokens.padding.small

                        radius: Tokens.rounding.full
                        color: Colours.palette.m3primary

                        FileDialog {
                            id: dialog

                            title: qsTr("Select a wallpaper")
                            filterLabel: qsTr("Image files")
                            filters: Images.validImageExtensions
                            onAccepted: path => Wallpapers.setWallpaper(path)
                        }

                        StateLayer {
                            radius: parent.radius
                            color: Colours.palette.m3onPrimary
                            onClicked: dialog.open()
                        }

                        StyledText {
                            id: selectWallText

                            anchors.centerIn: parent

                            text: qsTr("Set it now!")
                            color: Colours.palette.m3onPrimary
                            font: Tokens.font.body.large
                        }
                    }
                }
            }
        }
    }

    Img {
        id: one
    }

    Img {
        id: two
    }

    Loader {
        id: videoLoader

        anchors.fill: parent

        active: true
        source: "VideoWallpaper.qml"
        visible: root.sourceIsVideo

        onLoaded: {
            item.autoStart = !WallpaperPauser.paused;
            item.videoSource = root.videoSource;
        }
    }

    component Img: CachingImage {
        id: img

        function update(): void {
            const newPath = root.sourceIsVideo ? Wallpapers.getWallpaperThumb(root.source, Wallpapers.cacheBuster) : root.source;

            if (!root.sourceIsVideo && path === root.source) {
                root.current = this;
                return;
            }

            if (root.sourceIsVideo && path === root.source && source === newPath) {
                root.current = this;
                return;
            }

            path = root.source;
            source = newPath;
        }

        anchors.fill: parent

        visible: !root.sourceIsVideo || (videoLoader.item && videoLoader.item.mediaStatus < 2)
        opacity: 0
        scale: Wallpapers.showPreview ? 1 : 0.8

        onStatusChanged: {
            if (status === Image.Ready)
                root.current = this;
        }

        states: State {
            name: "visible"
            when: root.current === img

            PropertyChanges {
                img.opacity: 1
                img.scale: 1
            }
        }

        transitions: Transition {
            Anim {
                target: img
                properties: "opacity,scale"
            }
        }
    }
}
