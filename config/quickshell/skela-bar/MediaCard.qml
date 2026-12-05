import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Rectangle {
  id: card

  required property var player
  readonly property bool playing: player !== null && player.playbackState === MprisPlaybackState.Playing
  readonly property var entry: {
    DesktopEntries.applications.values
    return player && player.desktopEntry ? DesktopEntries.heuristicLookup(player.desktopEntry) : null
  }
  readonly property string appIcon: entry ? Quickshell.iconPath(entry.icon, true) : ""

  radius: 8
  color: Qt.rgba(0, 0.659, 0.973, playing ? 0.07 : 0.03)
  border.color: Qt.rgba(0, 0.659, 0.973, playing ? 0.35 : 0.12)
  border.width: 1

  function fmtTime(secs) {
    if (!secs || secs < 0 || !isFinite(secs)) return "0:00"
    var s = Math.floor(secs)
    var h = Math.floor(s / 3600)
    var m = Math.floor((s % 3600) / 60)
    var ss = s % 60
    var mm = h > 0 && m < 10 ? "0" + m : String(m)
    return (h > 0 ? h + ":" : "") + mm + ":" + (ss < 10 ? "0" : "") + ss
  }

  // Mpris position isn't pushed live; poll it while visible and playing
  Timer {
    interval: 1000; repeat: true
    running: card.visible && card.playing && card.player.positionSupported
    onTriggered: card.player.positionChanged()
  }

  Rectangle {
    id: artBox
    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
    width: parent.height - 20; height: width
    radius: 6
    color: Qt.rgba(0, 0.04, 0.1, 0.8)
    clip: true

    Image {
      id: art
      anchors.fill: parent
      source: card.player && card.player.trackArtUrl ? card.player.trackArtUrl : ""
      fillMode: Image.PreserveAspectCrop
      sourceSize.width: 256; sourceSize.height: 256
      asynchronous: true
      visible: status === Image.Ready
    }

    Image {
      anchors.centerIn: parent
      width: parent.width * 0.5; height: width
      source: card.appIcon
      sourceSize.width: 64; sourceSize.height: 64
      visible: !art.visible && card.appIcon !== ""
    }

    Text {
      anchors.centerIn: parent
      visible: !art.visible && card.appIcon === ""
      text: "♪"
      color: "#00a8f8"
      font.pixelSize: 32
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: if (card.player && card.player.canTogglePlaying) card.player.togglePlaying()
    }
  }

  Column {
    anchors {
      left: artBox.right; leftMargin: 12
      right: parent.right; rightMargin: 12
      verticalCenter: parent.verticalCenter
    }
    spacing: 3

    Text {
      width: parent.width
      text: card.player ? (card.player.identity || "").toUpperCase() : ""
      color: "#2d5070"
      font.family: "sans-serif"; font.pixelSize: 10; font.bold: true
      elide: Text.ElideRight
    }

    Text {
      width: parent.width
      text: card.player ? (card.player.trackTitle || "Unknown") : ""
      color: "#d0e4f8"
      font.family: "sans-serif"; font.pixelSize: 14
      elide: Text.ElideRight
    }

    Text {
      width: parent.width
      visible: text !== ""
      text: card.player ? (card.player.trackArtist || "") : ""
      color: "#7a9ec0"
      font.family: "sans-serif"; font.pixelSize: 12
      elide: Text.ElideRight
    }

    Item { width: 1; height: 4 }

    Row {
      spacing: 18

      Text {
        text: "⏮"
        color: "#7a9ec0"
        opacity: card.player && card.player.canGoPrevious ? 1 : 0.3
        font.pixelSize: 16
        MouseArea {
          anchors.fill: parent; anchors.margins: -4
          cursorShape: Qt.PointingHandCursor
          onClicked: if (card.player && card.player.canGoPrevious) card.player.previous()
        }
      }

      Text {
        text: card.playing ? "⏸" : "▶"
        color: "#00a8f8"
        font.pixelSize: 16
        MouseArea {
          anchors.fill: parent; anchors.margins: -4
          cursorShape: Qt.PointingHandCursor
          onClicked: if (card.player && card.player.canTogglePlaying) card.player.togglePlaying()
        }
      }

      Text {
        text: "⏭"
        color: "#7a9ec0"
        opacity: card.player && card.player.canGoNext ? 1 : 0.3
        font.pixelSize: 16
        MouseArea {
          anchors.fill: parent; anchors.margins: -4
          cursorShape: Qt.PointingHandCursor
          onClicked: if (card.player && card.player.canGoNext) card.player.next()
        }
      }
    }

    Item {
      width: parent.width
      height: 14
      visible: card.player !== null && card.player.lengthSupported && card.player.length > 0

      Rectangle {
        id: track
        anchors { left: parent.left; right: timeLabel.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        height: 3; radius: 2
        color: "#1a3050"

        Rectangle {
          height: parent.height; radius: 2
          color: "#00a8f8"
          width: card.player && card.player.length > 0
            ? parent.width * Math.max(0, Math.min(1, card.player.position / card.player.length)) : 0
        }

        MouseArea {
          anchors.fill: parent; anchors.topMargin: -6; anchors.bottomMargin: -6
          cursorShape: card.player && card.player.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: function(mouse) {
            if (card.player && card.player.canSeek)
              card.player.position = (mouse.x / track.width) * card.player.length
          }
        }
      }

      Text {
        id: timeLabel
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: card.player ? card.fmtTime(card.player.position) + " / " + card.fmtTime(card.player.length) : ""
        color: "#2d5070"
        font.family: "sans-serif"; font.pixelSize: 10
      }
    }
  }
}
