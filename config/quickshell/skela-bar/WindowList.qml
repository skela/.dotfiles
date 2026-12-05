import Quickshell
import Quickshell.Hyprland
import QtQuick

Item {
  id: list

  property var wsIcons: ({})
  property string wsFont: ""
  // 0 = show all workspaces
  property int filterWs: 0

  onVisibleChanged: if (!visible) filterWs = 0

  readonly property var allWindows: {
    var vals = Hyprland.toplevels.values
    var out = []
    for (var i = 0; i < vals.length; i++) {
      // Skip untitled or workspace-less helper windows (e.g. Bambu Studio spawns several)
      if (vals[i].title && vals[i].workspace) out.push(vals[i])
    }
    out.sort(function(a, b) { return wsKey(a.workspace) - wsKey(b.workspace) })
    return out
  }

  readonly property var windows: filterWs === 0 ? allWindows
    : allWindows.filter(function(t) { return t.workspace.id === list.filterWs })

  // Workspaces that currently have windows, in order
  readonly property var workspaces: {
    var seen = {}
    var out = []
    for (var i = 0; i < allWindows.length; i++) {
      var ws = allWindows[i].workspace
      if (!seen[ws.id]) { seen[ws.id] = true; out.push(ws) }
    }
    return out
  }

  // Specials (negative ids) sort after normal workspaces
  function wsKey(ws) {
    return ws.id < 0 ? 1000 - ws.id : ws.id
  }

  function appIdOf(t) {
    if (t.wayland && t.wayland.appId) return t.wayland.appId
    var ipc = t.lastIpcObject
    return ipc && ipc.class ? String(ipc.class) : ""
  }

  // Window classes that don't match their desktop entry
  readonly property var iconAliases: ({
    "bambustudio": "com.bambulab.BambuStudio",
    "bambu-studio": "com.bambulab.BambuStudio"
  })

  function iconFor(appId) {
    if (!appId) return ""
    DesktopEntries.applications.values
    var alias = iconAliases[appId.toLowerCase()]
    var entry = alias ? DesktopEntries.byId(alias) : DesktopEntries.heuristicLookup(appId)
    return Quickshell.iconPath(entry ? entry.icon : appId, true)
      || Quickshell.iconPath(appId.toLowerCase(), true)
  }

  function focusWindow(t) {
    if (!t.address) return
    var addr = t.address.startsWith("0x") ? t.address : "0x" + t.address
    Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({window=\"address:" + addr + "\"})"])
  }

  Text {
    id: header
    anchors { left: parent.left; verticalCenter: wsFilter.verticalCenter }
    text: "WINDOWS  " + list.windows.length
    color: headerMouse.containsMouse && list.filterWs !== 0 ? "#7a9ec0" : "#2d5070"
    font.family: "sans-serif"; font.pixelSize: 10; font.bold: true

    MouseArea {
      id: headerMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: list.filterWs !== 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: list.filterWs = 0
    }
  }

  Row {
    id: wsFilter
    anchors { left: header.right; leftMargin: 12; top: parent.top }
    spacing: 2

    Repeater {
      model: list.workspaces

      delegate: Rectangle {
        id: wsChip
        required property var modelData
        readonly property bool selected: list.filterWs === modelData.id

        width: 22; height: 16
        radius: 4
        color: selected ? Qt.rgba(0, 0.659, 0.973, 0.18)
          : wsChipMouse.containsMouse ? Qt.rgba(0, 0.659, 0.973, 0.08) : "transparent"

        Text {
          anchors.centerIn: parent
          text: wsChip.modelData.name.startsWith("special") ? "\uf005"
            : (list.wsIcons[wsChip.modelData.id] || String(wsChip.modelData.id))
          color: wsChip.selected ? "#00a8f8" : "#7a9ec0"
          opacity: list.filterWs === 0 || wsChip.selected || wsChipMouse.containsMouse ? 1 : 0.5
          font.family: list.wsFont
          font.pixelSize: 11
        }

        MouseArea {
          id: wsChipMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: list.filterWs = wsChip.selected ? 0 : wsChip.modelData.id
        }
      }
    }
  }

  GridView {
    id: grid
    anchors { left: parent.left; right: parent.right; top: wsFilter.bottom; topMargin: 4; bottom: parent.bottom }
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    readonly property int columns: width >= 560 ? 2 : 1
    cellWidth: Math.floor(width / columns)
    cellHeight: 26
    model: list.windows

    delegate: Item {
      id: row
      required property var modelData
      readonly property bool active: Hyprland.activeToplevel === modelData
      readonly property string appId: list.appIdOf(modelData)
      readonly property string icon: list.iconFor(appId)
      readonly property var ws: modelData.workspace

      width: grid.cellWidth
      height: grid.cellHeight

      Rectangle {
        anchors { fill: parent; rightMargin: 6; topMargin: 1; bottomMargin: 1 }
        radius: 5
        color: row.active ? Qt.rgba(0, 0.659, 0.973, 0.14)
          : rowMouse.containsMouse ? Qt.rgba(0, 0.659, 0.973, 0.07) : "transparent"
        border.color: row.modelData.urgent ? "#ff4060" : "transparent"
        border.width: 1

        Item {
          id: iconBox
          anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
          width: 16; height: 16

          Image {
            anchors.fill: parent
            source: row.icon
            sourceSize.width: 32; sourceSize.height: 32
            visible: row.icon !== ""
          }

          Text {
            anchors.centerIn: parent
            visible: row.icon === ""
            text: row.appId ? row.appId.charAt(0).toUpperCase() : "?"
            color: "#00a8f8"
            font.family: "sans-serif"; font.pixelSize: 12; font.bold: true
          }
        }

        Text {
          anchors {
            left: iconBox.right; leftMargin: 8
            right: wsBadge.left; rightMargin: 8
            verticalCenter: parent.verticalCenter
          }
          text: row.modelData.title || row.appId
          color: row.active ? "#d0e4f8" : "#7a9ec0"
          font.family: "sans-serif"; font.pixelSize: 12
          elide: Text.ElideRight
        }

        Text {
          id: wsBadge
          anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
          text: !row.ws ? "" : row.ws.name.startsWith("special") ? "★" : String(row.ws.id)
          color: row.active ? "#00a8f8" : "#2d5070"
          font.family: "sans-serif"; font.pixelSize: 10; font.bold: true
        }

        MouseArea {
          id: rowMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: list.focusWindow(row.modelData)
        }
      }
    }
  }
}
