import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "MenuModel.js" as MenuModel

ShellRoot {
    id: root

    property string configPath: Quickshell.env("ZENTOS_MENU_CONFIG") !== "" ? Quickshell.env("ZENTOS_MENU_CONFIG") : (Quickshell.env("HOME") + "/.config/zentos/menu.jsonc")
    property var menuModel: ({ title: "ZentrOS", items: ({ root: { id: "root", parent: "", label: "ZentrOS", icon: "", action: "", description: "", title: "", kind: "menu" } }), order: ["root"] })
    property var stack: ["root"]
    property string query: ""
    property bool closing: false

    function currentId() { return stack.length > 0 ? stack[stack.length - 1] : "root" }
    function currentItem() { return MenuModel.getItem(menuModel, currentId()) }
    function currentItems() { return MenuModel.filterItems(MenuModel.children(menuModel, currentId()), query) }

    function reloadMenu() {
        menuFile.reload();
    }

    function openSubmenu(id) {
        query = "";
        searchInput.text = "";
        stack = stack.concat([id]);
        listView.currentIndex = 0;
    }

    function goBackOrClose() {
        if (query.length > 0) {
            query = "";
            searchInput.text = "";
            return;
        }
        if (stack.length > 1) {
            var next = stack.slice(0, stack.length - 1);
            stack = next;
            listView.currentIndex = 0;
        } else {
            closeMenu();
        }
    }

    function closeMenu() {
        if (closing) return;
        closing = true;
        fadeOut.start();
    }

    function runAction(cmd) {
        if (!cmd || cmd.length === 0) return;
        Quickshell.execDetached(["bash", "-lc", cmd]);
        closeMenu();
    }

    function activateCurrent() {
        var items = currentItems();
        var idx = listView.currentIndex;
        if (idx < 0 || idx >= items.length) idx = 0;
        if (items.length === 0) return;
        var it = items[idx];
        if (it.action && it.action.length > 0) {
            runAction(it.action);
        } else if (MenuModel.hasChildren(menuModel, it.id)) {
            openSubmenu(it.id);
        }
    }

    function moveSelection(delta) {
        var items = currentItems();
        if (items.length === 0) return;
        var next = listView.currentIndex + delta;
        if (next < 0) next = 0;
        if (next >= items.length) next = items.length - 1;
        listView.currentIndex = next;
        listView.positionViewAtIndex(next, ListView.Contain);
    }

    FileView {
        id: menuFile
        path: root.configPath
        blockLoading: true
        onLoaded: {
            try {
                root.menuModel = MenuModel.parseMenu(menuFile.text());
                root.stack = ["root"];
                root.query = "";
                searchInput.text = "";
                listView.currentIndex = 0;
            } catch (e) {
                console.log("zentos-menu: failed to parse menu:", e);
            }
        }
    }

    Component.onCompleted: reloadMenu()

    PanelWindow {
        id: win
        visible: true
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "zentos-menu"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        property real reveal: 0

        Rectangle {
            id: scrim
            anchors.fill: parent
            color: "#141820"
            opacity: 0.28 * win.reveal

            MouseArea {
                anchors.fill: parent
                onClicked: function(mouse) {
                    var p = card.mapFromItem(scrim, mouse.x, mouse.y);
                    if (p.x < 0 || p.y < 0 || p.x > card.width || p.y > card.height) root.closeMenu();
                }
            }
        }

        Rectangle {
            id: card
            width: 540
            height: Math.min(mainCol.implicitHeight + 28, parent.height - 120)
            radius: 14
            color: "#2e3440"
            border.color: "#88c0d0"
            border.width: 1
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: (1 - win.reveal) * 10
            opacity: 0.85 + 0.15 * win.reveal
            clip: true

            ColumnLayout {
                id: mainCol
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: MenuModel.breadcrumb(root.menuModel, root.stack)
                    color: "#88c0d0"
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: {
                        var it = root.currentItem();
                        return it ? (it.title || it.label || "ZentrOS") : "ZentrOS";
                    }
                    color: "#eceff4"
                    font.pixelSize: 22
                    font.bold: true
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: {
                        var it = root.currentItem();
                        return (it && it.description) ? it.description : "Type to filter • Enter to run • Esc to close";
                    }
                    color: "#d8dee9"
                    opacity: 0.72
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 10
                    color: "#3b4252"
                    border.color: searchInput.activeFocus ? "#88c0d0" : "#4c566a"
                    border.width: 1

                    TextInput {
                        id: searchInput
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#eceff4"
                        selectionColor: "#88c0d0"
                        selectedTextColor: "#2e3440"
                        font.pixelSize: 14
                        focus: true
                        clip: true
                        onTextChanged: {
                            root.query = text;
                            listView.currentIndex = 0;
                        }
                        Keys.onDownPressed: root.moveSelection(1)
                        Keys.onUpPressed: root.moveSelection(-1)
                        Keys.onReturnPressed: root.activateCurrent()
                        Keys.onEnterPressed: root.activateCurrent()
                        Keys.onEscapePressed: root.goBackOrClose()
                        Keys.onPressed: function(event) {
                            if (event.key === Qt.Key_Backspace && searchInput.text.length === 0) {
                                root.goBackOrClose();
                                event.accepted = true;
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Search..."
                            color: "#d8dee9"
                            opacity: 0.4
                            font.pixelSize: 14
                            visible: !searchInput.text && !searchInput.activeFocus
                        }
                    }
                }

                ListView {
                    id: listView
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, 420)
                    Layout.minimumHeight: 120
                    clip: true
                    spacing: 4
                    currentIndex: 0
                    model: root.currentItems()

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        height: 46
                        radius: 10
                        color: ListView.isCurrentItem ? "#88c0d0" : (hoverArea.containsMouse ? "#434c5e" : "transparent")

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            Text {
                                Layout.preferredWidth: 24
                                text: modelData.icon || "•"
                                color: ListView.isCurrentItem ? "#2e3440" : "#88c0d0"
                                font.pixelSize: 16
                                horizontalAlignment: Text.AlignHCenter
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.label || modelData.id
                                    color: ListView.isCurrentItem ? "#2e3440" : "#eceff4"
                                    font.pixelSize: 14
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    visible: !!modelData.description
                                    text: modelData.description || ""
                                    color: ListView.isCurrentItem ? "#2e3440" : "#d8dee9"
                                    opacity: ListView.isCurrentItem ? 0.8 : 0.65
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                visible: (!modelData.action || modelData.action.length === 0) && MenuModel.hasChildren(root.menuModel, modelData.id)
                                text: "›"
                                color: ListView.isCurrentItem ? "#2e3440" : "#d8dee9"
                                opacity: 0.7
                                font.pixelSize: 16
                            }
                        }

                        MouseArea {
                            id: hoverArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: listView.currentIndex = index
                            onClicked: {
                                listView.currentIndex = index;
                                if (modelData.action && modelData.action.length > 0) root.runAction(modelData.action);
                                else if (MenuModel.hasChildren(root.menuModel, modelData.id)) root.openSubmenu(modelData.id);
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: listView.count === 0
                        text: "No matches"
                        color: "#d8dee9"
                        opacity: 0.6
                        font.pixelSize: 13
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "↑/↓ move   Enter open/run   Esc back/close"
                    color: "#d8dee9"
                    opacity: 0.55
                    font.pixelSize: 11
                }
            }
        }

        NumberAnimation {
            id: fadeIn
            target: win
            property: "reveal"
            from: 0
            to: 1
            duration: 160
            easing.type: Easing.OutCubic
            running: true
        }

        NumberAnimation {
            id: fadeOut
            target: win
            property: "reveal"
            to: 0
            duration: 120
            easing.type: Easing.OutCubic
            onFinished: Qt.quit()
        }
    }
}
