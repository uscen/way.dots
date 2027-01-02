// ============================================================================== #
// Quickshell:                                                                    #
// ============================================================================== #
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Widgets
import Quickshell.Services.SystemTray

ShellRoot {
    id: root

    // ============================================================================== #
    // Colors:                                                                        #
    // ============================================================================== #
    property color colorFg: "#DBD2C7"
    property color colorBg: "#172526"
    property color color0: "#131F20"
    property color color8: "#1D3334"
    property color color1: "#D2696C"
    property color color9: "#D2696C"
    property color color2: "#88B497"
    property color color10: "#568270"
    property color color3: "#FFD7AA"
    property color color11: "#FFD7AA"
    property color color4: "#87CBB1"
    property color color12: "#87CBB1"
    property color color5: "#F2A597"
    property color color13: "#F2A597"
    property color color6: "#91C4C0"
    property color color14: "#91C4C0"
    property color color7: "#A1A790"
    property color color15: "#9B9A8C"

    // ============================================================================== #
    // Fonts:                                                                         #
    // ============================================================================== #
    property string fontFamily: "JetBrainsMono Nerd Font"
    property int fontSize: 14

    // ============================================================================== #
    // Icons:                                                                         #
    // ============================================================================== #
    property list<string> icons: ["零", "鉄", "鏡", "零", "鈴", "凌", "", "󰁽", "󰁹", "󰖪", "󰖩", "", "󰖁", "󰕿", "󰖀", "󰕾"]

    // ============================================================================== #
    // Commands:                                                                      #
    // ============================================================================== #
    property list<string> blueCmd: ["foot", "--app-id='bluetui'", "bluetui"]
    property list<string> wifiCmd: ["foot", "--app-id='impala'", "impala"]
    property list<string> logoutCmd: ["niri", "msg", "action", "quit"]
    property list<string> poweroffCmd: ["doas", "poweroff"]
    property list<string> rebootCmd: ["doas", "reboot"]
    property list<string> suspendCmd: ["doas", "zzz"]
    property list<string> lockscreenCmd: ["gtklock"]
    property list<string> volumeCmd: ["pavucontrol"]
    property list<string> launcherCmd: ["fuzzel"]
    property list<string> installCmd: ["foot", "-EH", "calamares"]

    // ============================================================================== #
    // Laptop:                                                                        #
    // ============================================================================== #
    // Workstation type (set to true or false if it's a laptop): =================================
    property bool laptop: true

    // Max Brightness setting (get from brightnessctl in terminal): ==============================
    property int maxBrightness: 19393

    // Bind the pipewire node so its volume will be tracked: =====================================
    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    // ============================================================================== #
    // Frames:                                                                        #
    // ============================================================================== #
    Variants {
        model: ["top", "bottom", "right"]
        PanelWindow {
            required property string modelData
            anchors { top: modelData !== "bottom"; bottom: modelData !== "top"; left: modelData !== "right"; right: true }
            implicitWidth: 4
            implicitHeight: 4
            color: colorBg
        }
    }

    // ============================================================================== #
    // Bar:                                                                           #
    // ============================================================================== #
    PanelWindow {
        id: bar
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        implicitWidth: 40
        color: colorBg

        // ============================================================================== #
        // Launcher:                                                                      #
        // ============================================================================== #
        Text {
            id: launcher
            text: icons[6]
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 10
            color: color2
            font {
                family: fontFamily
                pixelSize: fontSize
            }
            MouseArea {
                anchors.fill: parent
                onClicked: Quickshell.execDetached(launcherCmd)
            }
        }

        // ============================================================================== #
        // idle:                                                                          #
        // ============================================================================== #
        Text {
            id: sysTray
            text: icons[6]
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 10
            anchors.centerIn: parent
            color: color10
            font {
                family: fontFamily
                pixelSize: fontSize
            }
            MouseArea {
                anchors.fill: parent
                onClicked: Quickshell.execDetached(launcherCmd)
            }
        }

        // ============================================================================== #
        // Workspaces:                                                                    #
        // ============================================================================== #
        Process {
            running: true
            command: ["niri", "msg", "--json", "event-stream"]
            stdout: SplitParser {
                onRead: line => { if (line.includes("Workspace")) refresh.restart() }
            }
        }
        Process {
            id: getWorkspaces
            command: ["niri", "msg", "--json", "workspaces"]
            stdout: StdioCollector {
                onStreamFinished: workspaces.list = JSON.parse(text)
            }
        }
        Timer {
            id: refresh
            interval: 100
            onTriggered: getWorkspaces.running = true
        }

        Rectangle {
            radius: 2
            height: childrenRect.height
            anchors.top: launcher.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 4
            anchors.topMargin: 10
            border.width: 1
            border.color: color8
            color: color0
            Column {
                padding: 5
                spacing: 5
                anchors.horizontalCenter: parent.horizontalCenter

                Repeater {
                    id: workspaces
                    model: 6
                    property var list: []

                    Text {
                        property var ws: workspaces.list.find(w =>
                            w.idx === index + 1 && w.output === bar.screen.name)

                        anchors.horizontalCenter: parent.horizontalCenter
                        text: icons[index]
                        color: ws && ws.is_active ? color4 : color10
                        font {
                            family: fontFamily
                            pixelSize: fontSize
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: Quickshell.execDetached(
                                ["niri", "msg", "action", "focus-workspace", `${index + 1}`])
                        }
                    }
                }
            }
        }

        // ============================================================================== #
        // Tray:                                                                          #
        // ============================================================================== #
        Rectangle {
            id: tray
            radius: 2
            Layout.fillWidth: true
            height: childrenRect.height
            color: color0
            anchors.bottom: clock.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 4
            anchors.bottomMargin: 10
            border.width: 1
            border.color: color8
            Column {
                padding: 5
                spacing: 5
                anchors.horizontalCenter: parent.horizontalCenter

                // Battery: ======================================================================
                Column {
                    width: tray.width
                    spacing: 5
                    anchors.horizontalCenter: parent.horizontalCenter
                    HoverHandler {
                        id: batteryHoverHandler
                    }

                    Text {
                        id: battery
                        text: laptop ? (checkBattery.stdout.text.trim() <= 30 ? icons[7] : icons[8]) : icons[8]
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: laptop ? (checkBattery.stdout.text.trim() <= 30 ? color1 : color10) : color10
                        font {
                            family: fontFamily
                            pixelSize: fontSize
                        }
                        Process {
                            id: checkBattery
                            running: laptop ? true : false
                            command: ["sh", "-c", `cat /sys/class/power_supply/BAT0/capacity`]
                            stdout: StdioCollector {
                                onStreamFinished: batteryTooltipText.text = "Battery: " + text.trim() + "%"
                            }
                        }
                        Timer {
                            interval: 1000
                            running: laptop ? true : false
                            repeat: laptop ? true : false
                            onTriggered: laptop ? checkBattery.running = true : checkBattery.running = false
                        }
                    }
                }

                // Wifi: =========================================================================
                Column {
                    width: tray.width
                    spacing: 5
                    anchors.horizontalCenter: parent.horizontalCenter
                    HoverHandler {
                        id: wifiHoverHandler
                    }
                    Text {
                        id: wifi
                        text: checkWifi.stdout.text.trim() === "up" ? icons[10] : icons[9]
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: color10
                        font {
                            family: fontFamily
                            pixelSize: fontSize
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: Quickshell.execDetached(wifiCmd)
                        }
                        Process {
                            id: checkWifi
                            running: true
                            command: ["sh", "-c", `cat /sys/class/net/w*/operstate`]
                            stdout: StdioCollector {}
                        }
                        Timer {
                            interval: 1000
                            running: true
                            repeat: true
                            onTriggered: checkWifi.running = true
                        }
                    }
                }

                // Brightness: ===================================================================
                Column {
                    spacing: 5
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: tray.width

                    HoverHandler {
                        id: brightnessHoverHandler
                        onHoveredChanged: if (hovered) checkBrightness.running = true
                    }

                    Slider {
                        id: brightnessSlider
                        visible: laptop ? (brightnessHoverHandler.hovered ? true : false) : false
                        orientation: Qt.Vertical
                        anchors.horizontalCenter: parent.horizontalCenter

                        background: Rectangle {
                            implicitHeight: 80
                            implicitWidth: 10
                            height: parent.availableHeight
                            width: implicitWidth
                            anchors.horizontalCenter: parent.horizontalCenter
                            radius: 2
                            color: colorBg

                            Rectangle {
                                height: parent.height * brightnessSlider.value
                                width: parent.width
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                color: color10
                                radius: 2
                            }
                        }

                        handle {
                            visible: false
                        }
                        onMoved: {
                            Quickshell.execDetached(["brightnessctl", "s", Math.floor(brightnessSlider.value * 100) + "%"]);
                        }
                    }

                    Process {
                        id: checkBrightness
                        running: laptop ? (brightnessHoverHandler.hovered ? true : true) : false
                        command: ["brightnessctl", "g"]
                        stdout: StdioCollector {
                            onStreamFinished: brightnessSlider.value = text / maxBrightness
                        }
                    }

                    Text {
                        id: brightness
                        text: icons[11]
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: color10
                        font {
                            family: fontFamily
                            pixelSize: fontSize
                        }
                        MouseArea {
                            anchors.fill: parent
                            onWheel: wheel => {
                                const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                                brightnessSlider.value = Math.max(0.01, Math.min(1, brightnessSlider.value + step))
                                Quickshell.execDetached(["brightnessctl", "set", Math.round(brightnessSlider.value * 100) + "%"])
                            }
                        }
                    }
                }

                // Volume: =======================================================================
                Column {
                    width: tray.width
                    spacing: 5
                    anchors.horizontalCenter: parent.horizontalCenter

                    HoverHandler {
                        id: volumeHoverHandler
                    }

                    Slider {
                        id: volumeSlider
                        visible: volumeHoverHandler.hovered ? true : false
                        value: Pipewire.defaultAudioSink?.audio.volume ?? 0
                        orientation: Qt.Vertical
                        anchors.horizontalCenter: parent.horizontalCenter

                        background: Rectangle {
                            implicitHeight: 80
                            implicitWidth: 10
                            height: parent.availableHeight
                            width: implicitWidth
                            anchors.horizontalCenter: parent.horizontalCenter
                            radius: 2
                            color: colorBg

                            Rectangle {
                                height: parent.height * (Pipewire.defaultAudioSink?.audio.volume ?? 0)
                                width: parent.width
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                color: color10
                                radius: 2
                            }
                        }

                        handle {
                            visible: false
                        }
                        onMoved: {
                            Pipewire.defaultAudioSink.audio.volume = volumeSlider.value;
                        }
                    }

                    Text {
                        id: volume
                        text: {
                              const sink = Pipewire.defaultAudioSink;
                              if (!sink || !sink.audio || sink.audio.muted || sink.audio.volume <= 0) return icons[12];
                              if (sink.audio.volume < 0.33) return icons[13];
                              if (sink.audio.volume < 0.66) return icons[14];
                              return icons[15];
                        }
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: color10
                        font {
                            family: fontFamily
                            pixelSize: fontSize
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: Quickshell.execDetached(volumeCmd)
                            onWheel: (wheel) => {
                              const sink = Pipewire.defaultAudioSink;
                              if (!sink || !sink.audio) return;
                              const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                              sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + delta));
                            }
                        }
                    }
                }
            }
        }

        // ============================================================================== #
        // Clock:                                                                         #
        // ============================================================================== #
        Rectangle {
            id: clock
            radius: 2
            Layout.fillWidth: true
            height: childrenRect.height
            color: color0
            anchors.bottom: systray.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 4
            anchors.bottomMargin: 5
            border.width: 1
            border.color: color8
            Column {
                padding: 5
                spacing: 0
                anchors.horizontalCenter: parent.horizontalCenter

                Text {
                    id: hour
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: color2
                    font {
                        family: fontFamily
                        pixelSize: fontSize - 2
                    }
                    text: Qt.formatDateTime(new Date(), "HH")
                    Timer {
                        interval: 1000
                        running: true
                        repeat: true
                        onTriggered: hour.text = Qt.formatDateTime(new Date(), "HH")
                    }
                }

                Text {
                    id: minute
                    color: color2
                    font {
                        family: fontFamily
                        pixelSize: fontSize - 2
                    }
                    text: Qt.formatDateTime(new Date(), "mm")
                    Timer {
                        interval: 1000
                        running: true
                        repeat: true
                        onTriggered: minute.text = Qt.formatDateTime(new Date(), "mm")
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    calendar.visible ? calendar.visible = false : calendar.visible = true;
                    grid.month = Qt.formatDateTime(new Date(), "M") - 1;
                    grid.year = Qt.formatDateTime(new Date(), "yyyy");
                    grid.year++;
                    grid.year--;
                }
            }
        }

        // ============================================================================== #
        // Systray:                                                                       #
        // ============================================================================== #
        Column {
            id: systray
            padding: 5
            spacing: 5
            width: parent.width
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 }
            HoverHandler { id: trayHover }

            PopupWindow {
                id: trayMenu
                property var handle: null
                property var sub: null

                function open(item, menu) {
                    visible = false; sub = null; handle = menu
                    anchor.item = item; visible = true
                }

                anchor.edges: Edges.Right
                anchor.gravity: Edges.Right
                anchor.adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide
                anchor.rect.x: bar.width - 10
                anchor.rect.y: tray.y + clock.parent.y
                grabFocus: true
                implicitWidth: 360
                implicitHeight: list.implicitHeight + 10
                color: color0

                QsMenuOpener { id: main; menu: trayMenu.handle }
                QsMenuOpener { id: child; menu: trayMenu.sub }

                Column {
                    id: list
                    padding: 4
                    spacing: 2
                    x: 5; y: 5; width: parent.width - 10

                    Text {
                        visible: trayMenu.sub !== null
                        text: "‹ Back"; color: color2; padding: 8
                        MouseArea { anchors.fill: parent; onClicked: trayMenu.sub = null }
                    }

                    Repeater {
                        model: trayMenu.sub ? child.children : main.children
                        Rectangle {
                            required property QsMenuEntry modelData
                            width: list.width
                            height: modelData.isSeparator ? 1 : label.implicitHeight
                            color: modelData.isSeparator ? color8 : area.containsMouse ? color8 : "transparent"

                            Text {
                                id: label
                                visible: !modelData.isSeparator
                                width: parent.width; padding: 4; elide: Text.ElideRight
                                color: modelData.enabled ? color7 : color8
                                text: (modelData.checkState === Qt.Checked ? "✓ " : "") + modelData.text + (modelData.hasChildren ? " ›" : "")
                                font { family: fontFamily; pixelSize: fontSize; bold: true }
                            }
                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: modelData.enabled && !modelData.isSeparator
                                onClicked: {
                                    if (modelData.hasChildren) trayMenu.sub = modelData;
                                    else { modelData.triggered(); trayMenu.visible = false; }
                                }
                            }
                        }
                    }
                }
            }

            Repeater {
                model: SystemTray.items
                IconImage {
                    required property SystemTrayItem modelData
                    visible: trayHover.hovered || trayMenu.visible
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: modelData.icon
                    implicitSize: fontSize
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: e => {
                            if (e.button === Qt.LeftButton && !modelData.onlyMenu) modelData.activate();
                            else if (modelData.hasMenu) trayMenu.open(parent, modelData.menu);
                        }
                    }
                }
            }

            Text {
                text: icons[6]
                anchors.horizontalCenter: parent.horizontalCenter
                color: color2
                font { family: fontFamily; pixelSize: fontSize }
            }
        }

        // ============================================================================== #
        // Tooltip:                                                                       #
        // ============================================================================== #
        // Battery: ==============================================================================
        PopupWindow {
            anchor.window: bar
            anchor.rect.x: bar.width + 5
            anchor.rect.y: tray.y + battery.parent.y
            implicitWidth: batteryTooltip.width
            implicitHeight: batteryTooltip.height
            visible: laptop ? (batteryHoverHandler.hovered ? true : false) : false
            color: colorBg
            Rectangle {
                id: batteryTooltip
                color: color0
                width: childrenRect.width
                height: childrenRect.height
                Text {
                    id: batteryTooltipText
                    font {
                        family: fontFamily
                        pixelSize: fontSize
                    }
                    color: colorFg
                    text: "Battery:"
                }
            }
        }

        // Wifi: =================================================================================
        PopupWindow {
            anchor.window: bar
            anchor.rect.x: bar.width + 5
            anchor.rect.y: tray.y + wifi.parent.y
            implicitWidth: wifiTooltip.width
            implicitHeight: wifiTooltip.height
            visible: checkWifi.stdout.text.trim() === "up" ? (wifiHoverHandler.hovered ? true : false) : false
            color: colorBg
            Rectangle {
                id: wifiTooltip
                color: color0
                width: childrenRect.width
                height: childrenRect.height
                Text {
                    id: wifiTooltipText
                    font {
                        family: fontFamily
                        pixelSize: fontSize
                    }
                    color: colorFg
                    text: "Network:"
                }
            }
            Process {
                id: getSSID
                running: true
                command: ["sh", "-c", `nmcli -t -f active,ssid dev wifi | grep '^yes' | cut -d: -f2`]
                stdout: StdioCollector {
                    onStreamFinished: wifiTooltipText.text = "Network: " + text
                }
            }
            Timer {
                interval: 1000
                running: true
                repeat: true
                onTriggered: getSSID.running = true
            }
        }

        // ============================================================================== #
        // Calendar:                                                                      #
        // ============================================================================== #
        PopupWindow {
            id: calendar
            anchor.window: bar
            anchor.rect.x: parentWindow.width + 2
            anchor.rect.y: parentWindow.height - height - 40
            implicitWidth: 400
            implicitHeight: 325
            visible: false
            color: color0

            property list<string> months: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

            Text {
                id: lastMonth
                anchors.right: month.left
                anchors.verticalCenter: month.verticalCenter
                anchors.rightMargin: 5
                color: color6
                font {
                    family: fontFamily
                    pixelSize: 12
                    bold: true
                }
                text: icons[18]
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        grid.month === 0 ? grid.year-- : grid.year;
                        grid.month === 0 ? grid.month = 11 : grid.month--;
                    }
                }
            }

            Text {
                id: month
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.topMargin: 30
                anchors.leftMargin: 40
                color: color1
                font {
                    family: fontFamily
                    pixelSize: fontSize
                }
                text: calendar.months[grid.month]
            }

            Text {
                id: nextMonth
                anchors.left: month.right
                anchors.verticalCenter: month.verticalCenter
                anchors.leftMargin: 5
                color: color6
                font {
                    family: fontFamily
                    pixelSize: 12
                    bold: true
                }
                text: icons[19]
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        grid.month === 11 ? grid.year++ : grid.year;
                        grid.month === 11 ? grid.month = 0 : grid.month++;
                    }
                }
            }

            Text {
                id: lastYear
                anchors.right: year.left
                anchors.verticalCenter: year.verticalCenter
                anchors.rightMargin: 5
                color: color6
                font {
                    family: fontFamily
                    pixelSize: 12
                    bold: true
                }
                text: icons[18]
                MouseArea {
                    anchors.fill: parent
                    onClicked: grid.year--
                }
            }

            Text {
                id: year
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 30
                anchors.rightMargin: 40
                color: color1
                font {
                    family: fontFamily
                    pixelSize: fontSize
                }
                text: grid.year
            }

            Text {
                id: nextYear
                anchors.left: year.right
                anchors.verticalCenter: year.verticalCenter
                anchors.leftMargin: 5
                color: color6
                font {
                    family: fontFamily
                    pixelSize: 12
                    bold: true
                }
                text: icons[19]
                MouseArea {
                    anchors.fill: parent
                    onClicked: grid.year++
                }
            }

            DayOfWeekRow {
                id: day
                anchors.top: year.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 15
                locale: grid.locale
                Layout.fillWidth: true
                leftPadding: 25
                rightPadding: 25
                delegate: Text {
                    text: shortName
                    font {
                        family: fontFamily
                        pixelSize: fontSize
                    }
                    color: color6
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    required property string shortName
                }
            }

            MonthGrid {
                id: grid
                anchors.top: day.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                locale: Qt.locale("en_US")
                Layout.fillWidth: true
                leftPadding: 25
                rightPadding: 25
                delegate: Text {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: model.day
                    font {
                        family: fontFamily
                        pixelSize: fontSize
                    }
                    color: model.today ? color1 : (model.month === grid.month ? colorFg : color8)
                    required property var model
                }
            }
        }

        // ============================================================================== #
        // Popup:                                                                         #
        // ============================================================================== #
        PopupWindow {
            id: popupWindow
            anchor.window: bar
            anchor.rect.x: screen.width / 2 - (width / 2)
            anchor.rect.y: screen.height / 2 - (height / 2)
            implicitWidth: 480
            implicitHeight: 120
            visible: false
            color: colorBg

            Text {
                id: popupWindowText
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: 25
                color: colorFg
                font {
                    family: fontFamily
                    pixelSize: fontSize
                }
                text: "Install now or explore the live-session?"
            }

            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.bottomMargin: 15
                anchors.leftMargin: 35
                border.width: 1
                border.color: color8
                width: 190
                height: 35
                radius: 2
                color: color0

                Text {
                    id: popupWindowCancel
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: colorFg
                    font {
                        family: fontFamily
                        pixelSize: fontSize
                    }
                    text: "LIVE"
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: popupWindow.visible = false
                }
            }

            Rectangle {
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.bottomMargin: 15
                anchors.rightMargin: 35
                border.width: 1
                border.color: color8
                width: 190
                height: 35
                radius: 2
                color: color0

                Text {
                    id: popupWindowConfirm
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: colorFg
                    font {
                        family: fontFamily
                        pixelSize: fontSize
                    }
                    text: "INSTALL"
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        popupWindow.visible = false;
                        Quickshell.execDetached(installCmd);
                    }
                }
            }
        }
    }
}
