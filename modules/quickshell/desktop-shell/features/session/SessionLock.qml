import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import "../../components" as UI

Item {
    id: root

    property var clock
    property bool locked: false
    property string pendingPassword: ""
    property string errorMessage: ""
    property string wallpaperPath: ""
    readonly property string wallpaperSource: wallpaperPath ? "file://" + wallpaperPath : ""

    function requestLock() {
        root.errorMessage = "";
        root.pendingPassword = "";
        wallpaperState.reload();
        root.locked = true;
    }

    function authenticate(password) {
        if (pam.active)
            pam.abort();
        root.pendingPassword = password;
        root.errorMessage = "Authenticating...";
        if (!pam.start())
            root.errorMessage = "Unable to start authentication";
        else if (pam.responseRequired)
            pam.respond(root.pendingPassword);
    }

    onLockedChanged: {
        if (locked) {
            root.errorMessage = "";
            root.pendingPassword = "";
        } else if (pam.active) {
            pam.abort();
        }
    }

    FileView {
        id: wallpaperState

        path: Quickshell.env("HOME") + "/.config/quickshell/wallpaper-state"
        printErrors: false
        onLoaded: root.wallpaperPath = text().trim()
    }

    PamContext {
        id: pam

        config: "login"
        user: Quickshell.env("USER")
    }

    Connections {
        target: pam

        function onPamMessage() {
            if (pam.responseRequired)
                pam.respond(root.pendingPassword);
        }

        function onCompleted(result) {
            if (result === PamResult.Success) {
                root.errorMessage = "";
                root.locked = false;
            } else {
                root.pendingPassword = "";
                root.errorMessage = "Incorrect password";
            }
        }

        function onError() {
            root.errorMessage = pam.message || "Authentication error";
        }
    }

    WlSessionLock {
        id: sessionLock

        locked: root.locked

        surface: Component {
            WlSessionLockSurface {
                color: UI.Theme.background

                Image {
                    anchors.fill: parent
                    source: root.wallpaperSource
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }

                Rectangle {
                    anchors.fill: parent
                    color: "#55000000"
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: parent.height * 0.12
                    spacing: 4

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.clock ? Qt.formatDateTime(root.clock.date, "dddd, MMMM d") : ""
                        color: "#ddffffff"
                        font.pixelSize: 20
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.clock ? Qt.formatDateTime(root.clock.date, "HH:mm") : ""
                        color: "white"
                        font.pixelSize: 96
                        font.weight: Font.DemiBold
                    }
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.08
                    width: 220
                    spacing: 8

                    Rectangle {
                        width: parent.width
                        height: 34
                        radius: height / 2
                        color: "#33ffffff"
                        border.width: 1
                        border.color: passwordInput.activeFocus ? "#99ffffff" : "#33ffffff"

                        TextInput {
                            id: passwordInput

                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            verticalAlignment: TextInput.AlignVCenter
                            horizontalAlignment: TextInput.AlignHCenter
                            color: "white"
                            echoMode: TextInput.Password
                            font.pixelSize: 13
                            focus: true
                            Keys.onReturnPressed: {
                                root.authenticate(text);
                                text = "";
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: passwordInput.text.length === 0
                                text: "Enter Password"
                                color: "#99ffffff"
                                font.pixelSize: 13
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        height: 14
                        text: root.errorMessage
                        color: root.errorMessage === "Authenticating..." ? "#ccffffff" : "#ff8a8a"
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: 11
                    }
                }

                Component.onCompleted: passwordInput.forceActiveFocus()
            }
        }
    }
}
