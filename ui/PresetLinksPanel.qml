pragma ComponentBehavior: Bound

import QtQuick 2.15
import SP.Plugin 1.0

Item {
    id: panel
    clip: true
    focus: true

    Keys.onPressed: function(event) {
        if ((event.modifiers & (Qt.ControlModifier | Qt.MetaModifier)) !== 0 && event.key === Qt.Key_A) {
            panel.selectAllPresets()
            event.accepted = true
        } else if (event.key === Qt.Key_Escape && panel.selectedPresetIds.length > 0) {
            panel.clearSelection()
            event.accepted = true
        }
    }

    property var presets: []
    property var groups: []
    property var expandedGroups: ({})
    property string searchQuery: ""
    property bool editorVisible: false
    property string editingId: "" // 空字符串表示新建
    property bool groupEditorVisible: false
    property string editingGroupName: "" // 空字符串表示新建文件夹
    property var selectedPresetIds: []
    property int selectionAnchorRow: -1
    property var contextPreset: null
    property string contextGroup: ""
    onPresetsChanged: {
        var existing = (presets || []).map(function(item) { return String(item.id || "") })
        selectedPresetIds = selectedPresetIds.filter(function(id) { return existing.indexOf(id) >= 0 })
    }
    onGroupsChanged: {
        var known = groups || []
        var next = Object.create(null)
        for (var i = 0; i < known.length; i++) {
            var name = String(known[i] || "")
            if (name && expandedGroups[name] === true)
                next[name] = true
        }
        expandedGroups = next
    }

    signal savePresetRequested(string id, string name, string url, string group)
    signal deletePresetRequested(string id)
    signal deletePresetIdsRequested(var ids)
    signal emptyFolderRequested(string name)
    signal pinPresetRequested(string id)
    signal usePresetRequested(string url, bool autoParse)
    signal copyTextRequested(string text, string toastMsg)
    signal createGroupRequested(string name)
    signal renameGroupRequested(string oldName, string newName)
    signal deleteGroupRequested(string name)
    signal groupOrderRequested(string name, string direction)
    signal movePresetToGroupRequested(string id, string targetGroup)
    signal movePresetIdsToGroupRequested(var ids, string targetGroup)
    signal importPresetsRequested()
    signal exportPresetsRequested()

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
            var isExpanded = q ? true : panel.expandedGroups[folderName] === true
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
        var next = Object.assign(Object.create(null), panel.expandedGroups)
        var cur = next[folderName] === true
        next[folderName] = !cur
        panel.expandedGroups = next
    }

    function selectPreset(id, row, modifiers) {
        var selected = panel.selectedPresetIds.slice()
        var multi = (modifiers & (Qt.ControlModifier | Qt.MetaModifier)) !== 0
        if ((modifiers & Qt.ShiftModifier) !== 0 && panel.selectionAnchorRow >= 0) {
            var first = Math.min(panel.selectionAnchorRow, row)
            var last = Math.max(panel.selectionAnchorRow, row)
            selected = []
            for (var i = first; i <= last; i++) {
                var data = panel.displayRows[i]
                if (data && data.kind === "preset" && data.preset)
                    selected.push(String(data.preset.id || ""))
            }
        } else if (multi) {
            var index = selected.indexOf(id)
            if (index >= 0)
                selected.splice(index, 1)
            else
                selected.push(id)
            panel.selectionAnchorRow = row
        } else {
            selected = [id]
            panel.selectionAnchorRow = row
        }
        panel.selectedPresetIds = selected
    }

    function selectAllPresets() {
        var rows = panel.displayRows || []
        var ids = []
        for (var i = 0; i < rows.length; i++) {
            if (rows[i] && rows[i].kind === "preset" && rows[i].preset)
                ids.push(String(rows[i].preset.id || ""))
        }
        panel.selectedPresetIds = ids
        panel.selectionAnchorRow = ids.length > 0 ? 0 : -1
    }

    function selectFolderPresets(folderName) {
        var target = String(folderName || "")
        if (!target)
            return
        var next = Object.assign({}, panel.expandedGroups)
        next[target] = true
        panel.expandedGroups = next
        var list = panel.presets || []
        var ids = []
        for (var i = 0; i < list.length; i++) {
            if (list[i] && String(list[i].group || "") === target)
                ids.push(String(list[i].id || ""))
        }
        panel.selectedPresetIds = ids
        panel.selectionAnchorRow = -1
    }

    function clearSelection() {
        panel.selectedPresetIds = []
        panel.selectionAnchorRow = -1
    }

    function effectiveTargetIds(preset) {
        if (!preset)
            return panel.selectedPresetIds.slice()
        var pid = String(preset.id || "")
        if (panel.selectedPresetIds.length > 1 && panel.selectedPresetIds.indexOf(pid) >= 0)
            return panel.selectedPresetIds.slice()
        if (panel.selectedPresetIds.length > 0 && panel.selectedPresetIds.indexOf(pid) >= 0)
            return panel.selectedPresetIds.slice()
        return pid.length > 0 ? [pid] : []
    }

    function moveSelectedToGroup(targetGroup) {
        if (panel.selectedPresetIds.length === 0)
            return
        panel.movePresetIdsToGroupRequested(panel.selectedPresetIds.slice(), targetGroup)
        panel.selectedPresetIds = []
        panel.selectionAnchorRow = -1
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
            {"text": "全选此文件夹内预设", "action": "select-folder-presets"},
            {"text": "全部移出到根目录", "action": "empty-folder"},
            {"separator": true},
            {"text": "置顶文件夹", "action": "pin-group"},
            {"text": "文件夹上移", "action": "move-group-up"},
            {"text": "文件夹下移", "action": "move-group-down"},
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
            var targetIds = panel.effectiveTargetIds(preset)
            var multiSuffix = targetIds.length > 1 ? ("（共 " + targetIds.length + " 项）") : ""
            actions = [
                {"text": "填入并解析", "action": "use-parse"},
                {"text": "仅填入输入框", "action": "fill-only"},
                {"separator": true},
                {"text": "全选预设", "action": "select-all"}
            ]
            if (panel.selectedPresetIds.length > 0)
                actions.push({"text": "取消全选", "action": "clear-selection"})
            actions = actions.concat([
                {"separator": true},
                {"text": "+ 新建文件夹", "action": "new-group"},
                {"text": "重命名", "action": "rename"},
                {"text": "编辑链接", "action": "edit"},
                {"text": "置顶该预设", "action": "pin"},
                {"text": "复制链接", "action": "copy"}
            ])
            var curGroup = String(preset.group || "")
            var gs = panel.groups || []
            var addedMove = false
            if (curGroup.length > 0 || targetIds.length > 1) {
                actions.push({"separator": true})
                addedMove = true
                actions.push({"text": "移至根目录" + multiSuffix, "action": "move-group:"})
            }
            for (var i = 0; i < gs.length; i++) {
                var target = String(gs[i] || "")
                if (target && (target !== curGroup || targetIds.length > 1)) {
                    if (!addedMove) {
                        actions.push({"separator": true})
                        addedMove = true
                    }
                    actions.push({"text": "移动到：" + target + multiSuffix, "action": "move-group:" + target})
                }
            }
            actions.push({"separator": true})
            actions.push({"text": "删除" + multiSuffix, "action": "delete"})
        } else {
            actions = [
                {"text": "+ 新建文件夹", "action": "new-group"},
                {"text": "+ 新建预设", "action": "new-preset"},
                {"separator": true},
                {"text": "全选预设", "action": "select-all"}
            ]
            if (panel.selectedPresetIds.length > 0)
                actions.push({"text": "取消全选", "action": "clear-selection"})
        }
        presetMenu.openForActionsAtItem(actions, anchorItem, x, y)
    }

    Column {
        anchors.fill: parent
        spacing: PluginTheme.dp(6)

        // 顶部单排工具栏：搜索 + 预设+ / 导入 / 导出
        Row {
            width: parent.width
            height: PluginTheme.controlHeight
            spacing: PluginTheme.dp(6)

            AppTextField {
                id: searchField
                width: Math.max(PluginTheme.dp(100), parent.width - addBtn.width
                                                    - importBtn.width - exportBtn.width - parent.spacing * 3)
                height: PluginTheme.controlHeight
                placeholderText: text.length === 0 ? "搜索预设名称、链接或文件夹…" : ""
                onTextChanged: panel.searchQuery = text
            }

            AppButton {
                id: addBtn
                text: "预设+"
                onClicked: panel.openNewEditor("", "", "")
            }

            AppButton {
                id: importBtn
                text: "导入"
                onClicked: panel.importPresetsRequested()
            }

            AppButton {
                id: exportBtn
                text: "导出"
                enabled: panel.presets && panel.presets.length > 0
                onClicked: panel.exportPresetsRequested()
            }
        }

        // 预设文件夹 + 链接列表（占满剩余全部高度）
        Rectangle {
            id: listFrame
            width: parent.width
            height: Math.max(PluginTheme.dp(80), parent.height - y)
            color: "transparent"
            border.color: rootDropArea.containsDrag ? PluginTheme.primary : PluginTheme.border
            border.width: 1
            radius: PluginTheme.dp(4)
            clip: true

            DropArea {
                id: rootDropArea
                anchors.fill: parent
                keys: ["gdrive-preset"]
                onDropped: function(drop) {
                    var raw = String(drop.getDataAsString("text/plain") || "")
                    var ids = raw ? raw.split(",").filter(function(s) { return s.length > 0 }) : []
                    if (ids.length === 0 && dragProxy.dragIds.length > 0)
                        ids = dragProxy.dragIds.slice()
                    if (ids.length === 0)
                        return
                    panel.movePresetIdsToGroupRequested(ids, "")
                    panel.clearSelection()
                    drop.acceptProposedAction()
                }
            }

            Rectangle {
                id: dragProxy
                property var dragIds: []
                visible: false
                z: 50
                width: dragLabel.implicitWidth + PluginTheme.dp(16)
                height: PluginTheme.dp(26)
                radius: PluginTheme.dp(6)
                color: PluginTheme.primary
                Drag.active: visible
                Drag.keys: ["gdrive-preset"]
                Drag.mimeData: ({"text/plain": dragProxy.dragIds.join(",")})
                Drag.hotSpot.x: width / 2
                Drag.hotSpot.y: height / 2

                Text {
                    id: dragLabel
                    anchors.centerIn: parent
                    text: "移动 " + dragProxy.dragIds.length + " 个预设"
                    color: "#FFFFFF"
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                    font.bold: true
                }
            }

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
                      : "暂无预设，可点击“文件夹+”或“预设+”，也可右键此处新建"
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
                    readonly property string presetId: modelData && modelData.preset
                            ? String(modelData.preset.id || "") : ""
                    property bool dragging: false
                    property bool dropHover: false
                    readonly property bool isSelected: presetId.length > 0
                            && panel.selectedPresetIds.indexOf(presetId) >= 0
                    width: ListView.view ? ListView.view.width : 0
                    height: (isFolder ? folderRowContent.implicitHeight : presetRowContent.implicitHeight) + PluginTheme.dp(8)
                    radius: PluginTheme.dp(4)
                    color: isSelected
                           ? Qt.rgba(PluginTheme.primary.r, PluginTheme.primary.g,
                                     PluginTheme.primary.b, 0.24)
                           : (dropHover ? Qt.rgba(PluginTheme.primary.r, PluginTheme.primary.g,
                                                 PluginTheme.primary.b, 0.18)
                                        : (rowMouse.containsMouse
                                           ? Qt.rgba(0.5, 0.5, 0.5, 0.12) : "transparent"))
                    opacity: dragging ? 0.65 : 1

                    Drag.active: rowMouse.dragging
                    Drag.keys: ["gdrive-preset"]
                    Drag.mimeData: ({"text/plain": rowItem.presetId})
                    Drag.hotSpot.x: width / 2
                    Drag.hotSpot.y: height / 2

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        property point pressPosition: Qt.point(0, 0)
                        property bool dragging: false
                        onPressed: function(mouse) {
                            panel.forceActiveFocus()
                            pressPosition = Qt.point(mouse.x, mouse.y)
                            dragging = false
                        }
                        onPositionChanged: function(mouse) {
                            if (pressed && !rowItem.isFolder && rowItem.presetId.length > 0) {
                                if (!dragging && Math.abs(mouse.x - pressPosition.x)
                                        + Math.abs(mouse.y - pressPosition.y) >= PluginTheme.dp(10)) {
                                    dragging = true
                                    rowItem.dragging = true
                                    var ids = panel.selectedPresetIds.indexOf(rowItem.presetId) >= 0
                                            ? panel.selectedPresetIds.slice() : [rowItem.presetId]
                                    dragProxy.dragIds = ids
                                    dragProxy.visible = true
                                }
                                if (dragging) {
                                    var pt = rowMouse.mapToItem(listFrame, mouse.x, mouse.y)
                                    dragProxy.x = pt.x - dragProxy.width / 2
                                    dragProxy.y = pt.y - dragProxy.height / 2
                                }
                            }
                        }
                        onReleased: {
                            if (dragging) {
                                dragProxy.Drag.drop()
                                dragProxy.visible = false
                                dragProxy.dragIds = []
                            }
                            dragging = false
                            rowItem.dragging = false
                        }
                        onCanceled: {
                            if (dragging) {
                                dragProxy.visible = false
                                dragProxy.dragIds = []
                            }
                            dragging = false
                            rowItem.dragging = false
                        }
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                if (rowItem.isFolder)
                                    panel.openFolderMenu(String(rowItem.modelData.name || ""), rowItem, mouse.x, mouse.y)
                                else if (rowItem.modelData && rowItem.modelData.preset)
                                    panel.openPresetMenu(rowItem.modelData.preset, rowItem, mouse.x, mouse.y)
                            } else if (mouse.button === Qt.LeftButton && rowItem.isFolder) {
                                panel.toggleFolder(String(rowItem.modelData.name || ""))
                            } else if (mouse.button === Qt.LeftButton && rowItem.presetId.length > 0) {
                                panel.selectPreset(rowItem.presetId, rowItem.index, mouse.modifiers)
                            }
                        }
                        onDoubleClicked: function(mouse) {
                            if (mouse.button === Qt.LeftButton && !rowItem.isFolder
                                    && rowItem.modelData && rowItem.modelData.preset) {
                                panel.usePresetRequested(String(rowItem.modelData.preset.url || ""), true)
                            }
                        }
                    }

                    DropArea {
                        anchors.fill: parent
                        enabled: rowItem.isFolder
                        keys: ["gdrive-preset"]
                        onEntered: rowItem.dropHover = true
                        onExited: rowItem.dropHover = false
                        onDropped: function(drop) {
                            rowItem.dropHover = false
                            var raw = String(drop.getDataAsString("text/plain") || "")
                            var ids = raw ? raw.split(",").filter(function(s) { return s.length > 0 }) : []
                            if (ids.length === 0 && dragProxy.dragIds.length > 0)
                                ids = dragProxy.dragIds.slice()
                            if (ids.length === 0)
                                return
                            panel.movePresetIdsToGroupRequested(ids, String(rowItem.modelData.name || ""))
                            panel.clearSelection()
                            drop.acceptProposedAction()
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

    Rectangle {
        id: editorOverlay
        anchors.fill: parent
        visible: panel.editorVisible || panel.groupEditorVisible
        color: Qt.rgba(0, 0, 0, 0.46)
        z: 20

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: function(mouse) { mouse.accepted = true }
        }

        Rectangle {
            id: editorCard
            width: Math.min(parent.width - PluginTheme.dp(32), PluginTheme.dp(320))
            height: Math.min(parent.height - PluginTheme.dp(24),
                             editorContent.implicitHeight + PluginTheme.dp(32))
            anchors.centerIn: parent
            color: PluginTheme.surface
            border.color: PluginTheme.border
            border.width: 1
            radius: PluginTheme.dp(14)

            Column {
                id: editorContent
                anchors.fill: parent
                anchors.margins: PluginTheme.dp(16)
                spacing: PluginTheme.dp(10)

                Text {
                    width: parent.width
                    text: panel.groupEditorVisible
                          ? (panel.editingGroupName.length > 0
                             ? "重命名文件夹" : "新建分组文件夹")
                          : (panel.editingId.length > 0
                             ? "重命名 / 编辑预设" : "新建常用链接预设")
                    color: PluginTheme.text
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.controlFontSize
                    font.bold: true
                }

                Text {
                    visible: panel.groupEditorVisible
                    text: "名称"
                    color: PluginTheme.mutedText
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                }

                AppTextField {
                    id: groupNameInput
                    width: parent.width
                    visible: panel.groupEditorVisible
                    height: visible ? PluginTheme.controlHeight : 0
                    placeholderText: text.length === 0 ? "输入文件夹名称" : ""
                }

                Text {
                    visible: panel.editorVisible
                    text: "名称"
                    color: PluginTheme.mutedText
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                }

                AppTextField {
                    id: nameInput
                    width: parent.width
                    visible: panel.editorVisible
                    height: visible ? PluginTheme.controlHeight : 0
                    placeholderText: text.length === 0 ? "输入便于识别的名称" : ""
                }

                Text {
                    visible: panel.editorVisible
                    text: "网盘链接"
                    color: PluginTheme.mutedText
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                }

                AppTextField {
                    id: urlInput
                    width: parent.width
                    visible: panel.editorVisible
                    height: visible ? PluginTheme.controlHeight : 0
                    placeholderText: text.length === 0 ? "粘贴谷歌网盘文件或文件夹分享链接" : ""
                }

                Text {
                    visible: panel.editorVisible
                    text: "分组文件夹"
                    color: PluginTheme.mutedText
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                }

                AppSelect {
                    id: groupSelect
                    width: parent.width
                    visible: panel.editorVisible
                    height: visible ? PluginTheme.controlHeight : 0
                    model: panel.folderSelectModel
                }

                Row {
                    width: parent.width
                    spacing: PluginTheme.dp(8)

                    AppButton {
                        text: "保存"
                        primary: true
                        onClicked: {
                            if (panel.groupEditorVisible) {
                                var val = String(groupNameInput.text || "").trim()
                                if (!val)
                                    return
                                if (panel.editingGroupName.length > 0)
                                    panel.renameGroupRequested(panel.editingGroupName, val)
                                else
                                    panel.createGroupRequested(val)
                                panel.groupEditorVisible = false
                                return
                            }
                            var n = String(nameInput.text || "").trim()
                            var u = String(urlInput.text || "").trim()
                            if (!u)
                                return
                            if (!n)
                                n = "未命名链接"
                            var gs = panel.groups || []
                            var index = groupSelect.currentIndex
                            var grp = index > 0 && index - 1 < gs.length
                                    ? String(gs[index - 1]) : ""
                            panel.savePresetRequested(panel.editingId, n, u, grp)
                            panel.editorVisible = false
                        }
                    }

                    AppButton {
                        text: "取消"
                        onClicked: {
                            panel.editorVisible = false
                            panel.groupEditorVisible = false
                        }
                    }
                }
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
            if (action === "select-all") {
                panel.selectAllPresets()
                return
            }
            if (action === "clear-selection") {
                panel.clearSelection()
                return
            }
            var p = panel.contextPreset
            if (!p) return
            var pid = String(p.id || "")
            var purl = String(p.url || "")
            var targetIds = panel.effectiveTargetIds(p)
            if (action.indexOf("move-group:") === 0) {
                var targetGrp = action.slice("move-group:".length)
                if (targetIds.length > 1)
                    panel.movePresetIdsToGroupRequested(targetIds, targetGrp)
                else
                    panel.movePresetToGroupRequested(pid, targetGrp)
                panel.clearSelection()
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
                if (targetIds.length > 1)
                    panel.deletePresetIdsRequested(targetIds)
                else
                    panel.deletePresetRequested(pid)
                panel.clearSelection()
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
            } else if (action === "select-folder-presets") {
                panel.selectFolderPresets(grp)
            } else if (action === "empty-folder") {
                panel.emptyFolderRequested(grp)
                panel.clearSelection()
            } else if (action === "rename-group") {
                panel.openRenameGroupEditor(grp)
            } else if (action === "delete-group") {
                panel.deleteGroupRequested(grp)
            } else if (action === "pin-group") {
                panel.groupOrderRequested(grp, "top")
            } else if (action === "move-group-up") {
                panel.groupOrderRequested(grp, "up")
            } else if (action === "move-group-down") {
                panel.groupOrderRequested(grp, "down")
            }
        }
    }
}
