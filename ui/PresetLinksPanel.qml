pragma ComponentBehavior: Bound

import QtQuick 2.15
import SP.Plugin 1.0

Item {
    id: panel
    clip: true

    property var presets: []
    property string searchQuery: ""
    property bool editorVisible: false
    property string editingId: "" // 空字符串表示新建
    property var contextPreset: null

    signal savePresetRequested(string id, string name, string url)
    signal deletePresetRequested(string id)
    signal pinPresetRequested(string id)
    signal usePresetRequested(string url, bool autoParse)
    signal copyTextRequested(string text, string toastMsg)

    readonly property var filteredPresets: {
        var list = panel.presets || []
        var q = String(panel.searchQuery || "").trim().toLowerCase()
        if (!q)
            return list
        return list.filter(function(item) {
            if (!item) return false
            var n = String(item.name || "").toLowerCase()
            var u = String(item.url || "").toLowerCase()
            return n.indexOf(q) >= 0 || u.indexOf(q) >= 0
        })
    }

    function openNewEditor(defaultName, defaultUrl) {
        panel.editingId = ""
        nameInput.text = String(defaultName || "")
        urlInput.text = String(defaultUrl || "")
        panel.editorVisible = true
        if (String(defaultUrl || "").length > 0)
            nameInput.forceActiveFocus()
        else
            urlInput.forceActiveFocus()
    }

    function openEditEditor(preset, focusUrl) {
        if (!preset) return
        panel.editingId = String(preset.id || "")
        nameInput.text = String(preset.name || "")
        urlInput.text = String(preset.url || "")
        panel.editorVisible = true
        if (focusUrl)
            urlInput.forceActiveFocus()
        else
            nameInput.forceActiveFocus()
    }

    function openPresetMenu(preset, anchorItem, x, y) {
        panel.contextPreset = preset || null
        var actions = []
        if (preset) {
            actions = [
                {"text": "填入并解析", "action": "use-parse"},
                {"text": "仅填入输入框", "action": "fill-only"},
                {"separator": true},
                {"text": "重命名", "action": "rename"},
                {"text": "编辑链接", "action": "edit"},
                {"text": "置顶该预设", "action": "pin"},
                {"text": "复制链接", "action": "copy"},
                {"separator": true},
                {"text": "删除", "action": "delete"}
            ]
        } else {
            actions = [
                {"text": "+ 新建预设", "action": "new-preset"}
            ]
        }
        presetMenu.openForActionsAtItem(actions, anchorItem, x, y)
    }

    Column {
        anchors.fill: parent
        spacing: PluginTheme.dp(6)

        // 标题栏
        Row {
            width: parent.width
            height: PluginTheme.controlHeight
            spacing: PluginTheme.dp(6)

            Text {
                width: Math.max(0, parent.width - addBtn.width - parent.spacing)
                height: PluginTheme.controlHeight
                verticalAlignment: Text.AlignVCenter
                text: "常用链接预设（" + (panel.presets ? panel.presets.length : 0) + "）"
                color: PluginTheme.text
                font.family: PluginTheme.fontFamily
                font.pixelSize: PluginTheme.controlFontSize
                font.bold: true
                elide: Text.ElideRight
            }

            AppButton {
                id: addBtn
                text: "+ 新建预设"
                onClicked: panel.openNewEditor("", "")
            }
        }

        // 新建 / 重命名 / 编辑表单
        AppGroupBox {
            width: parent.width
            visible: panel.editorVisible
            height: visible ? implicitHeight : 0

            Column {
                width: parent.width
                spacing: PluginTheme.dp(6)

                Text {
                    text: panel.editingId.length > 0 ? "重命名 / 编辑预设" : "新建常用链接预设"
                    color: PluginTheme.text
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                    font.bold: true
                }

                AppFormRow {
                    width: parent.width
                    label: "名称"
                    AppTextField {
                        id: nameInput
                        anchors.fill: parent
                        placeholderText: text.length === 0 ? "输入便于识别的名称（如：项目资料包）" : ""
                    }
                }

                AppFormRow {
                    width: parent.width
                    label: "链接"
                    AppTextField {
                        id: urlInput
                        anchors.fill: parent
                        placeholderText: text.length === 0 ? "粘贴谷歌网盘文件或文件夹分享链接" : ""
                    }
                }

                Row {
                    width: parent.width
                    spacing: PluginTheme.dp(6)

                    AppButton {
                        text: "保存"
                        primary: true
                        onClicked: {
                            var n = String(nameInput.text || "").trim()
                            var u = String(urlInput.text || "").trim()
                            if (!u)
                                return
                            if (!n)
                                n = "未命名链接"
                            panel.savePresetRequested(panel.editingId, n, u)
                            panel.editorVisible = false
                        }
                    }

                    AppButton {
                        text: "取消"
                        onClicked: panel.editorVisible = false
                    }
                }
            }
        }

        // 搜索过滤框
        AppTextField {
            id: searchField
            width: parent.width
            visible: panel.presets && panel.presets.length > 0
            height: visible ? PluginTheme.controlHeight : 0
            placeholderText: text.length === 0 ? "搜索预设名称或链接…" : ""
            onTextChanged: panel.searchQuery = text
        }

        // 预设列表（占满剩余全部高度）
        Rectangle {
            id: listFrame
            width: parent.width
            height: Math.max(PluginTheme.dp(80), parent.height - y)
            color: "transparent"
            border.color: PluginTheme.border
            border.width: 1
            radius: PluginTheme.dp(4)
            clip: true

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: function(mouse) {
                    if (mouse.button === Qt.RightButton)
                        panel.openPresetMenu(null, listFrame, mouse.x, mouse.y)
                }
            }

            Text {
                anchors.centerIn: parent
                width: parent.width - PluginTheme.dp(16)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                visible: panel.filteredPresets.length === 0
                text: (panel.presets && panel.presets.length > 0)
                      ? "没有匹配的预设"
                      : "暂无保存的预设链接，可点击“+ 新建预设”或右键此处新建"
                color: PluginTheme.mutedText
                font.family: PluginTheme.fontFamily
                font.pixelSize: PluginTheme.smallFontSize
            }

            ListView {
                id: presetList
                anchors.fill: parent
                anchors.margins: PluginTheme.dp(4)
                anchors.rightMargin: PluginTheme.dp(10)
                clip: true
                spacing: PluginTheme.dp(3)
                interactive: true
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                model: panel.filteredPresets

                function scrollByWheel(distance) {
                    var limit = Math.max(0, contentHeight - height)
                    if (limit <= 0)
                        return false
                    var next = Math.max(0, Math.min(limit, contentY + distance))
                    if (next === contentY)
                        return false
                    contentY = next
                    return true
                }

                WheelHandler {
                    target: null
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: function(event) {
                        var pixelDelta = event.pixelDelta.y !== 0 ? event.pixelDelta.y : 0
                        var angleDelta = event.angleDelta.y !== 0 ? event.angleDelta.y : 0
                        var distance = pixelDelta !== 0
                                ? -pixelDelta : -(angleDelta / 120.0) * PluginTheme.dp(48)
                        event.accepted = presetList.scrollByWheel(distance)
                    }
                }

                delegate: Rectangle {
                    id: pRow
                    required property var modelData
                    required property int index
                    width: presetList.width
                    height: pRowContent.implicitHeight + PluginTheme.dp(8)
                    radius: PluginTheme.dp(4)
                    color: pMouse.containsMouse ? Qt.rgba(0.5, 0.5, 0.5, 0.12) : "transparent"

                    MouseArea {
                        id: pMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton)
                                panel.openPresetMenu(pRow.modelData, pRow, mouse.x, mouse.y)
                        }
                        onDoubleClicked: function(mouse) {
                            if (mouse.button === Qt.LeftButton && pRow.modelData)
                                panel.usePresetRequested(String(pRow.modelData.url || ""), true)
                        }
                    }

                    Row {
                        id: pRowContent
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: PluginTheme.dp(4)
                        spacing: PluginTheme.dp(6)

                        Column {
                            width: Math.max(0, parent.width - pActions.width - parent.spacing)
                            spacing: PluginTheme.dp(2)

                            Text {
                                width: parent.width
                                text: String((pRow.modelData && pRow.modelData.name) || "未命名")
                                color: PluginTheme.text
                                font.family: PluginTheme.fontFamily
                                font.pixelSize: PluginTheme.smallFontSize
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: String((pRow.modelData && pRow.modelData.url) || "")
                                color: PluginTheme.mutedText
                                font.family: PluginTheme.fontFamily
                                font.pixelSize: PluginTheme.smallFontSize
                                elide: Text.ElideMiddle
                            }
                        }

                        Row {
                            id: pActions
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: PluginTheme.dp(4)

                            AppButton {
                                text: "解析"
                                onClicked: panel.usePresetRequested(String(pRow.modelData.url || ""), true)
                            }

                            AppButton {
                                text: "改名"
                                onClicked: panel.openEditEditor(pRow.modelData, false)
                            }

                            AppButton {
                                text: "删除"
                                onClicked: panel.deletePresetRequested(String(pRow.modelData.id || ""))
                            }
                        }
                    }
                }
            }

            // 垂直滚动条指示器
            Rectangle {
                visible: presetList.contentHeight > presetList.height
                anchors.right: parent.right
                anchors.rightMargin: PluginTheme.dp(3)
                width: PluginTheme.dp(4)
                radius: PluginTheme.dp(2)
                color: PluginTheme.mutedText
                opacity: 0.45
                y: PluginTheme.dp(4) + presetList.visibleArea.yPosition * (parent.height - PluginTheme.dp(8))
                height: Math.max(PluginTheme.dp(20), presetList.visibleArea.heightRatio * (parent.height - PluginTheme.dp(8)))
            }
        }
    }

    AppContextMenu {
        id: presetMenu
        onActionTriggered: function(action) {
            if (action === "new-preset") {
                panel.openNewEditor("", "")
                return
            }
            var p = panel.contextPreset
            if (!p) return
            var pid = String(p.id || "")
            var purl = String(p.url || "")
            if (action === "use-parse") {
                panel.usePresetRequested(purl, true)
            } else if (action === "fill-only") {
                panel.usePresetRequested(purl, false)
            } else if (action === "rename") {
                panel.openEditEditor(p, false)
            } else if (action === "edit") {
                panel.openEditEditor(p, true)
            } else if (action === "pin") {
                panel.pinPresetRequested(pid)
            } else if (action === "copy") {
                panel.copyTextRequested(purl, "已复制预设链接")
            } else if (action === "delete") {
                panel.deletePresetRequested(pid)
            }
        }
    }
}
