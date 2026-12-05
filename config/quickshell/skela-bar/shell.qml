//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick

ShellRoot {
  id: shellRoot
  property bool barVisible: true
  property bool overlayPinned: false
  property bool magicWorkspaceOpen: false
  property bool magicWorkspaceInitialized: false
  property string hostname: ""
  property int previousWorkspaceId: 1
  property int currentWorkspaceId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
  property int lastWorkspaceId: currentWorkspaceId

  onCurrentWorkspaceIdChanged: {
    if (currentWorkspaceId === 11 && lastWorkspaceId !== 11)
      previousWorkspaceId = lastWorkspaceId
    lastWorkspaceId = currentWorkspaceId
  }

  function toggleCalendarWorkspace(): void {
    const current = Hyprland.focusedWorkspace
    if (!current) return

    let target = 11
    if (current.id === 11) {
      target = previousWorkspaceId > 0 && previousWorkspaceId !== 11
        ? previousWorkspaceId : 1
    } else {
      previousWorkspaceId = current.id
    }

    calendarWorkspaceProcess.targetId = target
    if (!calendarWorkspaceProcess.running)
      calendarWorkspaceProcess.running = true
  }

  function toggleMagicWorkspace(): void {
    if (magicWorkspaceToggleProcess.running) return
    magicWorkspaceInitialized = true
    magicWorkspaceOpen = !magicWorkspaceOpen
    magicWorkspaceToggleProcess.running = true
  }

  Process {
    command: ["bash", "-c",
      "hyprctl monitors -j | jq -r 'any(.[]; .specialWorkspace.name == \"special:magic\")'"]
    running: true
    stdout: SplitParser {
      onRead: function(line) {
        if (!shellRoot.magicWorkspaceInitialized) {
          shellRoot.magicWorkspaceOpen = line.trim() === "true"
          shellRoot.magicWorkspaceInitialized = true
        }
      }
    }
  }

  Process {
    id: calendarWorkspaceProcess
    property int targetId: 11
    command: ["/home/skela/.dotfiles/config/hypr/scripts/qtile_like_swap.sh", String(targetId)]
  }

  Process {
    id: magicWorkspaceToggleProcess
    command: ["hyprctl", "dispatch", 'hl.dsp.workspace.toggle_special("magic")']
    onExited: function(exitCode) {
      if (exitCode !== 0) shellRoot.magicWorkspaceOpen = !shellRoot.magicWorkspaceOpen
    }
  }

  Process {
    command: ["hostname"]
    running: true
    stdout: SplitParser {
      onRead: data => hostname = data.trim()
    }
  }

  IpcHandler {
    target: "bar"
    function toggle(): void { barVisible = !barVisible }
  }

  IpcHandler {
    target: "overlay"
    function toggle(): void { overlayPinned = !overlayPinned }
  }

  IpcHandler {
    target: "calendarWorkspace"
    function toggle(): void { shellRoot.toggleCalendarWorkspace() }
  }

  IpcHandler {
    target: "magicWorkspace"
    function toggle(): void { shellRoot.toggleMagicWorkspace() }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: panelWindow
      required property var modelData

      readonly property string primaryScreen: hostname === "dark" ? "DP-4" : hostname === "sparky" ? "eDP-1" : "DP-1"
      readonly property bool isPrimary: modelData.name === primaryScreen

      screen: modelData
      implicitHeight: isPrimary && barVisible ? 248 : 0
      exclusiveZone: isPrimary && barVisible ? 28 : 0
      anchors { top: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      color: "transparent"

      mask: Region { item: inputMask }

      Item {
        id: inputMask
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: (barItem.titleExpanded || overlayPinned) ? 248 : 28
      }


      Rectangle {
        id: barRect
        visible: isPrimary && barVisible
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: 28
        color: "#050812"
        Bar {
          id: barItem
          anchors.fill: parent
          magicWorkspaceOpen: shellRoot.magicWorkspaceOpen
          onMagicWorkspaceToggleRequested: shellRoot.toggleMagicWorkspace()
          onCalendarWorkspaceToggleRequested: shellRoot.toggleCalendarWorkspace()
        }
      }

      // Combined info expansion
      Rectangle {
        visible: isPrimary && barVisible && (barItem.titleExpanded || overlayPinned)
        anchors { top: parent.top; topMargin: 28; left: parent.left; right: parent.right }
        height: 220
        color: "#050812"
        onVisibleChanged: if (visible) Hyprland.refreshToplevels()

        // Keep panel open while hovered, close when mouse leaves.
        // HoverHandler stays hovered over child MouseAreas, unlike a sibling MouseArea.
        HoverHandler {
          onHoveredChanged: {
            barItem.overlayHovered = hovered
            if (!hovered) barItem.titleExpanded = false
          }
        }
        Rectangle {
          anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
          height: 1
          color: "#00a8f8"
        }

        Overview {
          wsIcons: barItem.wsIcons
          wsFont: barItem.wsFont
          anchors {
            top: parent.top; topMargin: 10
            left: parent.left; right: parent.right
            bottom: statsStrip.top; bottomMargin: 10
          }
        }

        // ── Bottom stats strip ────────────────────────────────────────────
        Rectangle {
          id: statsStrip
          anchors { bottom: parent.bottom; bottomMargin: 1; left: parent.left; right: parent.right }
          height: 28
          color: Qt.rgba(0, 0.04, 0.1, 0.6)

          Row {
            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter }
            spacing: 2

            // Volume
            Rectangle {
              width: volOverlayRow.implicitWidth + 16; height: 22
              radius: 5; color: "transparent"
              Row {
                id: volOverlayRow
                anchors.centerIn: parent
                spacing: 5
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: "VOL"
                  color: "#2d5070"
                  font.family: "sans-serif"; font.pixelSize: 10; font.bold: true
                }
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: barItem.audioMuted ? "muted" : (barItem.audioVolume + "%")
                  color: barItem.audioMuted ? "#2d5070" : "#7a9ec0"
                  font.family: "sans-serif"; font.pixelSize: 12
                }
              }
              MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: function(mouse) {
                  if (mouse.button === Qt.RightButton) {
                    if (!barItem.pavuProc.running) barItem.pavuProc.running = true
                  } else {
                    if (barItem.audioSink && barItem.audioSink.audio)
                      barItem.audioSink.audio.muted = !barItem.audioSink.audio.muted
                  }
                }
                onWheel: function(wheel) {
                  if (!barItem.audioSink || !barItem.audioSink.audio) return
                  var delta = wheel.angleDelta.y > 0 ? 0.03 : -0.03
                  barItem.audioSink.audio.volume = Math.max(0, Math.min(1.5, barItem.audioSink.audio.volume + delta))
                }
              }
            }

            Text { text: "·"; color: "#1a3050"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }

            // CPU
            Rectangle {
              width: cpuOverlayRow.implicitWidth + 16; height: 22
              radius: 5; color: "transparent"
              Row {
                id: cpuOverlayRow
                anchors.centerIn: parent
                spacing: 5
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: "CPU"
                  color: barItem.cpuPct > 85 ? "#7a1020" : "#2d5070"
                  font.family: "sans-serif"; font.pixelSize: 10; font.bold: true
                }
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: barItem.cpuPct + "%"
                  color: barItem.cpuPct > 85 ? "#ff4060" : "#7a9ec0"
                  font.family: "sans-serif"; font.pixelSize: 12
                }
              }
            }

            Text { text: "·"; color: "#1a3050"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }

            // RAM
            Rectangle {
              width: memOverlayRow.implicitWidth + 16; height: 22
              radius: 5; color: "transparent"
              Row {
                id: memOverlayRow
                anchors.centerIn: parent
                spacing: 5
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: "RAM"
                  color: barItem.memPct > 85 ? "#7a1020" : "#2d5070"
                  font.family: "sans-serif"; font.pixelSize: 10; font.bold: true
                }
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: barItem.memPct + "%"
                  color: barItem.memPct > 85 ? "#ff4060" : "#7a9ec0"
                  font.family: "sans-serif"; font.pixelSize: 12
                }
              }
            }

            Text { text: "·"; color: "#1a3050"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }

            // Temperature
            Rectangle {
              width: tempOverlayRow.implicitWidth + 16; height: 22
              radius: 5; color: "transparent"
              Row {
                id: tempOverlayRow
                anchors.centerIn: parent
                spacing: 5
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: "TEMP"
                  color: barItem.tempC >= 80 ? "#7a1020" : "#2d5070"
                  font.family: "sans-serif"; font.pixelSize: 10; font.bold: true
                }
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: barItem.tempC + "°C"
                  color: barItem.tempC >= 80 ? "#ff4060" : "#7a9ec0"
                  font.family: "sans-serif"; font.pixelSize: 12
                }
              }
            }

            Text { text: "·"; color: "#1a3050"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }

            // Battery
            Rectangle {
              visible: barItem.batteryPresent
              width: batOverlayRow.implicitWidth + 16; height: 22
              radius: 5; color: "transparent"
              Row {
                id: batOverlayRow
                anchors.centerIn: parent
                spacing: 5
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: "BAT"
                  color: barItem.batteryLow ? "#7a1020" : "#2d5070"
                  font.family: "sans-serif"; font.pixelSize: 10; font.bold: true
                }
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: barItem.batteryPct + "%"
                    + (barItem.batteryStatus === "Charging" ? " charging" : "")
                    + (barItem.batteryTimeLabel ? " (" + barItem.batteryTimeLabel
                        + (barItem.batteryStatus === "Charging" ? " to full" : " left") + ")" : "")
                  color: barItem.batteryLow ? "#ff4060" : (barItem.batteryStatus === "Charging" ? "#00a8f8" : "#7a9ec0")
                  font.family: "sans-serif"; font.pixelSize: 12
                }
              }
            }

            Text { text: "·"; color: "#1a3050"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }

            // Network
            Rectangle {
              width: netOverlayRow.implicitWidth + 16; height: 22
              radius: 5; color: "transparent"
              Row {
                id: netOverlayRow
                anchors.centerIn: parent
                spacing: 5
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: "NET"
                  color: barItem.netConnected ? "#2d5070" : "#7a1020"
                  font.family: "sans-serif"; font.pixelSize: 10; font.bold: true
                }
                Text {
                  height: 16; verticalAlignment: Text.AlignVCenter
                  text: barItem.netConnected ? barItem.netLabel.replace(barItem.netIcon, "").trim() : "disconnected"
                  color: barItem.netConnected ? "#7a9ec0" : "#ff4060"
                  font.family: "sans-serif"; font.pixelSize: 12
                }
              }
            }
          }

          // (no bell here — moved back to bar)
        }
      }
    }
  }
}
