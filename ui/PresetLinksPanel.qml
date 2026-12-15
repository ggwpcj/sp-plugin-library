pragma ComponentBehavior: Bound

import QtQuick 2.15
import SP.Plugin 1.0

Item {
    id: panel
    clip: true

    property var presets: []
    property var groups: ["默认分组"]
    property string activeGroup: "全部"
    property string searchQuery: ""
    property bool editorVisible: false
    property string editingId: "" // 空字符串表示新建
    property bool groupEditorVisible: false
    property string editingGroupName: "" // 空字符串表示新建分组
    property var contextPreset: null
    property string contextGroup: ""

    signal savePresetRequested(string id, string name, string url, string group)
    signal deletePresetRequested(string id)
    signal pinPresetRequested(string id)
    signal usePresetRequested(string url, bool autoParse)
    signal copyTextRequested(string text, string toastMsg)
    signal createGroupRequested(string name)
    signal renameGroupRequested(string oldName, string newName)
    signal deleteGroupRequested(string name)
    signal movePresetToGroupRequested(string id, string targetGroup)

    onGroupsChanged: {
        if (panel.activeGroup !== "全部" && (!panel.groups || panel.groups.indexOf(panel.activeGroup) < 0))
            panel.activeGroup = "全部"
    }

    readonly property var filteredPresets: {
        var list = panel.presets || []
        var q = String(panel.searchQuery || "").trim().toLowerCase()
        var g = panel.activeGroup
        return list.filter(function(item) {
            if (!item) return false
            var itemGroup = String(item.group || "默认分组")
            if (g !== "全部" && itemGroup !== g)
                return false
            if (!q)
                return true
            var n = String(item.name || "").toLowerCase()
            var u = String(item.url || "").toLowerCase()
            return n.indexOf(q) >= 0 || u.indexOf(q) >= 0 || itemGroup.toLowerCase().indexOf(q) >= 0
        })
    }

    function countInGroup(groupName) {
        var list = panel.presets || []
        if (groupName === "全部")
            return list.length
        var c = 0
        for (var i = 0; i < list.length; i++) {
            if (list[i] && String(list[i].group || "默认分组") === groupName)
                c++
        }
        return c
    }

    function groupIndexOf(groupName) {
        var gs = panel.groups || ["默认分组"]
        var idx = gs.indexOf(String(groupName || "默认分组"))
        return idx >= 0 ? idx : 0
    }

    function openNewEditor(defaultName, defaultUrl) {
        panel.editingId = ""
        nameInput.text = String(defaultName || "")
        urlInput.text = String(defaultUrl || "")
        var targetGroup = (panel.activeGroup !== "全部") ? panel.activeGroup : "默认分组"
        groupSelect.currentIndex = panel.groupIndexOf(targetGroup)
        panel.groupEditorVisible = false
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
        groupSelect.currentIndex = panel.groupIndexOf(String(preset.group || "默认分组"))
        panel.groupEditorVisible = false
        panel.editorVisible = true
        if (focusUrl)
            urlInput.forceActiveFocus()
        else
            nameInput.forceActiveFocus()
    }

    function openNewGroupEditor() {
        panel.editingGroupName = ""
        groupNameInput.text = ""
        panel.editorVisible = false
        panel.groupEditorVisible = true
        groupNameInput.forceActiveFocus()
    }

    function openRenameGroupEditor(groupName) {
        if (!groupName || groupName === "全部" || groupName === "默认分组")
            return
        panel.editingGroupName = groupName
        groupNameInput.text = groupName
        panel.editorVisible = false
        panel.groupEditorVisible = true
        groupNameInput.forceActiveFocus()
    }

    function openGroupMenu(groupName, anchorItem, x, y) {
        if (!groupName || groupName === "全部" || groupName === "默认分组")
            return
        panel.contextGroup = groupName
        var actions = [
            {"text": "重命名分组", "action": "rename-group"},
            {"text": "删除分组（预设移回默认）", "action": "delete-group"}
        ]
        groupMenu.openForActionsAtItem(actions, anchorItem, x, y)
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
                {"text": "复制链接", "action": "copy"}
            ]
            var curGroup = String(preset.group || "默认分组")
            var gs = panel.groups || ["默认分组"]
            var addedMove = false
            for (var i = 0; i < gs.length; i++) {
                var target = String(gs[i] || "")
                if (target && target !== curGroup) {
                    if (!addedMove) {
                        actions.push({"separator": true})
                        addedMove = true
                    }
                    actions.push({"text": "移动到：" + target, "action": "move-group:" + target})
                }
            }
            actions.push({"separator": true})
            actions.push({"text": "删除", "action": "delete"})
        } else {
            actions = [
                {"text": "+ 新建预设", "action": "new-preset"},
                {"text": "+ 新建分组", "action": "new-group"}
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
                width: Math.max(0, parent.width - newGroupBtn.width - addBtn.width - parent.spacing * 2)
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
                id: newGroupBtn
                text: "+ 新建分组"
                onClicked: panel.openNewGroupEditor()
            }

            AppButton {
                id: addBtn
                text: "+ 新建预设"
                onClicked: panel.openNewEditor("", "")
            }
        }

        // 分组筛选与管理栏
        Flow {
            width: parent.width
            spacing: PluginTheme.dp(4)

            AppButton {
                text: "全部 (" + panel.countInGroup("全部") + ")"
                primary: panel.activeGroup === "全部"
                onClicked: panel.activeGroup = "全部"
            }

            Repeater {
                model: panel.groups || ["默认分组"]
                delegate: Item {
                    id: grpChip
                    required property string modelData
                    width: grpBtn.implicitWidth
                    height: grpBtn.implicitHeight

                    AppButton {
                        id: grpBtn
                        text: grpChip.modelData + " (" + panel.countInGroup(grpChip.modelData) + ")"
                        primary: panel.activeGroup === grpChip.modelData
                        onClicked: panel.activeGroup = grpChip.modelData
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton)
                                panel.openGroupMenu(grpChip.modelData, grpChip, mouse.x, mouse.y)
                        }
                    }
                }
            }

            AppButton {
                visible: panel.activeGroup !== "全部" && panel.activeGroup !== "默认分组"
                text: "改组名"
                onClicked: panel.openRenameGroupEditor(panel.activeGroup)
            }

            AppButton {
                visible: panel.activeGroup !== "全部" && panel.activeGroup !== "默认分组"
                text: "删此组"
                onClicked: panel.deleteGroupRequested(panel.activeGroup)
            }
        }

        // 新建 / 重命名分组表单
        AppGroupBox {
            width: parent.width
            visible: panel.groupEditorVisible
            height: visible ? implicitHeight : 0

            Column {
                width: parent.width
                spacing: PluginTheme.dp(6)

                Text {
                    text: panel.editingGroupName.length > 0
                          ? ("重命名分组：" + panel.editingGroupName)
                          : "新建分组"
                    color: PluginTheme.text
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                    font.bold: true
                }

                AppFormRow {
                    width: parent.width
                    label: "组名"
                    AppTextField {
                        id: groupNameInput
                        anchors.fill: parent
                        placeholderText: text.length === 0 ? "输入分组名称（如：工作资料、影视资源）" : ""
                    }
                }

                Row {
                    width: parent.width
                    spacing: PluginTheme.dp(6)

                    AppButton {
                        text: "保存分组"
                        primary: true
                        onClicked: {
                            var val = String(groupNameInput.text || "").trim()
                            if (!val || val === "全部")
                                return
                            if (panel.editingGroupName.length > 0) {
                                var oldName = panel.editingGroupName
                                panel.renameGroupRequested(oldName, val)
                                if (panel.activeGroup === oldName)
                                    panel.activeGroup = val
                            } else {
                                panel.createGroupRequested(val)
                                panel.activeGroup = val
                            }
                            panel.groupEditorVisible = false
                        }
                    }

                    AppButton {
                        text: "取消"
                        onClicked: panel.groupEditorVisible = false
                    }
                }
            }
        }

        // 新建 / 重命名 / 编辑预设表单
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

                AppFormRow {
                    width: parent.width
                    label: "分组"
                    AppSelect {
                        id: groupSelect
                        anchors.fill: parent
                        model: panel.groups || ["默认分组"]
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
                            var gs = panel.groups || ["默认分组"]
                            var gIdx = groupSelect.currentIndex
                            var grp = (gIdx >= 0 && gIdx < gs.length) ? String(gs[gIdx]) : "默认分组"
                            panel.savePresetRequested(panel.editingId, n, u, grp)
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
            placeholderText: text.length === 0 ? "搜索预设名称、链接或分组…" : ""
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
                      ? "当前分组或搜索条件下无预设"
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
                    width: ListView.view ? ListView.view.width : 0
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
                                text: "[" + String((pRow.modelData && pRow.modelData.group) || "默认分组") + "] "
                                      + String((pRow.modelData && pRow.modelData.name) || "未命名")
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
            if (action === "new-group") {
                panel.openNewGroupEditor()
                return
            }
            var p = panel.contextPreset
            if (!p) return
            var pid = String(p.id || "")
            var purl = String(p.url || "")
            if (action.indexOf("move-group:") === 0) {
                var targetGrp = action.slice("move-group:".length)
                panel.movePresetToGroupRequested(pid, targetGrp)
                return
            }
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

    AppContextMenu {
        id: groupMenu
        onActionTriggered: function(action) {
            var grp = panel.contextGroup
            if (!grp || grp === "全部" || grp === "默认分组")
                return
            if (action === "rename-group") {
                panel.openRenameGroupEditor(grp)
            } else if (action === "delete-group") {
                panel.deleteGroupRequested(grp)
            }
        }
    }
}
