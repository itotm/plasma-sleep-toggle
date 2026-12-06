/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

// Blocks automatic sleep ONLY (systemd-logind "sleep" inhibitor), so Plasma
// still dims the screen, turns it off and locks it on its usual timers.
// The inhibitor lives in a transient systemd user unit: it survives
// plasmashell restarts and ends with the user session.
PlasmoidItem {
    id: root

    readonly property string unitName: "plasma-sleep-toggle"
    property bool inhibited: false
    property bool busy: false

    // Icons from the icon theme; the bundled ones stand in when the theme
    // lacks them (Breeze has no caffeine cup, for example).
    readonly property string iconName: inhibited ? "caffeine-cup-full-symbolic" : "system-suspend"
    readonly property string bundledIcon: Qt.resolvedUrl(inhibited ? "../icons/sleep-blocked.svg"
                                                                   : "../icons/sleep-allowed.svg")
                                              .toString().replace(/^file:\/\//, "")

    preferredRepresentation: compactRepresentation
    Plasmoid.status: PlasmaCore.Types.ActiveStatus
    Plasmoid.icon: "system-suspend"

    toolTipMainText: inhibited ? i18n("Automatic sleep is disabled")
                               : i18n("Automatic sleep is enabled")
    toolTipSubText: inhibited ? i18n("The screen can still dim and turn off. Click to allow sleep again.")
                              : i18n("Click to prevent the system from going to sleep.")

    // Runs shell commands through the "executable" data engine.
    P5Support.DataSource {
        id: shell
        engine: "executable"
        connectedSources: []

        property var callbacks: ({})

        onNewData: (source, data) => {
            disconnectSource(source)
            const cb = callbacks[source]
            delete callbacks[source]
            if (cb) {
                cb(data["exit code"], (data["stdout"] || "").trim())
            }
        }

        function run(cmd, cb) {
            callbacks[cmd] = cb
            connectSource(cmd)
        }
    }

    function refresh() {
        shell.run("systemctl --user is-active " + unitName + ".service",
                  function (code, out) {
                      root.inhibited = (out === "active")
                      root.busy = false
                  })
    }

    function toggle() {
        if (busy) {
            return
        }
        busy = true
        if (inhibited) {
            shell.run("systemctl --user stop " + unitName + ".service",
                      function () { root.refresh() })
        } else {
            shell.run("systemd-run --user --collect --unit=" + unitName
                      + " --description='Sleep Toggle: automatic sleep blocked'"
                      + " systemd-inhibit --what=sleep --mode=block"
                      + " --who='Sleep Toggle'"
                      + " --why='Automatic sleep disabled by the user'"
                      + " sleep infinity",
                      function () { root.refresh() })
        }
    }

    // Keyboard shortcut assigned to the widget (right-click > Configure > Keyboard Shortcuts).
    Connections {
        target: Plasmoid
        function onActivated() { root.toggle() }
    }

    // Keep the state in sync if the unit is started or stopped from outside.
    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!root.busy) root.refresh()
    }

    // Same clickable icon for both representations: the widget never opens
    // a popup. A fullRepresentation is required, otherwise Plasma 6 leaves
    // the widget blank in a panel.
    Component {
        id: toggleIcon
        MouseArea {
            id: area
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton
            onClicked: root.toggle()

            Kirigami.Icon {
                anchors.fill: parent
                source: root.iconName
                fallback: root.bundledIcon
                // Both states are monochrome: drawing them as a mask in the
                // text color also recolors the bundled fallback icons.
                isMask: true
                color: Kirigami.Theme.textColor
                active: area.containsMouse
                opacity: root.busy ? 0.5 : 1.0
            }
        }
    }

    compactRepresentation: toggleIcon
    fullRepresentation: toggleIcon
}
