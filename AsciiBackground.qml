import QtQuick
import Quickshell
import Quickshell.Wayland

Item {
    id: root

    property int waveTick: 0

    function waveLine(pattern: string, shift: int) : string {
        var base = pattern.repeat(4);
        var offset = shift % pattern.length;
        return base.slice(offset, offset + 76);
    }

    width: 0
    height: 0

    Timer {
        interval: 420
        running: true
        repeat: true
        onTriggered: root.waveTick = (root.waveTick + 1) % 36
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: asciiBg

            required property var modelData

            screen: modelData
            WlrLayershell.namespace: "quickshell-ascii-bg"
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Column {
                anchors.centerIn: parent
                spacing: 0
                opacity: 0.36

                // Straw Hat Crown
                Text {
                    textFormat: Text.PlainText
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    color: "#ece2cd"
                    text: ["                           _..---======---.._                           ", "                       .-''  .:/\\/\\/\\/\\/\\:.  ''-.                       ", "                     .'   .:/              \\:.   '.                     ", "                    /   .:/    .::----::.    \\:.   \\                    ", "                   |   .:|   .:/        \\:.   |:.   |                   ", "                   |   .:|  .:|          |:.  |:.   |                   "].join("\n")
                }

                // Iconic Red Ribbon Band
                Text {
                    textFormat: Text.PlainText
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    color: "#d14949"
                    text: ["                  |==================================|                  ", "                  |##################################|                  "].join("\n")
                }

                // Straw Hat Brim
                Text {
                    textFormat: Text.PlainText
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    color: "#ece2cd"
                    text: ["          __.-----'----------------------------------'-----.__          ", "      .-''   ..--''                                  ''--..   ''-.      ", "    .'   .-''                                              ''-.   '.    ", "   (   .'    ..------------------------------------------..    '.   )   ", "    '-._    '                                              '    _.-'    ", "        ''--..__                                        __..--''        ", "                '''----........__________........----'''                "].join("\n")
                }

                Item {
                    width: 1
                    height: 22
                }

                // Drifting Grand Line Waves
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    textFormat: Text.PlainText
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 13
                    color: "#9db4c8"
                    opacity: 0.72
                    text: root.waveLine("  ~   .-~-.     ~   .   ~-.   .-~   ", root.waveTick) + "\n" + root.waveLine("    ~-.   .-~   ~     .-~-.     ~   ", root.waveTick + 12) + "\n" + root.waveLine("  .    ~     .-~-.   ~     ~-.    . ", root.waveTick + 24)
                }

            }

            mask: Region {
            }

        }

    }

}
