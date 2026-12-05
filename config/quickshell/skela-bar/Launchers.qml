import Quickshell
import Quickshell.Hyprland
import QtQuick

Item {
  id: launchers

  // id: desktop entry id, command: fallback if the entry can't be found,
  // classes: window classes used for the "running" dot
  property var apps: [
    { name: "Firefox", id: "firefox", command: ["firefox"], classes: ["firefox"] },
    { name: "YT Music", id: "youtube-music-desktop-app", command: ["youtube-music-desktop-app"],
      classes: ["youtube-music-desktop-app"] },
    { name: "Bambu", id: "com.bambulab.BambuStudio", command: ["flatpak", "run", "com.bambulab.BambuStudio"],
      classes: ["bambustudio", "bambu-studio"] },
    { name: "GIMP", id: "gimp", command: ["gimp"], classes: ["gimp"] },
    { name: "Inkscape", id: "org.inkscape.Inkscape", command: ["inkscape"], classes: ["org.inkscape.inkscape", "inkscape"] },
    { name: "Slack", id: "slack", command: ["slack"], classes: ["slack"] },
    { name: "Discord", id: "discord", command: ["discord"], classes: ["discord"] }
  ]

  readonly property var runningClasses: {
    var vals = Hyprland.toplevels.values
    var out = {}
    for (var i = 0; i < vals.length; i++) {
      var t = vals[i]
      var cls = t.wayland && t.wayland.appId ? t.wayland.appId
        : (t.lastIpcObject && t.lastIpcObject.class ? String(t.lastIpcObject.class) : "")
      if (cls) out[cls.toLowerCase()] = true
    }
    return out
  }

  Text {
    id: header
    anchors { right: parent.right; top: parent.top }
    text: "LAUNCH"
    color: "#2d5070"
    font.family: "sans-serif"; font.pixelSize: 10; font.bold: true
  }

  Row {
    anchors { right: parent.right; top: header.bottom; topMargin: 6 }
    spacing: 6

    Repeater {
      model: launchers.apps

      delegate: Rectangle {
        id: tile
        required property var modelData
        readonly property var entry: {
          DesktopEntries.applications.values
          return DesktopEntries.byId(modelData.id)
        }
        readonly property string icon: Quickshell.iconPath(entry ? entry.icon : modelData.id, true)
        readonly property bool running: {
          for (var i = 0; i < modelData.classes.length; i++)
            if (launchers.runningClasses[modelData.classes[i]]) return true
          return false
        }

        width: 84; height: 92
        radius: 10
        color: tileMouse.containsMouse ? Qt.rgba(0, 0.659, 0.973, 0.1) : "transparent"
        border.color: tileMouse.containsMouse ? Qt.rgba(0, 0.659, 0.973, 0.3) : "transparent"
        border.width: 1

        Image {
          id: tileIcon
          anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 10 }
          width: 52; height: 52
          source: tile.icon
          sourceSize.width: 104; sourceSize.height: 104
          visible: tile.icon !== ""
        }

        Text {
          anchors.centerIn: tileIcon
          visible: tile.icon === ""
          text: tile.modelData.name.charAt(0)
          color: "#00a8f8"
          font.family: "sans-serif"; font.pixelSize: 32; font.bold: true
        }

        Text {
          anchors { horizontalCenter: parent.horizontalCenter; top: tileIcon.bottom; topMargin: 6 }
          width: parent.width - 4
          horizontalAlignment: Text.AlignHCenter
          text: tile.modelData.name
          color: tileMouse.containsMouse ? "#d0e4f8" : "#7a9ec0"
          font.family: "sans-serif"; font.pixelSize: 11
          elide: Text.ElideRight
        }

        Rectangle {
          visible: tile.running
          anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 }
          width: 5; height: 5; radius: 2.5
          color: "#00a8f8"
        }

        MouseArea {
          id: tileMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (tile.entry) tile.entry.execute()
            else Quickshell.execDetached(tile.modelData.command)
          }
        }
      }
    }
  }
}
