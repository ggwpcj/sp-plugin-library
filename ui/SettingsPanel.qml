pragma ComponentBehavior: Bound

import QtQuick 2.15
import SP.Plugin 1.0

Flickable {
    id: panel
    clip: true
    contentWidth: width
    contentHeight: settingsCol.implicitHeight + PluginTheme.dp(8)
    boundsBehavior: Flickable.StopAtBounds

    property int maxConcurrent: 3
    property string saveDirectory: ""
    property string storageMode: "original"
    property bool autoRetry: true
    property bool autoSwitchToQueue: true
    property string route: "second"
    property string depthMode: "tree"
    property int presetCount: 0

    signal maxConcurrentUpdated(int value)
    signal chooseDirectoryRequested()
    signal clearDirectoryRequested()
    signal storageModeUpdated(string mode)
    signal autoRetryUpdated(bool enabled)
    signal autoSwitchUpdated(bool enabled)
    signal routeUpdated(string route)
    signal depthModeUpdated(string mode)
    signal resetDefaultsRequested()

    function storageIndex(mode) {
        if (mode === "parent") return 1
        if (mode === "current") return 2
        return 0
    }

    function routeIndex(r) {
        if (r === "direct") return 1
        if (r === "auto") return 2
        return 0
    }

    function depthIndex(d) {
        return d === "current" ? 1 : 0
    }

    onStorageModeChanged: {
        var idx = storageIndex(storageMode)
        if (storageSelect && storageSelect.currentIndex !== idx)
            storageSelect.currentIndex = idx
    }

    onRouteChanged: {
        var idx = routeIndex(route)
        if (routeSelect && routeSelect.currentIndex !== idx)
            routeSelect.currentIndex = idx
    }

    onDepthModeChanged: {
        var idx = depthIndex(depthMode)
        if (depthSelect && depthSelect.currentIndex !== idx)
            depthSelect.currentIndex = idx
    }

    Component.onCompleted: {
        storageSelect.currentIndex = storageIndex(panel.storageMode)
        routeSelect.currentIndex = routeIndex(panel.route)
        depthSelect.currentIndex = depthIndex(panel.depthMode)
    }

    Column {
        id: settingsCol
        width: panel.width
        spacing: PluginTheme.dp(10)

        // 分组 1：下载与目录存储设置
        AppGroupBox {
            width: parent.width

            Column {
                width: parent.width
                spacing: PluginTheme.dp(8)

                Text {
                    text: "下载与目录存储设置"
                    color: PluginTheme.text
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.controlFontSize
                    font.bold: true
                }

                AppFormRow {
                    width: parent.width
                    label: "同时下载"
                    AppSpinBox {
                        id: concurrentSpin
                        from: 1
                        to: 20
                        value: panel.maxConcurrent
                        suffixText: "个"
                        onValueModified: panel.maxConcurrentUpdated(value)
                    }
                }

                AppFormRow {
                    width: parent.width
                    label: "保存目录"
                    Row {
                        anchors.fill: parent
                        spacing: PluginTheme.dp(6)

                        AppTextField {
                            width: Math.max(80, parent.width - chooseDirBtn.width - clearDirBtn.width - parent.spacing * 2)
                            text: panel.saveDirectory
                            placeholderText: panel.saveDirectory.length === 0 ? "未选目录：默认保存到 SP 临时目录" : ""
                            readOnly: true
                        }

                        AppButton {
                            id: chooseDirBtn
                            text: "选择"
                            onClicked: panel.chooseDirectoryRequested()
                        }

                        AppButton {
                            id: clearDirBtn
                            text: "恢复默认"
                            enabled: panel.saveDirectory.length > 0
                            onClicked: panel.clearDirectoryRequested()
                        }
                    }
                }

                AppFormRow {
                    width: parent.width
                    label: "默认层级"
                    AppSelect {
                        id: storageSelect
                        anchors.fill: parent
                        model: ["原始层级（保留完整子目录）", "仅使用父级（只建一层父目录）", "当前目录（直接存到保存目录）"]
                        onActivated: function() {
                            var modes = ["original", "parent", "current"]
                            var m = (currentIndex >= 0 && currentIndex < modes.length) ? modes[currentIndex] : "original"
                            panel.storageModeUpdated(m)
                        }
                    }
                }

                AppCheckBox {
                    text: "下载中断或失败时自动续传（最多 5 次）"
                    checked: panel.autoRetry
                    onToggled: panel.autoRetryUpdated(checked)
                }

                AppCheckBox {
                    text: "点击「开始下载」后自动切换到「下载队列」页"
                    checked: panel.autoSwitchToQueue
                    onToggled: panel.autoSwitchUpdated(checked)
                }
            }
        }

        // 分组 2：网络线路与解析设置
        AppGroupBox {
            width: parent.width

            Column {
                width: parent.width
                spacing: PluginTheme.dp(8)

                Text {
                    text: "网络线路与解析设置"
                    color: PluginTheme.text
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.controlFontSize
                    font.bold: true
                }

                AppFormRow {
                    width: parent.width
                    label: "网络线路"
                    AppSelect {
                        id: routeSelect
                        anchors.fill: parent
                        model: ["二级代理（推荐）", "宿主核心直连", "自动选路"]
                        onActivated: function() {
                            var routes = ["second", "direct", "auto"]
                            var r = (currentIndex >= 0 && currentIndex < routes.length) ? routes[currentIndex] : "second"
                            panel.routeUpdated(r)
                        }
                    }
                }

                AppFormRow {
                    width: parent.width
                    label: "默认解析"
                    AppSelect {
                        id: depthSelect
                        anchors.fill: parent
                        model: ["全部解析（递归子目录）", "当前深度（按需逐层加载）"]
                        onActivated: function() {
                            panel.depthModeUpdated(currentIndex === 1 ? "current" : "tree")
                        }
                    }
                }
            }
        }

        // 分组 3：其他与维护
        AppGroupBox {
            width: parent.width

            Row {
                width: parent.width
                spacing: PluginTheme.dp(8)

                Text {
                    width: Math.max(0, parent.width - resetBtn.width - parent.spacing)
                    height: PluginTheme.controlHeight
                    verticalAlignment: Text.AlignVCenter
                    text: "已保存常用预设 " + panel.presetCount + " 条（重置设置不会删除预设与队列）"
                    color: PluginTheme.mutedText
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                    elide: Text.ElideRight
                }

                AppButton {
                    id: resetBtn
                    text: "恢复默认设置"
                    onClicked: panel.resetDefaultsRequested()
                }
            }
        }
    }
}
