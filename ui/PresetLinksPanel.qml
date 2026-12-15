pragma ComponentBehavior: Bound

import QtQuick 2.15
import SP.Plugin 1.0

Item {
    id: panel
    clip: true

    property var presets: []
    property var groups: []
    property var expandedGroups: ({})
    property string searchQuery: ""
    property bool editorVisible: false
    property string editingId: "" // 空字符串表示新建
    property bool groupEditorVisible: false
    property string editingGroupName: "" // 空字符串表示新建文件夹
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

    readonly property var folderSelectModel: {
        var arr = ["根目录（不放文件夹）"]
        var gs = panel.groups || []
        for (var i = 0; i < gs.length; i++)
            arr.push(String(gs[i]))
        return arr
    }

    readonly property var displayRows: {
        var list = panel.presets || []
        var gs = panel.groups || []
        var q = String(panel.searchQuery || "").trim().toLowerCase()
        var rows = []

        function matches(item) {
            if (!q) return true
            var n = String(item.name || "").toLowerCase()
            var u = String(item.url || "").toLowerCase()
            return n.indexOf(q) >= 0 || u.indexOf(q) >= 0
        }

        // 先展示各个文件夹及其子预设
        for (var i = 0; i < gs.length; i++) {
            var folderName = String(gs[i] || "")
            if (!folderName) continue
            var children = []
            var totalInFolder = 0
            for (var j = 0; j < list.length; j++) {
                var item = list[j]
                if (!item) continue
                if (String(item.group || "") === folderName) {
                    totalInFolder++
                    if (matches(item))
                        children.push(item)
                }
            }
            var folderMatched = q && folderName.toLowerCase().indexOf(q) >= 0
            if (q && !folderMatched && children.length === 0)
                continue
            var isExpanded = q ? true : (panel.expandedGroups[folderName] !== false)
            rows.push({
                "kind": "folder",
                "name": folderName,
                "count": totalInFolder,
                "expanded": isExpanded,
                "indented": false,
                "preset": null
            })
            if (isExpanded) {
                var showChildren = folderMatched && children.length === 0
                    ? list.filter(function(it) { return it && String(it.group || "") === folderName })
                    : children
                for (var k = 0; k < showChildren.length; k++) {
                    rows.push({
                        "kind": "preset",
                        "name": String(showChildren[k].name || "未命名"),
                        "count": 0,
                        "expanded": false,
                        "indented": true,
                        "preset": showChildren[k]
                    })
                }
            }
        }

        // 再展示未放入任何文件夹的根目录预设
        for (var r = 0; r < list.length; r++) {
            var rootItem = list[r]
            if (!rootItem) continue
            var grp = String(rootItem.group || "")
            if (grp.length === 0 && matches(rootItem)) {
                rows.push({
                    "kind": "preset",
                    "name": String(rootItem.name || "未命名"),
                    "count": 0,
                    "expanded": false,
                    "indented": false,
                    "preset": rootItem
                })
            }
        }

        return rows
    }

    function toggleFolder(folderName) {
        var next = Object.assign({}, panel.expandedGroups)
        var cur = (next[folderName] !== false)
        next[folderName] = !cur
        panel.expandedGroups = next
    }

    function folderIndexOf(groupName) {
        var g = String(groupName || "").trim()
        if (!g) return 0
        var gs = panel.groups || []
        var idx = gs.indexOf(g)
        return idx >= 0 ? (idx + 1) : 0
    }

    function openNewEditor(defaultName, defaultUrl, defaultGroup) {
        panel.editingId = ""
        nameInput.text = String(defaultName || "")
        urlInput.text = String(defaultUrl || "")
        groupSelect.currentIndex = panel.folderIndexOf(defaultGroup || "")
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
        groupSelect.currentIndex = panel.folderIndexOf(String(preset.group || ""))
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
        if (!groupName) return
        panel.editingGroupName = groupName
        groupNameInput.text = groupName
        panel.editorVisible = false
        panel.groupEditorVisible = true
        groupNameInput.forceActiveFocus()
    }

    function openFolderMenu(folderName, anchorItem, x, y) {
        if (!folderName) return
        panel.contextGroup = folderName
        var actions = [
            {"text": "在此文件夹新建预设", "action": "add-in-folder"},
            {"separator": true},
            {"text": "重命名文件夹", "action": "rename-group"},
            {"text": "删除文件夹（预设移至根目录）", "action": "delete-group"}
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
            var curGroup = String(preset.group || "")
            var gs = panel.groups || []
            var addedMove = false
            if (curGroup.length > 0) {
                actions.push({"separator": true})
                addedMove = true
                actions.push({"text": "移至根目录", "action": "move-group:"})
            }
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
                {"text": "+ 新建文件夹", "action": "new-group"},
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
                text: "+ 新建文件夹"
                onClicked: panel.openNewGroupEditor()
            }

            AppButton {
                id: addBtn
                text: "+ 新建预设"
                onClicked: panel.openNewEditor("", "", "")
            }
        }

        // 新建 / 重命名文件夹表单
        AppGroupBox {
            width: parent.width
            visible: panel.groupEditorVisible
            height: visible ? implicitHeight : 0

            Column {
                width: parent.width
                spacing: PluginTheme.dp(6)

                Text {
                    text: panel.editingGroupName.length > 0
                          ? ("重命名文件夹：" + panel.editingGroupName)
                          : "新建分组文件夹"
                    color: PluginTheme.text
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                    font.bold: true
                }

                AppFormRow {
                    width: parent.width
                    label: "名称"
                    AppTextField {
                        id: groupNameInput
                        anchors.fill: parent
                        placeholderText: text.length === 0 ? "输入文件夹名称（如：工作资料、影视资源）" : ""
                    }
                }

                Row {
                    width: parent.width
                    spacing: PluginTheme.dp(6)

                    AppButton {
                        text: "保存"
                        primary: true
                        onClicked: {
                            var val = String(groupNameInput.text || "").trim()
                            if (!val)
                                return
                            if (panel.editingGroupName.length > 0) {
                                panel.renameGroupRequested(panel.editingGroupName, val)
                            } else {
                                panel.createGroupRequested(val)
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
                    label: "文件夹"
                    AppSelect {
                        id: groupSelect
                        anchors.fill: parent
                        model: panel.folderSelectModel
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
                            var gs = panel.groups || []
                            var gIdx = groupSelect.currentIndex
                            var grp = (gIdx > 0 && (gIdx - 1) < gs.length) ? String(gs[gIdx - 1]) : ""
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
            visible: (panel.presets && panel.presets.length > 0) || (panel.groups && panel.groups.length > 0)
            height: visible ? PluginTheme.controlHeight : 0
            placeholderText: text.length === 0 ? "搜索预设名称、链接或文件夹…" : ""
            onTextChanged: panel.searchQuery = text
        }

        // 预设文件夹 + 链接列表（占满剩余全部高度）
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
                visible: panel.displayRows.length === 0
                text: ((panel.presets && panel.presets.length > 0) || (panel.groups && panel.groups.length > 0))
                      ? "没有匹配的预设或文件夹"
                      : "暂无预设，可点击“+ 新建文件夹”或“+ 新建预设”，也可右键此处新建"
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
                model: panel.displayRows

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
                    id: rowItem
                    required property var modelData
                    required property int index
                    readonly property bool isFolder: Boolean(modelData && modelData.kind === "folder")
                    readonly property bool isIndented: Boolean(modelData && modelData.indented)
                    width: ListView.view ? ListView.view.width : 0
                    height: (isFolder ? folderRowContent.implicitHeight : presetRowContent.implicitHeight) + PluginTheme.dp(8)
                    radius: PluginTheme.dp(4)
                    color: rowMouse.containsMouse ? Qt.rgba(0.5, 0.5, 0.5, 0.12) : "transparent"

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                if (rowItem.isFolder)
                                    panel.openFolderMenu(String(rowItem.modelData.name || ""), rowItem, mouse.x, mouse.y)
                                else if (rowItem.modelData && rowItem.modelData.preset)
                                    panel.openPresetMenu(rowItem.modelData.preset, rowItem, mouse.x, mouse.y)
                            } else if (mouse.button === Qt.LeftButton && rowItem.isFolder) {
                                panel.toggleFolder(String(rowItem.modelData.name || ""))
                            }
                        }
                        onDoubleClicked: function(mouse) {
                            if (mouse.button === Qt.LeftButton && !rowItem.isFolder
                                    && rowItem.modelData && rowItem.modelData.preset) {
                                panel.usePresetRequested(String(rowItem.modelData.preset.url || ""), true)
                            }
                        }
                    }

                    // 文件夹行
                    Row {
                        id: folderRowContent
                        visible: rowItem.isFolder
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: PluginTheme.dp(4)
                        spacing: PluginTheme.dp(6)

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: (rowItem.modelData && rowItem.modelData.expanded) ? "▾" : "▸"
                            color: PluginTheme.mutedText
                            font.family: PluginTheme.fontFamily
                            font.pixelSize: PluginTheme.smallFontSize
                        }

                        // 文件夹图标
                        Canvas {
                            width: PluginTheme.dp(16)
                            height: PluginTheme.dp(16)
                            anchors.verticalCenter: parent.verticalCenter
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                ctx.fillStyle = "#F4B400"
                                ctx.beginPath()
                                ctx.moveTo(1, 3)
                                ctx.lineTo(6, 3)
                                ctx.lineTo(8, 5)
                                ctx.lineTo(15, 5)
                                ctx.lineTo(15, 13)
                                ctx.lineTo(1, 13)
                                ctx.closePath()
                                ctx.fill()
                            }
                        }

                        Text {
                            width: Math.max(0, parent.width - PluginTheme.dp(36))
                            anchors.verticalCenter: parent.verticalCenter
                            text: String((rowItem.modelData && rowItem.modelData.name) || "")
                                  + " (" + Number((rowItem.modelData && rowItem.modelData.count) || 0) + ")"
                            color: PluginTheme.text
                            font.family: PluginTheme.fontFamily
                            font.pixelSize: PluginTheme.smallFontSize
                            font.bold: true
                            elide: Text.ElideRight
                        }
                    }

                    // 预设链接行（前面带谷歌网盘 Logo，右侧仅保留「解析」按钮）
                    Row {
                        id: presetRowContent
                        visible: !rowItem.isFolder
                        anchors.left: parent.left
                        anchors.leftMargin: rowItem.isIndented ? PluginTheme.dp(20) : PluginTheme.dp(4)
                        anchors.right: parent.right
                        anchors.rightMargin: PluginTheme.dp(4)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: PluginTheme.dp(8)

                        // 谷歌网盘三色三角 Logo
                        Canvas {
                            id: driveLogo
                            width: PluginTheme.dp(18)
                            height: PluginTheme.dp(18)
                            anchors.verticalCenter: parent.verticalCenter
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                var w = width
                                var h = height
                                // 右侧黄色边
                                ctx.fillStyle = "#FBBC05"
                                ctx.beginPath()
                                ctx.moveTo(w * 0.36, h * 0.12)
                                ctx.lineTo(w * 0.64, h * 0.12)
                                ctx.lineTo(w * 0.92, h * 0.62)
                                ctx.lineTo(w * 0.64, h * 0.62)
                                ctx.closePath()
                                ctx.fill()
                                // 底部蓝色条
                                ctx.fillStyle = "#4285F4"
                                ctx.beginPath()
                                ctx.moveTo(w * 0.22, h * 0.62)
                                ctx.lineTo(w * 0.92, h * 0.62)
                                ctx.lineTo(w * 0.78, h * 0.88)
                                ctx.lineTo(w * 0.08, h * 0.88)
                                ctx.closePath()
                                ctx.fill()
                                // 左侧绿色边
                                ctx.fillStyle = "#0F9D58"
                                ctx.beginPath()
                                ctx.moveTo(w * 0.36, h * 0.12)
                                ctx.lineTo(w * 0.50, h * 0.37)
                                ctx.lineTo(w * 0.22, h * 0.88)
                                ctx.lineTo(w * 0.08, h * 0.62)
                                ctx.closePath()
                                ctx.fill()
                            }
                        }

                        Column {
                            width: Math.max(0, parent.width - driveLogo.width - parsePresetBtn.width - parent.spacing * 2)
                            spacing: PluginTheme.dp(2)

                            Text {
                                width: parent.width
                                text: String((rowItem.modelData && rowItem.modelData.name) || "未命名")
                                color: PluginTheme.text
                                font.family: PluginTheme.fontFamily
                                font.pixelSize: PluginTheme.smallFontSize
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: String((rowItem.modelData && rowItem.modelData.preset && rowItem.modelData.preset.url) || "")
                                color: PluginTheme.mutedText
                                font.family: PluginTheme.fontFamily
                                font.pixelSize: PluginTheme.smallFontSize
                                elide: Text.ElideMiddle
                            }
                        }

                        AppButton {
                            id: parsePresetBtn
                            anchors.verticalCenter: parent.verticalCenter
                            text: "解析"
                            onClicked: {
                                if (rowItem.modelData && rowItem.modelData.preset)
                                    panel.usePresetRequested(String(rowItem.modelData.preset.url || ""), true)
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
                panel.openNewEditor("", "", "")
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
            if (!grp) return
            if (action === "add-in-folder") {
                panel.openNewEditor("", "", grp)
            } else if (action === "rename-group") {
                panel.openRenameGroupEditor(grp)
            } else if (action === "delete-group") {
                panel.deleteGroupRequested(grp)
            }
        }
    }
}
