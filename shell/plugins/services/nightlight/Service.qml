import QtQuick
import Quickshell.Io
import "NightlightModel.js" as NightlightModel
import qs.Commons

Item {
  id: root

  // Injected by omarchy-shell (the first-party service loader).
  property var shell: null

  // Keep in sync with bin/omarchy-toggle-nightlight, which sets the same
  // temperatures for callers outside the shell (keybindings, menu, ssh).
  // Gentoo port: the port's one custom setting. "nightlight": { "temperature": 3500 } in the shell
  // config (port/session.json) sets the night temperature; without it, or outside 1000-5999 K
  // (6000 K and up reads as off), upstream's 4000 K. The menu toggles through this service, so
  // bin/omarchy-toggle-nightlight (not in port/bin) keeps 4000.
  readonly property var nightlightConfig: shell && shell.shellConfig && shell.shellConfig.nightlight
  readonly property int nightTemperature: {
    var t = Number(nightlightConfig ? nightlightConfig.temperature : NaN)
    return t >= 1000 && t < NightlightModel.IDENTITY_TEMPERATURE ? Math.round(t) : 4000
  }
  readonly property int dayTemperature: 6500

  property bool stateLoaded: false
  property var temperature: null
  readonly property bool enabled: stateLoaded && NightlightModel.isNightlight(temperature)

  property bool sunAvailable: false
  property bool hasPendingTemperature: false
  property int pendingTemperature: 0

  function refresh() {
    if (!statusProbe.running) statusProbe.running = true
  }

  function setNightlight(value) {
    applyTemperature(value ? nightTemperature : dayTemperature)
  }

  function toggle() {
    setNightlight(!enabled)
  }

  function applyTemperature(temp) {
    root.temperature = temp
    root.stateLoaded = true

    if (applyProcess.running) {
      root.pendingTemperature = temp
      root.hasPendingTemperature = true
      return
    }

    runApply(temp)
  }

  function runApply(temp) {
    if (!sunAvailable && !sunProcess.running) {
      pendingTemperature = temp
      sunProcess.running = true
      startupTimer.restart()
      return
    }
    if (startupTimer.running) {
      pendingTemperature = temp
      return
    }
    applyProcess.command = ["bash", "-c",
      "hyprctl hyprsunset temperature " + Number(temp) +
      // Even daylight tints the screen, so off also restores the identity matrix
      (temp === dayTemperature ? " && hyprctl hyprsunset identity" : "")]
    applyProcess.running = true
  }

  Process {
    id: statusProbe
    command: ["hyprctl", "hyprsunset", "temperature"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.temperature = NightlightModel.temperatureFromOutput(text)
        root.sunAvailable = root.temperature !== null
        root.stateLoaded = true
      }
    }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.temperature = null
        root.sunAvailable = false
        root.stateLoaded = true
      }
    }
  }

  Process {
    id: sunProcess
    command: ["setpriv", "--pdeathsig", "TERM", "hyprsunset"]
  }

  Timer {
    id: startupTimer
    interval: 1000
    onTriggered: {
      if (sunProcess.running) root.runApply(root.pendingTemperature)
      else root.refresh()
    }
  }

  Process {
    id: applyProcess
    onExited: function() {
      if (root.hasPendingTemperature) {
        root.hasPendingTemperature = false
        root.runApply(root.pendingTemperature)
        return
      }

      root.refresh()
    }
  }

  Component.onCompleted: refresh()

  ShellIpc {
    target: "nightlight"

    function status(): string {
      return JSON.stringify({ enabled: root.enabled, temperature: root.temperature })
    }

    function refresh(): void {
      root.refresh()
    }

    function enable(): string {
      root.setNightlight(true)
      return "enabled"
    }

    function disable(): string {
      root.setNightlight(false)
      return "disabled"
    }

    function toggle(): string {
      var enabling = !root.enabled
      root.setNightlight(enabling)
      return enabling ? "enabled" : "disabled"
    }
  }
}
