pragma ComponentBehavior: Bound

import QtQuick 2.15
import SP.Plugin 1.0

Item {
    id: panel
    clip: true

    property var tasks: []
    property int maxConcurrent: 3
    property bool globalPaused: false
    property string filterMode: "active" // "active" | "paused" | "completed" | "failed"
    property var contextTask: null

    signal openSettingsRequested()
    signal pauseAllRequested()
    signal resumeAllRequested()
    signal retryAllRequested()
    signal clearCompletedRequested()
    signal clearAllRequested()
    signal pauseTaskRequested(string uid)
    signal resumeTaskRequested(string uid)
    signal retryTaskRequested(string uid)
    signal prioritizeTaskRequested(string uid)
    signal removeTaskRequested(string uid, bool removeFile)
    signal copyTextRequested(string text, string toastMsg)

    readonly property var filteredTasks: {
        var list = panel.tasks || []
        return list.filter(function(item) {
            if (!item) return false
            if (panel.filterMode === "active")
                return item.status === "running" || item.status === "submitting" || item.status === "queued"
            if (panel.filterMode === "paused")
                return item.status === "paused"
            if (panel.filterMode === "completed")
                return item.status === "completed"
            if (panel.filterMode === "failed")
                return item.status === "failed"
            return true
        })
    }

    onFilteredTasksChanged: syncQueueModel()
    Component.onCompleted: syncQueueModel()

    ListModel {
        id: queueModel
    }

    function syncQueueModel() {
        var list = panel.filteredTasks || []
        // 若长度和 uid 顺序一致，原地 setProperty，绝不销毁重建委托和进度条
        var sameOrder = (queueModel.count === list.length)
        if (sameOrder) {
            for (var k = 0; k < list.length; k++) {
                var item = list[k]
                if (!item || String(queueModel.get(k).uid) !== String(item.uid || "")) {
                    sameOrder = false
                    break
                }
            }
        }
        if (sameOrder) {
            for (var i = 0; i < list.length; i++) {
                var t = list[i]
                queueModel.setProperty(i, "name", String(t.name || "下载任务"))
                queueModel.setProperty(i, "url", String(t.url || ""))
                queueModel.setProperty(i, "directory", String(t.directory || ""))
                queueModel.setProperty(i, "status", String(t.status || "queued"))
                queueModel.setProperty(i, "receivedBytes", Number(t.receivedBytes || 0))
                queueModel.setProperty(i, "totalBytes", Number(t.totalBytes || 0))
                queueModel.setProperty(i, "progress", Number(t.progress || 0))
                queueModel.setProperty(i, "errorText", String(t.errorText || ""))
            }
            return
        }
        queueModel.clear()
        for (var j = 0; j < list.length; j++) {
            var row = list[j]
            if (!row) continue
            queueModel.append({
                "uid": String(row.uid || ""),
                "name": String(row.name || "下载任务"),
                "url": String(row.url || ""),
                "directory": String(row.directory || ""),
                "status": String(row.status || "queued"),
                "receivedBytes": Number(row.receivedBytes || 0),
                "totalBytes": Number(row.totalBytes || 0),
                "progress": Number(row.progress || 0),
                "errorText": String(row.errorText || "")
            })
        }
    }

    function countByStatus(matchFn) {
        var list = panel.tasks || []
        var c = 0
        for (var i = 0; i < list.length; i++) {
            if (list[i] && matchFn(list[i]))
                c++
        }
        return c
    }

    function formatBytes(bytes) {
        var n = Number(bytes || 0)
        if (!(n > 0)) return "0 B"
        var units = ["B", "KB", "MB", "GB", "TB"]
        var idx = 0
        while (n >= 1024 && idx < units.length - 1) {
            n /= 1024
            idx++
        }
        return (idx === 0 ? Math.round(n) : n.toFixed(1)) + " " + units[idx]
    }

    function statusLabel(status) {
        if (status === "running") return "下载中"
        if (status === "submitting") return "启动中"
        if (status === "queued") return panel.globalPaused ? "已暂停(排队)" : "排队中"
        if (status === "paused") return "已暂停"
        if (status === "completed") return "已完成"
        if (status === "failed") return "失败"
        return String(status || "")
    }

    function statusColor(status) {
        if (status === "running" || status === "submitting") return PluginTheme.primary
        if (status === "completed") return PluginTheme.primary
        if (status === "failed") return PluginTheme.danger
        if (status === "paused") return PluginTheme.mutedText
        return PluginTheme.mutedText
    }

    function openTaskMenu(task, anchorItem, x, y) {
        if (!task) return
        panel.contextTask = task
        var actions = []
        if (task.status === "running" || task.status === "submitting" || task.status === "queued") {
            actions.push({"text": "暂停", "action": "pause"})
        } else if (task.status === "paused") {
            actions.push({"text": "继续下载", "action": "resume"})
        } else if (task.status === "failed") {
            actions.push({"text": "重试", "action": "retry"})
        }
        if (task.status === "queued" || task.status === "paused") {
            actions.push({"text": "优先下载（移至队首）", "action": "prioritize"})
        }
        actions.push({"separator": true})
        if (task.directory && String(task.directory).length > 0)
            actions.push({"text": "复制保存路径", "action": "copy-dir"})
        if (task.url && String(task.url).length > 0)
            actions.push({"text": "复制下载链接", "action": "copy-url"})
        actions.push({"separator": true})
        actions.push({"text": "从队列移除", "action": "remove"})
        if (task.status === "completed" || task.status === "paused" || task.status === "failed")
            actions.push({"text": "移除并删除文件", "action": "remove-file"})
        taskMenu.openForActionsAtItem(actions, anchorItem, x, y)
    }

    Column {
        id: contentCol
        anchors.fill: parent
        spacing: PluginTheme.dp(6)

        // 顶部标题与全局统计
        Row {
            width: parent.width
            spacing: PluginTheme.dp(8)

            Text {
                width: Math.max(0, parent.width - settingsLinkBtn.width - parent.spacing)
                height: PluginTheme.controlHeight
                verticalAlignment: Text.AlignVCenter
                text: {
                    var running = panel.countByStatus(function(t) { return t.status === "running" || t.status === "submitting" })
                    var queued = panel.countByStatus(function(t) { return t.status === "queued" })
                    var paused = panel.countByStatus(function(t) { return t.status === "paused" })
                    var done = panel.countByStatus(function(t) { return t.status === "completed" })
                    var fail = panel.countByStatus(function(t) { return t.status === "failed" })
                    var parts = ["下载队列（" + (panel.tasks ? panel.tasks.length : 0) + "）"]
                    if (panel.globalPaused) parts.push("已全局暂停")
                    parts.push("下载中 " + running)
                    if (queued > 0) parts.push("排队 " + queued)
                    if (paused > 0) parts.push("暂停 " + paused)
                    if (done > 0) parts.push("完成 " + done)
                    if (fail > 0) parts.push("失败 " + fail)
                    return parts.join(" · ")
                }
                color: PluginTheme.text
                font.family: PluginTheme.fontFamily
                font.pixelSize: PluginTheme.controlFontSize
                font.bold: true
                elide: Text.ElideRight
            }

            AppButton {
                id: settingsLinkBtn
                text: "并发上限 " + panel.maxConcurrent + " 个"
                onClicked: panel.openSettingsRequested()
            }
        }

        // 全局控制按钮
        Flow {
            width: parent.width
            spacing: PluginTheme.dp(6)

            AppButton {
                text: "全部开始/继续"
                enabled: panel.countByStatus(function(t) {
                    return t.status === "paused" || t.status === "queued"
                }) > 0 || panel.globalPaused
                onClicked: panel.resumeAllRequested()
            }

            AppButton {
                text: "全部暂停"
                enabled: panel.countByStatus(function(t) {
                    return t.status === "running" || t.status === "submitting" || t.status === "queued"
                }) > 0 && !panel.globalPaused
                onClicked: panel.pauseAllRequested()
            }

            AppButton {
                text: "全部重试"
                enabled: panel.countByStatus(function(t) { return t.status === "failed" }) > 0
                onClicked: panel.retryAllRequested()
            }

            AppButton {
                text: "清空已完成"
                enabled: panel.countByStatus(function(t) { return t.status === "completed" }) > 0
                onClicked: panel.clearCompletedRequested()
            }

            AppButton {
                text: "清空全部"
                enabled: panel.tasks && panel.tasks.length > 0
                onClicked: panel.clearAllRequested()
            }
        }

        // 状态筛选条（仅保留：进行中 / 已暂停 / 已完成 / 失败）
        Row {
            width: parent.width
            spacing: PluginTheme.dp(4)

            Repeater {
                model: [
                    {"key": "active", "label": "进行中"},
                    {"key": "paused", "label": "已暂停"},
                    {"key": "completed", "label": "已完成"},
                    {"key": "failed", "label": "失败"}
                ]
                delegate: AppButton {
                    required property var modelData
                    text: modelData.label
                    primary: panel.filterMode === modelData.key
                    onClicked: panel.filterMode = modelData.key
                }
            }
        }

        // 任务列表（占满剩余全部高度）
        Rectangle {
            width: parent.width
            height: Math.max(PluginTheme.dp(80), parent.height - y)
            color: "transparent"
            border.color: PluginTheme.border
            border.width: 1
            radius: PluginTheme.dp(4)

            Text {
                anchors.centerIn: parent
                visible: panel.filteredTasks.length === 0
                text: panel.tasks && panel.tasks.length > 0 ? "当前筛选下无任务" : "暂无下载任务"
                color: PluginTheme.mutedText
                font.family: PluginTheme.fontFamily
                font.pixelSize: PluginTheme.smallFontSize
            }

            ListView {
                id: queueList
                anchors.fill: parent
                anchors.margins: PluginTheme.dp(4)
                anchors.rightMargin: PluginTheme.dp(10)
                clip: true
                spacing: PluginTheme.dp(4)
                interactive: true
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                model: queueModel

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
                        event.accepted = queueList.scrollByWheel(distance)
                    }
                }

                delegate: Rectangle {
                    id: rowItem
                    required property string uid
                    required property string name
                    required property string url
                    required property string directory
                    required property string status
                    required property real receivedBytes
                    required property real totalBytes
                    required property real progress
                    required property string errorText
                    required property int index
                    width: ListView.view ? ListView.view.width : 0
                    height: rowCol.implicitHeight + PluginTheme.dp(8)
                    radius: PluginTheme.dp(4)
                    color: rowMouse.containsMouse ? Qt.rgba(0.5, 0.5, 0.5, 0.12) : "transparent"

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton)
                                panel.openTaskMenu({
                                    "uid": rowItem.uid,
                                    "name": rowItem.name,
                                    "url": rowItem.url,
                                    "directory": rowItem.directory,
                                    "status": rowItem.status
                                }, rowItem, mouse.x, mouse.y)
                        }
                    }

                    Column {
                        id: rowCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: PluginTheme.dp(4)
                        spacing: PluginTheme.dp(3)

                        Row {
                            width: parent.width
                            spacing: PluginTheme.dp(6)

                            Text {
                                width: Math.max(0, parent.width - statusBadge.width - actionRow.width - parent.spacing * 2)
                                height: PluginTheme.dp(22)
                                verticalAlignment: Text.AlignVCenter
                                text: rowItem.name
                                color: PluginTheme.text
                                font.family: PluginTheme.fontFamily
                                font.pixelSize: PluginTheme.smallFontSize
                                font.bold: true
                                elide: Text.ElideMiddle
                            }

                            Text {
                                id: statusBadge
                                height: PluginTheme.dp(22)
                                verticalAlignment: Text.AlignVCenter
                                text: panel.statusLabel(rowItem.status)
                                color: panel.statusColor(rowItem.status)
                                font.family: PluginTheme.fontFamily
                                font.pixelSize: PluginTheme.smallFontSize
                            }

                            Row {
                                id: actionRow
                                spacing: PluginTheme.dp(4)

                                AppButton {
                                    visible: rowItem.status === "running"
                                             || rowItem.status === "submitting"
                                             || rowItem.status === "queued"
                                    text: "暂停"
                                    onClicked: panel.pauseTaskRequested(rowItem.uid)
                                }

                                AppButton {
                                    visible: rowItem.status === "paused"
                                    text: "继续"
                                    onClicked: panel.resumeTaskRequested(rowItem.uid)
                                }

                                AppButton {
                                    visible: rowItem.status === "failed"
                                    text: "重试"
                                    onClicked: panel.retryTaskRequested(rowItem.uid)
                                }

                                AppButton {
                                    text: "移除"
                                    onClicked: panel.removeTaskRequested(rowItem.uid, false)
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: PluginTheme.dp(8)

                            // 进度条：未下载空心、下载中按百分比填充、已完成实心满条、失败红色
                            Rectangle {
                                id: progressTrack
                                width: Math.max(60, parent.width - sizeInfo.width - parent.spacing)
                                height: PluginTheme.dp(10)
                                radius: PluginTheme.dp(5)
                                anchors.verticalCenter: parent.verticalCenter
                                color: "transparent"
                                border.width: 1
                                border.color: rowItem.status === "failed"
                                              ? PluginTheme.danger
                                              : (rowItem.status === "completed" ? PluginTheme.primary : PluginTheme.border)
                                clip: true

                                readonly property real ratio: {
                                    if (rowItem.status === "completed") return 1.0
                                    if (rowItem.status === "failed") {
                                        if (rowItem.totalBytes > 0 && rowItem.receivedBytes > 0)
                                            return Math.max(0.15, Math.min(1.0, rowItem.receivedBytes / rowItem.totalBytes))
                                        return 1.0
                                    }
                                    if (rowItem.progress > 0)
                                        return Math.max(0, Math.min(1.0, rowItem.progress / 100.0))
                                    if (rowItem.totalBytes > 0)
                                        return Math.max(0, Math.min(1.0, rowItem.receivedBytes / rowItem.totalBytes))
                                    return 0
                                }

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    width: Math.round(parent.width * parent.ratio)
                                    radius: parent.radius
                                    color: rowItem.status === "failed"
                                           ? PluginTheme.danger
                                           : (rowItem.status === "paused" ? PluginTheme.mutedText : PluginTheme.primary)
                                }
                            }

                            Text {
                                id: sizeInfo
                                anchors.verticalCenter: parent.verticalCenter
                                text: {
                                    if (rowItem.status === "failed" && rowItem.errorText)
                                        return rowItem.errorText
                                    if (rowItem.totalBytes > 0) {
                                        var pct = rowItem.status === "completed" ? 100
                                                  : Math.round(Math.max(0, Math.min(100, (rowItem.receivedBytes / rowItem.totalBytes) * 100)))
                                        return panel.formatBytes(rowItem.receivedBytes) + " / " + panel.formatBytes(rowItem.totalBytes) + " (" + pct + "%)"
                                    }
                                    if (rowItem.receivedBytes > 0) {
                                        var p2 = rowItem.progress > 0 ? " (" + Math.round(rowItem.progress) + "%)" : ""
                                        return panel.formatBytes(rowItem.receivedBytes) + p2
                                    }
                                    if (rowItem.status === "completed") return "已完成 (100%)"
                                    return rowItem.status === "queued" ? "等待调度 (0%)" : "准备中 (0%)"
                                }
                                color: rowItem.status === "failed"
                                       ? PluginTheme.danger : PluginTheme.mutedText
                                font.family: PluginTheme.fontFamily
                                font.pixelSize: PluginTheme.smallFontSize
                            }
                        }
                    }
                }
            }

            // 垂直滚动条指示器
            Rectangle {
                visible: queueList.contentHeight > queueList.height
                anchors.right: parent.right
                anchors.rightMargin: PluginTheme.dp(3)
                width: PluginTheme.dp(4)
                radius: PluginTheme.dp(2)
                color: PluginTheme.mutedText
                opacity: 0.45
                y: PluginTheme.dp(4) + queueList.visibleArea.yPosition * (parent.height - PluginTheme.dp(8))
                height: Math.max(PluginTheme.dp(20), queueList.visibleArea.heightRatio * (parent.height - PluginTheme.dp(8)))
            }
        }
    }

    AppContextMenu {
        id: taskMenu
        onActionTriggered: function(action) {
            var task = panel.contextTask
            if (!task) return
            var uid = String(task.uid || "")
            if (action === "pause") {
                panel.pauseTaskRequested(uid)
            } else if (action === "resume") {
                panel.resumeTaskRequested(uid)
            } else if (action === "retry") {
                panel.retryTaskRequested(uid)
            } else if (action === "prioritize") {
                panel.prioritizeTaskRequested(uid)
            } else if (action === "copy-dir") {
                panel.copyTextRequested(String(task.directory || ""), "已复制保存路径")
            } else if (action === "copy-url") {
                panel.copyTextRequested(String(task.url || ""), "已复制下载链接")
            } else if (action === "remove") {
                panel.removeTaskRequested(uid, false)
            } else if (action === "remove-file") {
                panel.removeTaskRequested(uid, true)
            }
        }
    }
}
