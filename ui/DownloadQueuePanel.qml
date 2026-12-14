pragma ComponentBehavior: Bound

import QtQuick 2.15
import SP.Plugin 1.0

AppGroupBox {
    id: panel

    property var tasks: []
    property int maxConcurrent: 3
    property bool globalPaused: false
    property bool autoOpenQueue: true
    property bool autoRetry: true
    property string filterMode: "all" // "all" | "active" | "paused" | "completed" | "failed"
    property var contextTask: null

    signal closeRequested()
    signal pauseAllRequested()
    signal resumeAllRequested()
    signal retryAllRequested()
    signal clearCompletedRequested()
    signal clearAllRequested()
    signal maxConcurrentUpdated(int value)
    signal autoOpenUpdated(bool enabled)
    signal autoRetryUpdated(bool enabled)
    signal pauseTaskRequested(string uid)
    signal resumeTaskRequested(string uid)
    signal retryTaskRequested(string uid)
    signal prioritizeTaskRequested(string uid)
    signal removeTaskRequested(string uid, bool removeFile)
    signal copyTextRequested(string text, string toastMsg)

    readonly property var filteredTasks: {
        var list = panel.tasks || []
        if (panel.filterMode === "all")
            return list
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
        width: parent.width
        spacing: PluginTheme.dp(6)

        // 顶部标题与全局统计
        Row {
            width: parent.width
            spacing: PluginTheme.dp(8)

            Text {
                width: Math.max(0, parent.width - closeBtn.width - parent.spacing)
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
                id: closeBtn
                text: "收起"
                onClicked: panel.closeRequested()
            }
        }

        // 全局控制按钮 + 并发设置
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

        // 并发数与行为设置行
        Flow {
            width: parent.width
            spacing: PluginTheme.dp(10)

            Row {
                spacing: PluginTheme.dp(6)
                height: PluginTheme.controlHeight

                Text {
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    text: "同时下载数"
                    color: PluginTheme.mutedText
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                }

                AppSpinBox {
                    id: concurrentSpin
                    from: 1
                    to: 20
                    value: panel.maxConcurrent
                    suffixText: "个"
                    onValueModified: panel.maxConcurrentUpdated(value)
                }
            }

            AppCheckBox {
                height: PluginTheme.controlHeight
                text: "下载时自动展开队列"
                checked: panel.autoOpenQueue
                onToggled: panel.autoOpenUpdated(checked)
            }

            AppCheckBox {
                height: PluginTheme.controlHeight
                text: "失败自动续传"
                checked: panel.autoRetry
                onToggled: panel.autoRetryUpdated(checked)
            }
        }

        // 状态筛选条
        Row {
            width: parent.width
            spacing: PluginTheme.dp(4)

            Repeater {
                model: [
                    {"key": "all", "label": "全部"},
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

        // 任务列表
        Rectangle {
            width: parent.width
            height: Math.min(PluginTheme.dp(220), Math.max(PluginTheme.dp(72), queueList.contentHeight + PluginTheme.dp(8)))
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
                clip: true
                spacing: PluginTheme.dp(4)
                model: panel.filteredTasks

                delegate: Rectangle {
                    id: rowItem
                    required property var modelData
                    required property int index
                    width: queueList.width
                    height: rowCol.implicitHeight + PluginTheme.dp(8)
                    radius: PluginTheme.dp(4)
                    color: rowMouse.containsMouse ? PluginTheme.hoverBackground : "transparent"

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton)
                                panel.openTaskMenu(rowItem.modelData, rowItem, mouse.x, mouse.y)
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
                                text: String((rowItem.modelData && rowItem.modelData.name) || "下载任务")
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
                                text: panel.statusLabel(rowItem.modelData ? rowItem.modelData.status : "")
                                color: panel.statusColor(rowItem.modelData ? rowItem.modelData.status : "")
                                font.family: PluginTheme.fontFamily
                                font.pixelSize: PluginTheme.smallFontSize
                            }

                            Row {
                                id: actionRow
                                spacing: PluginTheme.dp(4)

                                AppButton {
                                    visible: rowItem.modelData && (rowItem.modelData.status === "running"
                                                                   || rowItem.modelData.status === "submitting"
                                                                   || rowItem.modelData.status === "queued")
                                    text: "暂停"
                                    onClicked: panel.pauseTaskRequested(String(rowItem.modelData.uid))
                                }

                                AppButton {
                                    visible: rowItem.modelData && rowItem.modelData.status === "paused"
                                    text: "继续"
                                    onClicked: panel.resumeTaskRequested(String(rowItem.modelData.uid))
                                }

                                AppButton {
                                    visible: rowItem.modelData && rowItem.modelData.status === "failed"
                                    text: "重试"
                                    onClicked: panel.retryTaskRequested(String(rowItem.modelData.uid))
                                }

                                AppButton {
                                    text: "移除"
                                    onClicked: panel.removeTaskRequested(String(rowItem.modelData.uid), false)
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: PluginTheme.dp(8)
                            visible: rowItem.modelData && rowItem.modelData.status !== "completed"

                            AppProgressBar {
                                requestedWidth: Math.max(40, parent.width - sizeInfo.width - parent.spacing)
                                minimumWidth: 40
                                maximumWidth: requestedWidth
                                anchors.verticalCenter: parent.verticalCenter
                                showPercentage: false
                                value: {
                                    var t = rowItem.modelData
                                    if (!t) return 0
                                    if (t.status === "completed") return 100
                                    var total = Number(t.totalBytes || 0)
                                    var recv = Number(t.receivedBytes || 0)
                                    if (total > 0)
                                        return Math.max(0, Math.min(100, (recv / total) * 100))
                                    return 0
                                }
                            }

                            Text {
                                id: sizeInfo
                                anchors.verticalCenter: parent.verticalCenter
                                text: {
                                    var t = rowItem.modelData
                                    if (!t) return ""
                                    var total = Number(t.totalBytes || 0)
                                    var recv = Number(t.receivedBytes || 0)
                                    if (t.status === "failed" && t.errorText)
                                        return String(t.errorText)
                                    if (total > 0)
                                        return panel.formatBytes(recv) + " / " + panel.formatBytes(total)
                                    if (recv > 0)
                                        return panel.formatBytes(recv)
                                    return t.status === "queued" ? "等待调度" : "准备中"
                                }
                                color: rowItem.modelData && rowItem.modelData.status === "failed"
                                       ? PluginTheme.danger : PluginTheme.mutedText
                                font.family: PluginTheme.fontFamily
                                font.pixelSize: PluginTheme.smallFontSize
                            }
                        }
                    }
                }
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
