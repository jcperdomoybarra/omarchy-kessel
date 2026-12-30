import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "jcperdomoybarra.kessel-cdp"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool cdpEnabled: false
  property bool cdpReachable: false
  property int tabCount: 0
  property bool busy: false
  property bool refreshQueued: false

  // Passive Wayland click-through overlay state (0 ms Kessel overhead via UNIX socket).
  property bool overlayActive: false
  property real overlayTargetX: 0
  property real overlayTargetY: 0
  property string overlayCaption: ""
  property int overlayPulseSerial: 0

  readonly property bool isPrimaryOverlayHost: {
    if (!root.bar) return false
    if (typeof root.bar.moduleWidgets !== "function") return true
    var peers = root.bar.moduleWidgets(root.moduleName)
    return !peers || peers.length === 0 || peers[0] === root
  }
  readonly property int maxOverlayLineBytes: 1024
  readonly property int maxOverlayConnBytes: 8192

  readonly property string overlaySocketPath: {
    var rt = Quickshell.env("XDG_RUNTIME_DIR")
    return (rt && rt.length > 0) ? (rt + "/kessel-overlay.sock") : ""
  }

  readonly property string kesselBin: Quickshell.env("HOME") + "/.local/bin/kessel"
  readonly property string configPath: {
    var xdg = Quickshell.env("XDG_CONFIG_HOME")
    return (xdg && xdg.length > 0 ? xdg : Quickshell.env("HOME") + "/.config") + "/kessel/cdp.json"
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  function applyPayload(rawText) {
    if (!rawText) return
    try {
      var data = JSON.parse(rawText)
      if (typeof data.enabled === "boolean") root.cdpEnabled = data.enabled
      if (typeof data.reachable === "boolean") root.cdpReachable = data.reachable
      else if (!root.cdpEnabled) root.cdpReachable = false
      if (typeof data.tabs === "number" && data.tabs >= 0) root.tabCount = Math.min(999, Math.floor(data.tabs))
      else if (!root.cdpEnabled) root.tabCount = 0
    } catch (e) {
      // Ignore malformed output; keep last known safe state.
    }
  }

  function formatOverlayCaption(action, label) {
    var act = String(action || "").trim()
    var lbl = String(label || "").trim()
    if (act === "click_text" || act === "click_xy" || act === "press") act = "click"
    else if (act === "fill" || act === "type") act = "type"
    var text = lbl.length > 0 ? (act + " · " + lbl) : act
    return text.slice(0, 64)
  }

  function handleOverlayLine(line) {
    if (!line || line.length > 1024) return
    try {
      var ev = JSON.parse(line)
      var x = Number(ev.x)
      var y = Number(ev.y)
      if (!isFinite(x) || !isFinite(y)) return
      var w = Number(ev.w)
      var h = Number(ev.h)
      root.overlayTargetX = (isFinite(w) && w > 1) ? (x + w / 2) : x
      root.overlayTargetY = (isFinite(h) && h > 1) ? (y + h / 2) : y
      root.overlayCaption = formatOverlayCaption(ev.action, ev.label)
      root.overlayPulseSerial += 1
      root.overlayActive = true
      overlayHideTimer.restart()
    } catch (e) {
      // Ignore malformed payloads.
    }
  }

  function refresh() {
    if (statusProc.running) {
      root.refreshQueued = true
      return
    }
    root.refreshQueued = false
    statusProc.running = true
  }

  Component.onCompleted: refresh()

  FileView {
    id: configWatcher
    path: root.configPath
    watchChanges: true
    printErrors: false
    onFileChanged: root.refresh()
  }

  // Adaptive fallback: FileView can fire before the browser binds its port or miss atomic replaces.
  Timer {
    id: pollTimer
    interval: root.cdpEnabled ? (root.cdpReachable ? 3000 : 1000) : 5000
    running: !root.busy
    repeat: true
    onTriggered: root.refresh()
  }

  Timer {
    id: overlayHideTimer
    interval: 3000
    repeat: false
    onTriggered: root.overlayActive = false
  }

  SocketServer {
    active: root.isPrimaryOverlayHost && root.overlaySocketPath.length > 0
    path: root.overlaySocketPath
    handler: Socket {
      id: clientSocket
      property string pendingBuf: ""
      property int totalBytes: 0

      parser: SplitParser {
        splitMarker: ""
        onRead: function(chunk) {
          if (!chunk) return
          clientSocket.totalBytes += chunk.length
          if (clientSocket.totalBytes > root.maxOverlayConnBytes) {
            clientSocket.pendingBuf = ""
            clientSocket.connected = false
            return
          }
          clientSocket.pendingBuf += chunk
          if (clientSocket.pendingBuf.length > root.maxOverlayLineBytes && clientSocket.pendingBuf.indexOf("\n") === -1) {
            clientSocket.pendingBuf = ""
            clientSocket.connected = false
            return
          }
          var nl = clientSocket.pendingBuf.indexOf("\n")
          while (nl !== -1) {
            var line = clientSocket.pendingBuf.slice(0, nl)
            clientSocket.pendingBuf = clientSocket.pendingBuf.slice(nl + 1)
            if (line.length <= root.maxOverlayLineBytes) {
              root.handleOverlayLine(line)
            }
            nl = clientSocket.pendingBuf.indexOf("\n")
          }
          if (clientSocket.pendingBuf.length > root.maxOverlayLineBytes) {
            clientSocket.pendingBuf = ""
            clientSocket.connected = false
          }
        }
      }
    }
  }

  Variants {
    model: root.isPrimaryOverlayHost ? Quickshell.screens : []

    PanelWindow {
      id: overlayWin
      required property var modelData
      screen: modelData

      readonly property real scrX: modelData ? modelData.x : 0
      readonly property real scrY: modelData ? modelData.y : 0
      readonly property real scrW: modelData ? modelData.width : 0
      readonly property real scrH: modelData ? modelData.height : 0
      readonly property real localX: root.overlayTargetX - scrX
      readonly property real localY: root.overlayTargetY - scrY
      readonly property bool onThisScreen: root.overlayActive
        && scrW > 0 && scrH > 0
        && localX >= -40 && localX <= scrW + 40
        && localY >= -40 && localY <= scrH + 40

      visible: root.overlayActive
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "kessel-overlay"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}

      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }

      Item {
        id: marker
        visible: overlayWin.onThisScreen
        x: Math.max(8, Math.min(overlayWin.scrW - 8, overlayWin.localX))
        y: Math.max(8, Math.min(overlayWin.scrH - 8, overlayWin.localY))
        opacity: overlayWin.onThisScreen ? 1 : 0

        Behavior on x {
          NumberAnimation { duration: Style.duration(160); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
        }
        Behavior on y {
          NumberAnimation { duration: Style.duration(160); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
        }
        Behavior on opacity {
          NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic }
        }

        Rectangle {
          id: ripple
          anchors.centerIn: parent
          width: 14
          height: 14
          radius: width / 2
          color: "transparent"
          border.width: 2
          border.color: Commons.Color.accent
          opacity: 0

          Connections {
            target: root
            function onOverlayPulseSerialChanged() {
              if (!overlayWin.onThisScreen) return
              rippleAnim.restart()
            }
          }

          ParallelAnimation {
            id: rippleAnim
            NumberAnimation { target: ripple; property: "width"; from: 16; to: 56; duration: Style.duration(340); easing.type: Easing.OutCubic }
            NumberAnimation { target: ripple; property: "height"; from: 16; to: 56; duration: Style.duration(340); easing.type: Easing.OutCubic }
            NumberAnimation { target: ripple; property: "opacity"; from: 0.95; to: 0; duration: Style.duration(340); easing.type: Easing.OutCubic }
          }
        }

        Rectangle {
          anchors.centerIn: parent
          width: 16
          height: 16
          radius: 8
          color: Commons.Color.accent
          border.width: 2.5
          border.color: Commons.Color.background
        }

        Rectangle {
          visible: root.overlayCaption.length > 0
          x: (marker.x + width + 24 > overlayWin.scrW) ? (-width - 14) : 14
          y: (marker.y + height + 16 > overlayWin.scrH) ? (-height - 10) : -height / 2
          width: pillText.implicitWidth + Style.space(14)
          height: pillText.implicitHeight + Style.space(8)
          radius: height / 2
          color: Commons.Color.popups.background
          border.width: 1
          border.color: Commons.Color.accent

          Text {
            id: pillText
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: root.overlayCaption
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            font.bold: true
          }
        }
      }
    }
  }

  Process {
    id: statusProc
    command: [root.kesselBin, "cdp", "status", "--json"]
    stdout: StdioCollector {
      onStreamFinished: root.applyPayload(this.text)
    }
    onExited: function() {
      if (root.refreshQueued) Qt.callLater(root.refresh)
    }
  }

  Process {
    id: actionProc
    stdout: StdioCollector {
      onStreamFinished: root.applyPayload(this.text)
    }
    onExited: function() {
      root.busy = false
      Qt.callLater(root.refresh)
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    active: root.cdpEnabled
    text: root.cdpEnabled
      ? (root.cdpReachable ? ("\u{F0B12} " + Commons.I18n.formatNumber(root.tabCount)) : "\u{F0B12}")
      : "\u{F0C09}"
    tooltipText: {
      if (root.busy) return strings.t("tooltip.busy")
      if (!root.cdpEnabled) return strings.t("tooltip.off")
      if (!root.cdpReachable) return strings.t("tooltip.onClosed")
      return strings.tn("tooltip.on", root.tabCount).arg(Commons.I18n.formatNumber(root.tabCount))
    }
    onPressed: function(mouseButton) {
      if (root.busy || actionProc.running) return
      root.busy = true
      if (mouseButton === Qt.RightButton) {
        actionProc.command = [root.kesselBin, "cdp", "launch", "--json"]
      } else {
        actionProc.command = [root.kesselBin, "cdp", "toggle", "--launch", "--json"]
      }
      actionProc.running = true
    }
  }
}
