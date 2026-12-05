import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Item {
  id: overview

  readonly property int cardWidth: 380
  readonly property int cardSpacing: 12
  readonly property int sectionGap: 32
  property var wsIcons: ({})
  property string wsFont: ""

  // Up to two players, playing ones first
  readonly property var players: {
    var vals = Mpris.players ? Mpris.players.values : []
    var all = []
    for (var i = 0; i < vals.length; i++) all.push(vals[i])
    var active = all.filter(function(p) { return p.playbackState !== MprisPlaybackState.Stopped })
    if (active.length === 0) active = all
    function rank(p) { return p.playbackState === MprisPlaybackState.Playing ? 0 : 1 }
    active.sort(function(a, b) { return rank(a) - rank(b) })
    return active.slice(0, 2)
  }

  WindowList {
    wsIcons: overview.wsIcons
    wsFont: overview.wsFont
    anchors {
      left: parent.left; leftMargin: 16
      right: media.left; rightMargin: overview.sectionGap
      top: parent.top; bottom: parent.bottom
    }
  }

  Item {
    id: media
    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; bottom: parent.bottom }
    width: overview.cardWidth * 2 + overview.cardSpacing

    Text {
      id: mediaHeader
      anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
      text: "NOW PLAYING"
      color: "#2d5070"
      font.family: "sans-serif"; font.pixelSize: 10; font.bold: true
    }

    Row {
      anchors { horizontalCenter: parent.horizontalCenter; top: mediaHeader.bottom; topMargin: 6; bottom: parent.bottom }
      spacing: overview.cardSpacing

      Repeater {
        model: overview.players
        delegate: MediaCard {
          required property var modelData
          player: modelData
          width: overview.cardWidth
          height: parent.height
        }
      }
    }

    Text {
      visible: overview.players.length === 0
      anchors.centerIn: parent
      text: "Nothing playing"
      color: "#2d5070"
      font.family: "sans-serif"; font.pixelSize: 13
    }
  }

  Launchers {
    anchors {
      left: media.right; leftMargin: overview.sectionGap
      right: parent.right; rightMargin: 16
      top: parent.top; bottom: parent.bottom
    }
  }
}
