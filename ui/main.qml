pragma ComponentBehavior: Bound

import QtQuick 2.15
import SP.Plugin 1.0

PluginWorkspacePage {
    id: root
    toolbarHorizontalInset: 0

    property string requestId: ""
    property bool treeParsing: false
    property real treeProgress: 0
    property int parsedFolders: 0
    property int discoveredFolders: 0
    property string saveDirectory: String(root.spPlugin.get("saveDirectory", ""))
    property string route: String(root.spPlugin.get("route", "second"))
    property string depthMode: String(root.spPlugin.get("depthMode", "tree"))
    property string storageMode: String(root.spPlugin.get("storageMode", "original"))
    property var contextRowData: null
    property string totalSizeText: ""
    property var queueByRequest: ({})
    property var queueByTask: ({})
    property var queueTasks: []
    property int queueSeq: 0
    property bool globalPaused: false
    property int maxConcurrentDownloads: Math.max(1, Math.min(20, Number(root.spPlugin.get("maxConcurrentDownloads", 3)) || 3))
    property bool autoSwitchToQueue: root.spPlugin.get("autoSwitchToQueue", true) !== false
    property string activeTab: "list" // "list" | "presets" | "queue" | "settings"
    property var savedLinks: []
    property var presetGroups: []
    property int queuedCount: 0
    property int finishedCount: 0
    property int failedCount: 0
    property int batchTotal: 0
    property var completedList: []
    property var failedList: []
    property string completionDirectory: ""
    property bool bannerVisible: false
    property string activityText: ""
    property bool autoRetry: root.spPlugin.get("autoRetry", true) !== false
    property var pendingRetry: ({})
    property var driveRows: []
    property string treeRootUrl: ""
    property var pathStack: []
    property var folderCache: ({})
    property var folderCacheOrder: []
    property bool treeCacheComplete: false
    property bool treeCacheTruncated: false
    property string pendingFolderId: ""
    property var pendingPathStack: []
    property var pendingRestorePath: []
    property bool pendingRefresh: false
    property string sizeRequestId: ""
    property string sizeFolderId: ""
    property var sizeQueueIds: []
    property var sizeBatchIds: []
    property int sizeCompleted: 0
    property int sizeTotal: 0
    property int sizeResolved: 0
    property string presetImportPickerId: ""
    property string presetExportPickerId: ""
    property string presetIoRequestId: ""
    property string presetIoMethod: ""
    readonly property real actionButtonWidth: parseButton.minWidth
    readonly property int batchRunning: Math.max(0, root.batchTotal
                                                 - root.finishedCount
                                                 - root.failedCount)
    statusText: root.activeTab === "queue"
                ? "下载队列 · " + root.downloadStatusText()
                : (root.activityText.length > 0 ? root.activityText
                                                : root.downloadStatusText())

    TextMetrics {
        id: depthOptionMetrics
        text: "全部解析"
        font.family: PluginTheme.fontFamily
        font.pixelSize: PluginTheme.controlFontSize
    }

    TextMetrics {
        id: storageOptionMetrics
        text: "仅使用父级"
        font.family: PluginTheme.fontFamily
        font.pixelSize: PluginTheme.controlFontSize
    }

    function selectFitWidth(metrics, control) {
        return Math.ceil(metrics.width) + control.horizontalPadding * 2
               + control.indicatorSize + PluginTheme.dp(8)
    }

    Component.onCompleted: {
        if (depthBox) depthBox.currentIndex = (root.depthMode === "current") ? 1 : 0
        if (storageBox) storageBox.currentIndex = (root.storageMode === "parent") ? 1 : (root.storageMode === "current") ? 2 : 0
        if (root.route === "auto") {
            root.route = "second"
            root.spPlugin.set("route", root.route)
        }
        root.loadSavedLinks()
    }

    function chooseDirectory() {
        root.spPlugin.chooseDirectory("选择保存目录", root.saveDirectory)
    }

    function setActivity(text) {
        root.activityText = String(text || "")
    }

    function clearActivity() {
        root.activityText = ""
    }

    function downloadStatusText() {
        if (root.activeTab === "presets")
            return "常用链接预设 (" + (root.savedLinks ? root.savedLinks.length : 0) + ")"
        var total = root.queueTasks ? root.queueTasks.length : 0
        if (total <= 0 && root.batchTotal <= 0)
            return "就绪"
        var running = 0
        var waiting = 0
        var paused = 0
        for (var i = 0; i < total; i++) {
            var st = root.queueTasks[i] ? root.queueTasks[i].status : ""
            if (st === "running" || st === "submitting") running++
            else if (st === "queued") waiting++
            else if (st === "paused") paused++
        }
        var parts = ["下载中 " + running]
        if (waiting > 0) parts.push("排队 " + waiting)
        if (paused > 0) parts.push("暂停 " + paused)
        if (root.finishedCount > 0) parts.push("已完成 " + root.finishedCount)
        if (root.failedCount > 0) parts.push("失败 " + root.failedCount)
        return parts.join(" · ") + " · 共 " + Math.max(total, root.batchTotal) + " 个任务"
    }

    function resetBatch() {
        root.batchTotal = 0
        root.queuedCount = 0
        root.finishedCount = 0
        root.failedCount = 0
        root.completedList = []
        root.failedList = []
        root.completionDirectory = ""
        root.bannerVisible = false
    }

    function elidePath(path) {
        var text = String(path || "")
        if (text.length <= 52)
            return text
        return text.slice(0, 20) + "…" + text.slice(text.length - 28)
    }

    function batchFinished() {
        return root.batchTotal > 0 && root.batchRunning <= 0
    }

    function recordFailure(name) {
        root.failedCount++
        root.queuedCount = Math.max(0, root.queuedCount - 1)
        root.failedList = root.failedList.concat([String(name || "下载任务")])
    }

    function updateBanner() {
        if (!root.batchFinished())
            return
        root.bannerVisible = true
        root.clearActivity()
        var ok = root.finishedCount
        var bad = root.failedCount
        var target = root.completionDirectory.length > 0
            ? root.elidePath(root.completionDirectory)
            : "SP 临时下载目录"
        if (bad > 0) {
            root.spPlugin.showToast("下载结束：成功 " + ok + " 个，失败 " + bad
                                    + " 个（详见页面提示）",
                                    "warning", "gdrive-batch-done")
            return
        }
        root.spPlugin.showToast("下载完成：" + ok + " 个文件已保存到 " + target,
                                "success", "gdrive-batch-done")
    }

    function copyText(text, okMessage) {
        var value = String(text || "")
        if (value.length === 0) {
            root.spPlugin.showToast("没有可复制的内容", "warning",
                                    "gdrive-copy-empty")
            return
        }
        if (!root.spPlugin.copyText(value)) {
            root.spPlugin.showToast("复制失败，请手动选择文本", "error",
                                    "gdrive-copy-failed")
            return
        }
        root.spPlugin.showToast(okMessage, "success", "gdrive-copied")
    }

    function copyDirectory() {
        var dir = root.completionDirectory
        if (dir.length === 0) {
            root.spPlugin.showToast("未设置保存目录：文件在 SP 临时下载目录",
                                    "warning", "gdrive-copy-empty")
            return
        }
        root.copyText(dir, "已复制保存目录路径")
    }

    function copyFileList() {
        if (root.completedList.length === 0 && root.failedList.length === 0) {
            root.spPlugin.showToast("本次没有下载记录", "warning",
                                    "gdrive-copy-empty")
            return
        }
        var lines = ["保存目录：" + (root.completionDirectory.length > 0
                                     ? root.completionDirectory
                                     : "SP 临时下载目录"), "", "成功 " + root.finishedCount + " 个："]
        for (var i = 0; i < root.completedList.length; i++)
            lines.push("  " + root.completedList[i])
        if (root.failedList.length > 0) {
            lines.push("", "失败 " + root.failedList.length + " 个：")
            for (var j = 0; j < root.failedList.length; j++)
                lines.push("  " + root.failedList[j])
        }
        root.copyText(lines.join("\n"), "已复制本次下载清单")
    }

    function formatBytes(bytes) {
        var size = Number(bytes || 0)
        if (!(size > 0))
            return "未知"
        var units = ["B", "KB", "MB", "GB", "TB"]
        var value = size
        var index = 0
        while (value >= 1024 && index < units.length - 1) {
            value /= 1024
            index++
        }
        return (index === 0 ? String(Math.round(value)) : (Math.round(value * 10) / 10).toFixed(1)) + " " + units[index]
    }

    function routeLabelText() {
        if (root.route === "front")
            return "一级代理"
        if (root.route === "second")
            return "二级代理"
        if (root.route === "managed_direct") {
            try {
                var label = root.spPlugin.routeLabel("managed_direct", "核心内直连")
                return String(label || "核心内直连")
            } catch (error) {
                return "核心内直连"
            }
        }
        return "二级代理"
    }

    function chooseRoute(routeName) {
        root.route = (routeName === "front") ? "front" : "second"
        root.spPlugin.set("route", root.route)
        root.resetFolderCache()
        if (root.pathStack.length > 0)
            root.setActivity("线路已切换；目录缓存已清除，请刷新当前目录");
        root.spPlugin.checkProxy(root.route, "解析谷歌网盘")
    }

    function routeMenuActions() {
        var directLabel = ""
        try {
            directLabel = root.spPlugin.routeLabel("managed_direct", "核心内直连")
        } catch (error) {
            directLabel = "核心内直连"
        }
        return [
            {"text": directLabel, "action": "managed_direct"},
            {"text": "一级代理", "action": "front"},
            {"text": "二级代理", "action": "second"}
        ]
    }

    function handleRouteAction(action) {
        root.chooseRoute(action)
    }

    function folderIdFor(row) {
        return String((row && (row.id || row.folderId)) || "")
    }

    function isFolderRow(row) {
        return !!(row && String(row.type || "") === "folder")
    }

    function resolveFolderTree(url) {
        if (!/\/drive\/(?:u\/\d+\/)?folders\//.test(url))
            return ""
        var m = url.match(/\/drive\/(?:u\/\d+\/)?folders\/([^/?#]+)/)
        return (m && m[1]) || ""
    }

    function folderUrl(folderId) {
        return "https://drive.google.com/drive/folders/" + String(folderId || "")
    }

    function resetFolderCache() {
        root.cancelSizeRequest()
        root.folderCache = ({})
        root.folderCacheOrder = []
        root.treeCacheComplete = false
        root.treeCacheTruncated = false
    }

    function cancelSizeRequest() {
        if (root.sizeRequestId.length > 0)
            root.spPlugin.cancel(root.sizeRequestId)
        root.sizeRequestId = ""
        root.sizeFolderId = ""
        root.sizeQueueIds = []
        root.sizeBatchIds = []
        root.sizeCompleted = 0
        root.sizeTotal = 0
        root.sizeResolved = 0
    }

    function immediateSize(items) {
        var total = 0
        for (var i = 0; i < items.length; i++) {
            if (String(items[i].type || "") === "file")
                total += Number(items[i].sizeBytes || 0)
        }
        return total
    }

    function hasKnownSize(item) {
        return Number((item || {}).sizeBytes || 0) > 0
                || String((item || {}).sizeDisplay || (item || {}).size || "").trim().length > 0
    }

    function unknownSizeCount(items) {
        var count = 0
        for (var i = 0; i < items.length; i++) {
            if (String(items[i].type || "") === "file"
                    && !root.hasKnownSize(items[i]))
                count++
        }
        return count
    }

    function requestSelectedSizes() {
        if (root.requestId.length > 0 || root.sizeRequestId.length > 0) {
            root.spPlugin.showToast("请等待当前任务完成", "warning", "gdrive-size-busy")
            return
        }
        if (root.pathStack.length === 0)
            return
        var selected = table.selectedItems().filter(function(item) {
            return item && item.type === "file"
        })
        if (selected.length === 0) {
            root.spPlugin.showToast("请先勾选要解析大小的文件", "warning", "gdrive-size-select")
            return
        }
        if ((root.route === "front" || root.route === "second")
                && !root.spPlugin.checkProxy(root.route, "解析谷歌网盘文件大小"))
            return
        var ids = selected.filter(function(item) {
            return !root.hasKnownSize(item)
        }).map(function(item) { return String(item.id || "") }).filter(function(id) {
            return id.length > 0
        })
        if (ids.length === 0) {
            root.spPlugin.showToast("选中文件的大小已在缓存中", "success", "gdrive-size-cached")
            return
        }
        root.sizeFolderId = String(root.pathStack[root.pathStack.length - 1].id || "")
        root.sizeQueueIds = ids
        root.sizeTotal = ids.length
        root.sizeCompleted = 0
        root.sizeResolved = 0
        root.startNextSizeBatch()
    }

    function startNextSizeBatch() {
        if (root.sizeQueueIds.length === 0)
            return
        var batch = root.sizeQueueIds.slice(0, 64)
        var request = root.spPlugin.call("probe_folder_sizes",
                                         {"folderId": root.sizeFolderId,
                                          "fileIds": batch, "route": root.route}, 300000)
        if (!request) {
            root.spPlugin.showToast("文件大小解析任务无法启动", "error", "gdrive-size-start")
            root.cancelSizeRequest()
            return
        }
        root.sizeQueueIds = root.sizeQueueIds.slice(batch.length)
        root.sizeBatchIds = batch
        root.sizeRequestId = request
        root.setActivity("正在解析选中文件大小 " + root.sizeCompleted + "/" + root.sizeTotal);
    }

    function rememberFolder(folderId, folderName, items) {
        var cache = ({})
        for (var key in root.folderCache)
            cache[key] = root.folderCache[key]
        var order = root.folderCacheOrder.slice()
        var oldIndex = order.indexOf(folderId)
        if (oldIndex >= 0)
            order.splice(oldIndex, 1)
        cache[folderId] = {"name": String(folderName || ""),
                           "items": items, "totalSize": root.immediateSize(items)}
        order.push(folderId)
        var limit = root.treeCacheComplete || root.treeCacheTruncated ? 5001 : 256
        while (order.length > limit)
            delete cache[order.shift()]
        root.folderCache = cache
        root.folderCacheOrder = order
    }

    function rememberTree(folderId, folderName, items) {
        var cache = ({})
        for (var key in root.folderCache)
            cache[key] = root.folderCache[key]
        var order = []
        var stack = [{"id": folderId, "name": folderName, "items": items}]
        var seen = ({})
        while (stack.length > 0) {
            var folder = stack.pop()
            var id = String(folder.id || "")
            if (!id || seen[id] || folder.loaded === false)
                continue
            seen[id] = true
            var children = folder.items || []
            cache[id] = {"name": String(folder.name || ""),
                         "items": children, "totalSize": root.immediateSize(children)}
            order.push(id)
            for (var i = children.length - 1; i >= 0; i--) {
                var child = children[i]
                if (String(child.type || "") === "folder" && !child._reused)
                    stack.push({"id": child.id, "name": child.name,
                                "items": child.children || [],
                                "loaded": child._loaded === true})
            }
        }
        var retained = root.folderCacheOrder.filter(function(id) { return !seen[id] })
        order = retained.concat(order)
        while (order.length > 5001)
            delete cache[order.shift()]
        root.folderCache = cache
        root.folderCacheOrder = order
    }

    function invalidateCacheBranch(folderId) {
        var cache = ({})
        for (var key in root.folderCache)
            cache[key] = root.folderCache[key]
        var pending = [folderId]
        var removed = ({})
        while (pending.length > 0) {
            var id = String(pending.pop() || "")
            if (!id || removed[id])
                continue
            removed[id] = true
            var entry = cache[id]
            if (entry) {
                var children = entry.items || []
                for (var i = 0; i < children.length; i++) {
                    if (String(children[i].type || "") === "folder")
                        pending.push(String(children[i].id || ""))
                }
            }
            delete cache[id]
        }
        root.folderCache = cache
        root.folderCacheOrder = root.folderCacheOrder.filter(function(id) {
            return !removed[id]
        })
        root.cancelSizeRequest()
        root.treeCacheComplete = false
        root.treeCacheTruncated = true
    }

    function showFolderSnapshot(folderId, nextPath) {
        var snapshot = root.folderCache[folderId]
        if (!snapshot)
            return false
        var path = nextPath.slice()
        if (path.length > 0 && !String(path[0].name || "").length
                && String(path[0].id || "") === folderId)
            path[0] = {"id": folderId, "name": snapshot.name || folderId}
        root.pathStack = path
        root.driveRows = snapshot.items
        root.totalSizeText = snapshot.totalSize > 0
                ? root.formatBytes(snapshot.totalSize) : "0 B"
        var unknown = root.unknownSizeCount(snapshot.items)
        root.setActivity("共 " + snapshot.items.length + " 项，"
                         + (unknown > 0 ? unknown + " 个文件大小未提供"
                                        + (snapshot.totalSize > 0
                                           ? "；已知大小 " + root.totalSizeText : "")
                                        : "总大小 " + root.totalSizeText)
                         + (root.treeCacheComplete ? "；完整层级已缓存"
                            : root.treeCacheTruncated ? "；部分层级已缓存，其余按需读取"
                            : "；已访问目录直接复用"))
        return true
    }

    function loadFolder(url, nextPath, forceRefresh, prefetchAll, restorePath) {
        if (root.requestId.length > 0)
            return
        var folderId = root.resolveFolderTree(url)
        if (!folderId)
            return
        if (root.sizeRequestId.length > 0
                && (root.sizeFolderId !== folderId || forceRefresh || prefetchAll))
            root.cancelSizeRequest()
        if (!forceRefresh && !prefetchAll && root.folderCache[folderId]) {
            root.showFolderSnapshot(folderId, nextPath)
            return
        }
        if ((root.route === "front" || root.route === "second")
                && !root.spPlugin.checkProxy(root.route, "读取谷歌网盘目录"))
            return
        root.pendingFolderId = folderId
        root.pendingPathStack = nextPath.slice()
        root.pendingRestorePath = restorePath ? restorePath.slice() : []
        root.pendingRefresh = forceRefresh === true
        root.treeParsing = prefetchAll === true
        root.treeProgress = root.treeParsing ? 0.05 : 0
        root.parsedFolders = 0
        root.discoveredFolders = root.treeParsing ? 1 : 0
        root.setActivity(prefetchAll ? "正在解析完整目录树..." : "正在获取目录内容...");
        var ancestors = nextPath.slice(0, -1).map(function(entry) {
            return String(entry.name || "")
        }).filter(function(name) { return name.length > 0 })
        root.requestId = root.spPlugin.call(
            prefetchAll ? "list_folder_tree" : "list_folder",
            {"url": url, "route": root.route,
             "forceRefresh": forceRefresh === true,
             "parentPath": "/" + ancestors.join("/")}, 300000)
    }

    function loadFileUrl(url) {
        linkField.text = url
        root.treeParsing = false
        root.setActivity("正在获取文件下载地址...");
        root.requestId = root.spPlugin.call("resolve_download", {"url": url, "route": root.route}, 120000)
    }

    function stopParsing() {
        var activeId = root.requestId
        if (!activeId)
            return
        if (!root.spPlugin.cancel(activeId)) {
            root.setActivity("解析任务正在完成，请稍候");
            return
        }
        root.requestId = ""
        root.treeParsing = false
        root.pendingFolderId = ""
        root.pendingPathStack = []
        root.pendingRestorePath = []
        root.pendingRefresh = false
        root.setActivity("解析已停止；已显示的目录保持不变");
    }

    function openFolder(row) {
        if (!root.isFolderRow(row) || root.requestId.length > 0)
            return
        var fid = root.folderIdFor(row)
        if (!fid)
            return
        if ((root.route === "front" || root.route === "second")
                && !root.spPlugin.checkProxy(root.route, "进入谷歌网盘文件夹")
                && !root.folderCache[fid])
            return
        var next = root.pathStack.slice()
        next.push({"id": fid, "name": String(row.name || "")})
        root.loadFolder(root.folderUrl(fid), next, false, false)
    }

    function goToPath(index) {
        if (root.requestId.length > 0 || index < 0 || index >= root.pathStack.length)
            return
        var next = root.pathStack.slice(0, index + 1)
        root.loadFolder(root.folderUrl(next[index].id), next, false, false)
    }

    function goUp() {
        root.goToPath(root.pathStack.length - 2)
    }

    function goToRoot() {
        root.goToPath(0)
    }

    function refreshCurrent() {
        if (root.requestId.length > 0)
            return
        if (root.pathStack.length <= 0) {
            root.parseLink()
            return
        }
        var current = root.pathStack[root.pathStack.length - 1]
        root.loadFolder(root.folderUrl(current.id), root.pathStack, true, false)
    }

    function parseLink() {
        var link = linkField.text.trim()
        if (link.length === 0) {
            root.spPlugin.showToast("请输入谷歌网盘分享链接", "warning", "gdrive-empty-link")
            return
        }
        if (!/^https:\/\/drive\.google\.com\//.test(link)) {
            root.spPlugin.showToast("链接必须以 https://drive.google.com/ 开头", "warning", "gdrive-bad-link")
            return
        }
        root.driveRows = []
        root.pathStack = []
        root.treeRootUrl = link
        root.resetFolderCache()
        if (/\/drive\/(?:u\/\d+\/)?folders\//.test(link)) {
            var fid = root.resolveFolderTree(link)
            if (fid)
                root.loadFolder(link, [{"id": fid, "name": ""}], false,
                                root.depthMode === "tree")
        } else if (root.isAmbiguousShareLink(link)) {
            // open?id= 既可能是文件也可能是文件夹，需后端跟随重定向判定类型
            root.probeLinkKind(link)
        } else {
            root.loadFileUrl(link)
        }
    }

    function isAmbiguousShareLink(url) {
        return /\/open\?(?:[^#]*&)?id=/.test(url) || /[?&]folder=/.test(url)
    }

    function probeLinkKind(url) {
        if (root.requestId.length > 0)
            return
        root.treeParsing = false
        root.setActivity("正在识别链接类型...");
        root.requestId = root.spPlugin.call("probe_link", {"url": url, "route": root.route}, 60000)
    }

    function buildSaveDirectory(entry) {
        var base = String(root.saveDirectory || "").replace(/[\\/]+$/, "")
        if (base.length === 0)
            return ""
        if (root.storageMode === "current")
            return base
        var path = String(entry && entry.path ? entry.path : "").replace(/\\/g, "/").replace(/^\/+/, "").replace(/\/+$/, "")
        if (path.length === 0)
            return base
        var parts = path.split("/").filter(function(p) { return p && p.length > 0 })
        var safe = []
        for (var i = 0; i < parts.length; i++) {
            var cleaned = parts[i].replace(/[\\/:*?"<>|]/g, "_").trim()
            if (cleaned && cleaned !== "." && cleaned !== "..")
                safe.push(cleaned)
        }
        if (root.storageMode === "parent") {
            if (safe.length > 0)
                return base + "/" + safe[safe.length - 1]
            return base
        }
        return base + (safe.length > 0 ? "/" + safe.join("/") : "")
    }

    function refreshQueueTasks() {
        root.queueTasks = root.queueTasks.slice()
    }

    function findTaskIndexByUid(uid) {
        for (var i = 0; i < root.queueTasks.length; i++) {
            if (root.queueTasks[i] && String(root.queueTasks[i].uid) === String(uid))
                return i
        }
        return -1
    }

    function findTaskByKey(key) {
        for (var i = 0; i < root.queueTasks.length; i++) {
            if (root.queueTasks[i] && String(root.queueTasks[i].key) === String(key))
                return root.queueTasks[i]
        }
        return null
    }

    function activeDownloadCount() {
        var count = 0
        for (var i = 0; i < root.queueTasks.length; i++) {
            var t = root.queueTasks[i]
            if (t && (t.status === "running" || t.status === "submitting"))
                count++
        }
        return count
    }

    function submitTaskToHost(task) {
        if (!task || !task.url)
            return
        task.status = "submitting"
        task.errorText = ""
        task.userPaused = false
        root.spPlugin.log("提交宿主下载 name=" + String(task.name || "")
                          + " route=" + String(root.route || "")
                          + " dir=" + String(task.directory || ""))
        var requestId = root.spPlugin.download({
            "url": String(task.url),
            "directory": String(task.directory || ""),
            "fileName": String(task.name || "file"),
            "displayName": String(task.name || "file"),
            "taskKey": String(task.key || ""),
            "kind": "gdrive",
            "route": root.route,
            "autoRename": false,
            "restartCompleted": false,
            "showProgressToast": false
        })
        var reqStr = String(requestId || "")
        if (reqStr.length === 0) {
            task.status = "failed"
            task.errorText = "宿主未创建下载请求"
            root.recordFailure(task.name)
            root.spPlugin.showToast("创建下载失败：" + String(task.name), "error", "gdrive-queue-fail")
            root.updateBanner()
            return
        }
        task.requestId = reqStr
        root.queueByRequest[reqStr] = task
    }

    function scheduleQueue() {
        if (root.globalPaused)
            return
        var limit = Math.max(1, Number(root.maxConcurrentDownloads || 3))
        var changed = false
        while (root.activeDownloadCount() < limit) {
            var nextTask = null
            for (var i = 0; i < root.queueTasks.length; i++) {
                var candidate = root.queueTasks[i]
                if (candidate && candidate.status === "queued") {
                    nextTask = candidate
                    break
                }
            }
            if (!nextTask)
                break
            changed = true
            if (nextTask.taskId && String(nextTask.taskId).length > 0) {
                nextTask.status = "running"
                nextTask.userPaused = false
                if (nextTask.needsRetry) {
                    nextTask.needsRetry = false
                    root.spPlugin.controlDownload("retry", String(nextTask.taskId), false)
                } else {
                    root.spPlugin.controlDownload("resume", String(nextTask.taskId), false)
                }
            } else {
                root.submitTaskToHost(nextTask)
            }
        }
        if (changed)
            root.refreshQueueTasks()
    }

    function enqueueDownload(entry, fromBatch) {
        if (!entry || !entry.downloadUrl) {
            root.spPlugin.log("跳过下载：条目无 downloadUrl → " + String(entry && entry.name ? entry.name : "(空)"))
            return false
        }
        if (!fromBatch && root.batchFinished())
            root.resetBatch()
        root.clearActivity()
        var key = "gdrive-" + String(entry.id || entry.rowId || entry.name || "")
        var existing = root.findTaskByKey(key)
        if (existing && (existing.status === "queued" || existing.status === "submitting"
                         || existing.status === "running" || existing.status === "paused")) {
            if (!fromBatch)
                root.spPlugin.showToast("已在下载队列中：" + String(entry.name || "文件"),
                                        "normal", "gdrive-dup-queue")
            return false
        }
        var directory = root.buildSaveDirectory(entry)
        var taskObj = {
            "uid": "q-" + (++root.queueSeq),
            "key": key,
            "name": String(entry.name || "file"),
            "url": String(entry.downloadUrl),
            "directory": directory,
            "status": "queued",
            "requestId": "",
            "taskId": "",
            "receivedBytes": 0,
            "totalBytes": Number(entry.sizeBytes || 0),
            "progress": 0,
            "retries": 0,
            "errorText": "",
            "userPaused": false,
            "needsRetry": false
        }
        root.queueTasks.push(taskObj)
        root.queuedCount++
        root.batchTotal++
        if (root.completionDirectory.length === 0 && directory.length > 0)
            root.completionDirectory = directory
        return true
    }

    function startDownload(entry) {
        var added = root.enqueueDownload(entry, false)
        if (added) {
            root.refreshQueueTasks()
            if (root.autoSwitchToQueue)
                root.activeTab = "queue"
            root.scheduleQueue()
        }
    }

    function pauseTask(uid) {
        var idx = root.findTaskIndexByUid(uid)
        if (idx < 0) return
        var task = root.queueTasks[idx]
        if (task.status === "completed" || task.status === "failed" || task.status === "paused")
            return
        task.userPaused = true
        var wasActive = (task.status === "running" || task.status === "submitting")
        task.status = "paused"
        if (wasActive && task.taskId && String(task.taskId).length > 0)
            root.spPlugin.controlDownload("pause", String(task.taskId), false)
        root.refreshQueueTasks()
        if (wasActive && !root.globalPaused)
            root.scheduleQueue()
    }

    function resumeTask(uid) {
        var idx = root.findTaskIndexByUid(uid)
        if (idx < 0) return
        var task = root.queueTasks[idx]
        if (task.status !== "paused")
            return
        task.userPaused = false
        root.globalPaused = false
        if (root.activeDownloadCount() < root.maxConcurrentDownloads) {
            if (task.taskId && String(task.taskId).length > 0) {
                task.status = "running"
                root.spPlugin.controlDownload("resume", String(task.taskId), false)
            } else {
                root.submitTaskToHost(task)
            }
        } else {
            task.status = "queued"
        }
        root.refreshQueueTasks()
        root.scheduleQueue()
    }

    function retryTask(uid) {
        var idx = root.findTaskIndexByUid(uid)
        if (idx < 0) return
        var task = root.queueTasks[idx]
        if (task.status !== "failed")
            return
        task.retries = 0
        task.errorText = ""
        task.userPaused = false
        task.needsRetry = (task.taskId && String(task.taskId).length > 0)
        task.status = "queued"
        root.failedCount = Math.max(0, root.failedCount - 1)
        root.queuedCount++
        root.globalPaused = false
        root.refreshQueueTasks()
        root.scheduleQueue()
    }

    function prioritizeTask(uid) {
        var idx = root.findTaskIndexByUid(uid)
        if (idx < 0) return
        var task = root.queueTasks[idx]
        if (task.status !== "queued" && task.status !== "paused")
            return
        root.queueTasks.splice(idx, 1)
        var insertAt = 0
        while (insertAt < root.queueTasks.length) {
            var st = root.queueTasks[insertAt].status
            if (st === "running" || st === "submitting")
                insertAt++
            else
                break
        }
        root.queueTasks.splice(insertAt, 0, task)
        root.refreshQueueTasks()
        root.spPlugin.showToast("已优先排队：" + String(task.name), "normal", "gdrive-prioritize")
    }

    function removeTask(uid, removeFile) {
        var idx = root.findTaskIndexByUid(uid)
        if (idx < 0) return
        var task = root.queueTasks[idx]
        if (task.taskId && String(task.taskId).length > 0
                && (task.status === "running" || task.status === "paused" || task.status === "completed" || task.status === "failed")) {
            root.spPlugin.controlDownload("remove", String(task.taskId), Boolean(removeFile))
        }
        if (task.requestId) delete root.queueByRequest[String(task.requestId)]
        if (task.taskId) delete root.queueByTask[String(task.taskId)]
        if (task.status === "queued" || task.status === "submitting" || task.status === "running" || task.status === "paused") {
            root.queuedCount = Math.max(0, root.queuedCount - 1)
            root.batchTotal = Math.max(0, root.batchTotal - 1)
        }
        root.queueTasks.splice(idx, 1)
        root.refreshQueueTasks()
        root.scheduleQueue()
    }

    function pauseAllTasks() {
        root.globalPaused = true
        for (var i = 0; i < root.queueTasks.length; i++) {
            var task = root.queueTasks[i]
            if (!task) continue
            if (task.status === "running" || task.status === "submitting") {
                task.userPaused = true
                task.status = "paused"
                if (task.taskId && String(task.taskId).length > 0)
                    root.spPlugin.controlDownload("pause", String(task.taskId), false)
            }
        }
        root.refreshQueueTasks()
        root.spPlugin.showToast("已全部暂停下载", "normal", "gdrive-pause-all")
    }

    function resumeAllTasks() {
        root.globalPaused = false
        for (var i = 0; i < root.queueTasks.length; i++) {
            var task = root.queueTasks[i]
            if (!task) continue
            if (task.status === "paused") {
                task.userPaused = false
                task.status = "queued"
            }
        }
        root.refreshQueueTasks()
        root.scheduleQueue()
        root.spPlugin.showToast("已恢复队列下载", "normal", "gdrive-resume-all")
    }

    function retryAllFailedTasks() {
        var count = 0
        for (var i = 0; i < root.queueTasks.length; i++) {
            var task = root.queueTasks[i]
            if (task && task.status === "failed") {
                task.retries = 0
                task.errorText = ""
                task.userPaused = false
                task.needsRetry = (task.taskId && String(task.taskId).length > 0)
                task.status = "queued"
                root.failedCount = Math.max(0, root.failedCount - 1)
                root.queuedCount++
                count++
            }
        }
        if (count > 0) {
            root.globalPaused = false
            root.refreshQueueTasks()
            root.scheduleQueue()
            root.spPlugin.showToast("已重试 " + count + " 个失败任务", "normal", "gdrive-retry-all")
        }
    }

    function clearCompletedTasks() {
        var next = []
        for (var i = 0; i < root.queueTasks.length; i++) {
            var task = root.queueTasks[i]
            if (!task) continue
            if (task.status === "completed") {
                if (task.requestId) delete root.queueByRequest[String(task.requestId)]
                if (task.taskId) delete root.queueByTask[String(task.taskId)]
                continue
            }
            next.push(task)
        }
        root.queueTasks = next
    }

    function clearAllTasks() {
        for (var i = 0; i < root.queueTasks.length; i++) {
            var task = root.queueTasks[i]
            if (task && task.taskId && String(task.taskId).length > 0
                    && (task.status === "running" || task.status === "paused")) {
                root.spPlugin.controlDownload("remove", String(task.taskId), false)
            }
        }
        root.queueByRequest = ({})
        root.queueByTask = ({})
        root.queueTasks = []
        root.globalPaused = false
        root.resetBatch()
    }

    function setMaxConcurrent(value) {
        var v = Math.max(1, Math.min(20, Number(value) || 3))
        root.maxConcurrentDownloads = v
        root.spPlugin.set("maxConcurrentDownloads", v)
        root.scheduleQueue()
    }

    function setAutoSwitchToQueue(enabled) {
        root.autoSwitchToQueue = Boolean(enabled)
        root.spPlugin.set("autoSwitchToQueue", root.autoSwitchToQueue)
    }

    function setStorageMode(mode) {
        var m = (mode === "parent" || mode === "current") ? mode : "original"
        root.storageMode = m
        root.spPlugin.set("storageMode", m)
        if (storageBox)
            storageBox.currentIndex = (m === "parent") ? 1 : (m === "current") ? 2 : 0
    }

    function setDepthMode(mode) {
        var d = (mode === "current") ? "current" : "tree"
        root.depthMode = d
        root.spPlugin.set("depthMode", d)
        if (depthBox)
            depthBox.currentIndex = (d === "current") ? 1 : 0
        if (root.pathStack.length > 0 && root.depthMode === "tree" && !root.treeCacheComplete) {
            var currentPath = root.pathStack.slice()
            var rootPath = [currentPath[0]]
            root.loadFolder(root.folderUrl(rootPath[0].id), rootPath, false, true, currentPath)
        }
    }

    function setRoute(r) {
        root.chooseRoute(r === "front" ? "front" : "second")
    }

    function clearDirectory() {
        root.saveDirectory = ""
        root.spPlugin.set("saveDirectory", "")
        root.spPlugin.showToast("已恢复默认保存目录（SP 临时目录）", "normal", "gdrive-dir-reset")
    }

    function resetDefaultSettings() {
        root.setMaxConcurrent(3)
        root.setAutoRetry(true)
        root.setAutoSwitchToQueue(true)
        root.setStorageMode("original")
        root.setDepthMode("tree")
        root.setRoute("second")
        root.spPlugin.showToast("已恢复默认设置", "success", "gdrive-settings-reset")
    }

    function setAutoRetry(enabled) {
        root.autoRetry = Boolean(enabled)
        root.spPlugin.set("autoRetry", root.autoRetry)
    }

    function loadSavedLinks() {
        var rawGroups = root.spPlugin.get("savedGroupsJson", "")
        if (!rawGroups || (typeof rawGroups === "string" && rawGroups.trim().length === 0))
            rawGroups = root.spPlugin.get("savedGroups", [])
        if (typeof rawGroups === "string") {
            try { rawGroups = JSON.parse(rawGroups) } catch (e) { rawGroups = [] }
        }
        var groups = []
        if (rawGroups && typeof rawGroups.length === "number") {
            for (var g = 0; g < rawGroups.length; g++) {
                var gn = String(rawGroups[g] || "").trim()
                if (gn.length > 0 && gn !== "默认分组" && gn !== "全部" && groups.indexOf(gn) < 0)
                    groups.push(gn)
            }
        }

        var raw = root.spPlugin.get("savedLinksJson", "")
        if (!raw || (typeof raw === "string" && raw.trim().length === 0))
            raw = root.spPlugin.get("savedLinks", [])
        if (typeof raw === "string") {
            try { raw = JSON.parse(raw) } catch (e) { raw = [] }
        }
        if (!raw || typeof raw.length !== "number")
            raw = []
        var clean = []
        for (var i = 0; i < raw.length; i++) {
            var item = raw[i]
            if (item && item.url) {
                var grp = String(item.group || "").trim()
                if (grp === "默认分组" || grp === "全部")
                    grp = ""
                if (grp.length > 0 && groups.indexOf(grp) < 0)
                    groups.push(grp)
                clean.push({
                    "id": String(item.id || ("p-" + i + "-" + Date.now())),
                    "name": String(item.name || "未命名链接"),
                    "url": String(item.url),
                    "group": grp,
                    "updatedAt": Number(item.updatedAt || Date.now())
                })
            }
        }
        root.presetGroups = groups
        root.savedLinks = clean
    }

    function persistPresetGroups(groups) {
        var clean = []
        if (groups && typeof groups.length === "number") {
            for (var i = 0; i < groups.length; i++) {
                var g = String(groups[i] || "").trim()
                if (g.length > 0 && g !== "默认分组" && g !== "全部" && clean.indexOf(g) < 0)
                    clean.push(g)
            }
        }
        root.presetGroups = clean
        var ok = root.spPlugin.set("savedGroupsJson", JSON.stringify(clean))
        if (!ok)
            root.spPlugin.log("保存预设文件夹失败：spPlugin.set(savedGroupsJson) 返回 false")
        return ok
    }

    function persistSavedLinks(list) {
        var clean = []
        for (var i = 0; i < list.length; i++) {
            var item = list[i]
            if (item && item.url) {
                var grp = String(item.group || "").trim()
                if (grp === "默认分组" || grp === "全部")
                    grp = ""
                clean.push({
                    "id": String(item.id || ("p-" + i + "-" + Date.now())),
                    "name": String(item.name || "未命名链接"),
                    "url": String(item.url),
                    "group": grp,
                    "updatedAt": Number(item.updatedAt || Date.now())
                })
            }
        }
        root.savedLinks = clean
        var payload = JSON.stringify(clean)
        var okJson = root.spPlugin.set("savedLinksJson", payload)
        var okLegacy = root.spPlugin.set("savedLinks", payload)
        if (!okJson)
            root.spPlugin.log("保存预设失败：spPlugin.set(savedLinksJson) 返回 false")
        if (!okLegacy)
            root.spPlugin.log("保存预设兼容数据失败：spPlugin.set(savedLinks) 返回 false")
        return okJson
    }

    function createPresetGroup(groupName) {
        var name = String(groupName || "").trim()
        if (!name || name === "全部" || name === "默认分组") {
            root.spPlugin.showToast("请输入有效的文件夹名称", "warning", "gdrive-group-invalid")
            return
        }
        if (root.presetGroups.indexOf(name) >= 0) {
            root.spPlugin.showToast("文件夹已存在：" + name, "warning", "gdrive-group-dup")
            return
        }
        var next = root.presetGroups.slice()
        next.unshift(name)
        if (!root.persistPresetGroups(next)) {
            root.spPlugin.showToast("文件夹已创建，但保存失败，请检查 SP 日志", "error", "gdrive-group-save-failed")
            return
        }
        root.spPlugin.showToast("已新建文件夹：" + name, "success", "gdrive-group-saved")
    }

    function reorderPresetGroup(groupName, direction) {
        var name = String(groupName || "")
        var groups = root.presetGroups.slice()
        var index = groups.indexOf(name)
        if (index < 0)
            return
        var target = direction === "top" ? 0
                : direction === "up" ? Math.max(0, index - 1)
                                     : Math.min(groups.length - 1, index + 1)
        if (target === index)
            return
        var moved = groups.splice(index, 1)[0]
        groups.splice(target, 0, moved)
        if (!root.persistPresetGroups(groups))
            root.spPlugin.showToast("文件夹顺序保存失败，请检查 SP 日志", "error", "gdrive-group-order-failed")
    }

    function renamePresetGroup(oldName, newName) {
        var oldVal = String(oldName || "").trim()
        var newVal = String(newName || "").trim()
        if (!oldVal || oldVal === "默认分组" || oldVal === "全部")
            return
        if (!newVal || newVal === "全部" || newVal === "默认分组") {
            root.spPlugin.showToast("请输入有效的文件夹名称", "warning", "gdrive-group-invalid")
            return
        }
        if (oldVal !== newVal && root.presetGroups.indexOf(newVal) >= 0) {
            root.spPlugin.showToast("文件夹已存在：" + newVal, "warning", "gdrive-group-dup")
            return
        }
        var groups = root.presetGroups.map(function(g) { return g === oldVal ? newVal : g })
        var groupsSaved = root.persistPresetGroups(groups)
        var links = root.savedLinks.map(function(item) {
            if (item && item.group === oldVal) {
                var copy = Object.assign({}, item)
                copy.group = newVal
                return copy
            }
            return item
        })
        var linksSaved = root.persistSavedLinks(links)
        if (!groupsSaved || !linksSaved) {
            root.spPlugin.showToast("文件夹已重命名，但配置保存失败，请检查 SP 日志",
                                    "error", "gdrive-group-rename-save-failed")
            return
        }
        root.spPlugin.showToast("已重命名文件夹：" + newVal, "success", "gdrive-group-saved")
    }

    function deletePresetGroup(groupName) {
        var target = String(groupName || "").trim()
        if (!target || target === "默认分组" || target === "全部")
            return
        var groups = root.presetGroups.filter(function(g) { return g !== target })
        var groupsSaved = root.persistPresetGroups(groups)
        var links = root.savedLinks.map(function(item) {
            if (item && item.group === target) {
                var copy = Object.assign({}, item)
                copy.group = ""
                return copy
            }
            return item
        })
        var linksSaved = root.persistSavedLinks(links)
        if (!groupsSaved || !linksSaved) {
            root.spPlugin.showToast("文件夹已删除，但配置保存失败，请检查 SP 日志",
                                    "error", "gdrive-group-delete-save-failed")
            return
        }
        root.spPlugin.showToast("已删除文件夹，原有预设已移至根目录", "normal", "gdrive-group-deleted")
    }

    function movePresetToGroup(presetId, targetGroup) {
        var grp = String(targetGroup || "").trim()
        if (grp === "默认分组" || grp === "全部")
            grp = ""
        var links = root.savedLinks.slice()
        for (var i = 0; i < links.length; i++) {
            if (links[i] && String(links[i].id) === String(presetId)) {
                var copy = Object.assign({}, links[i])
                copy.group = grp
                copy.updatedAt = Date.now()
                links[i] = copy
                if (!root.persistSavedLinks(links)) {
                    root.spPlugin.showToast("预设已移动，但保存失败，请检查 SP 日志",
                                            "error", "gdrive-preset-move-save-failed")
                    return
                }
                root.spPlugin.showToast(grp.length > 0 ? ("已移动到文件夹：" + grp) : "已移至根目录",
                                        "normal", "gdrive-preset-moved")
                return
            }
        }
    }

    function movePresetsToGroup(presetIds, targetGroup) {
        var ids = presetIds || []
        var grp = String(targetGroup || "").trim()
        if (grp === "默认分组" || grp === "全部")
            grp = ""
        if (grp.length > 0 && root.presetGroups.indexOf(grp) < 0) {
            root.spPlugin.showToast("目标文件夹不存在：" + grp, "warning", "gdrive-preset-move-invalid")
            return
        }
        var selected = ({})
        for (var i = 0; i < ids.length; i++)
            selected[String(ids[i])] = true
        var moved = 0
        var links = root.savedLinks.map(function(item) {
            if (!item || !selected[String(item.id)] || String(item.group || "") === grp)
                return item
            var copy = Object.assign({}, item)
            copy.group = grp
            copy.updatedAt = Date.now()
            moved++
            return copy
        })
        if (moved <= 0) {
            root.spPlugin.showToast("所选预设已在目标位置", "normal", "gdrive-preset-moved")
            return
        }
        if (!root.persistSavedLinks(links)) {
            root.spPlugin.showToast("所选预设已移动，但保存失败，请检查 SP 日志",
                                    "error", "gdrive-preset-move-save-failed")
            return
        }
        root.spPlugin.showToast("已移动 " + moved + " 条预设" +
                                (grp.length > 0 ? "到文件夹：" + grp : "到根目录"),
                                "success", "gdrive-preset-moved")
    }

    function deletePresets(presetIds) {
        var ids = presetIds || []
        var selected = ({})
        for (var i = 0; i < ids.length; i++)
            selected[String(ids[i])] = true
        var next = root.savedLinks.filter(function(item) {
            return item && !selected[String(item.id)]
        })
        var removed = root.savedLinks.length - next.length
        if (removed <= 0)
            return
        if (!root.persistSavedLinks(next)) {
            root.spPlugin.showToast("删除预设失败，请检查 SP 日志",
                                    "error", "gdrive-preset-delete-save-failed")
            return
        }
        root.spPlugin.showToast("已删除 " + removed + " 条预设", "normal", "gdrive-preset-deleted")
    }

    function emptyFolderPresets(folderName) {
        var target = String(folderName || "").trim()
        if (!target)
            return
        var ids = []
        for (var i = 0; i < root.savedLinks.length; i++) {
            var item = root.savedLinks[i]
            if (item && String(item.group || "") === target)
                ids.push(String(item.id))
        }
        if (ids.length === 0) {
            root.spPlugin.showToast("该文件夹内暂无预设", "normal", "gdrive-preset-moved")
            return
        }
        root.movePresetsToGroup(ids, "")
    }

    function requestPresetImport() {
        root.presetImportPickerId = root.spPlugin.chooseFiles(
                    "导入预设", "", "JSON 文件 (*.json)")
        if (!root.presetImportPickerId)
            root.spPlugin.showToast("无法打开预设文件选择器", "error", "gdrive-preset-import-picker")
    }

    function requestPresetExport() {
        root.presetExportPickerId = root.spPlugin.chooseDirectory("选择预设导出位置", "")
        if (!root.presetExportPickerId)
            root.spPlugin.showToast("无法打开预设导出目录选择器", "error", "gdrive-preset-export-picker")
    }

    function startPresetIo(method, params) {
        if (root.presetIoRequestId.length > 0) {
            root.spPlugin.showToast("预设导入或导出正在进行，请稍候", "warning", "gdrive-preset-io-busy")
            return
        }
        root.presetIoMethod = method
        root.presetIoRequestId = root.spPlugin.call(method, params, 60000)
        if (!root.presetIoRequestId) {
            root.presetIoMethod = ""
            root.spPlugin.showToast("无法启动预设" + (method === "export_presets" ? "导出" : "导入"),
                                    "error", "gdrive-preset-io-start")
        }
    }

    function mergeImportedPresets(result) {
        var incomingGroups = result && Array.isArray(result.groups) ? result.groups : []
        var incomingPresets = result && Array.isArray(result.presets) ? result.presets : []
        var groups = root.presetGroups.slice()
        var groupSet = Object.create(null)
        for (var i = 0; i < groups.length; i++)
            groupSet[String(groups[i])] = true
        var addedGroups = 0
        for (var g = 0; g < incomingGroups.length; g++) {
            var groupName = String(incomingGroups[g] || "").trim()
            if (!groupName || groupName === "全部" || groupName === "默认分组" || groupSet[groupName])
                continue
            groups.push(groupName)
            groupSet[groupName] = true
            addedGroups++
        }

        var links = root.savedLinks.slice()
        var urls = Object.create(null)
        for (var j = 0; j < links.length; j++)
            if (links[j] && links[j].url)
                urls[String(links[j].url)] = true
        var addedPresets = 0
        var skippedPresets = 0
        for (var p = 0; p < incomingPresets.length; p++) {
            var source = incomingPresets[p]
            var url = String((source && source.url) || "").trim()
            if (!url || url.length > 4096 || urls[url]) {
                skippedPresets++
                continue
            }
            var group = String((source && source.group) || "").trim()
            if (!groupSet[group])
                group = ""
            var now = Date.now()
            links.push({
                "id": "p-import-" + now + "-" + p + "-" + Math.floor(Math.random() * 1000000),
                "name": String((source && source.name) || "未命名链接").trim().slice(0, 512) || "未命名链接",
                "url": url,
                "group": group,
                "updatedAt": now
            })
            urls[url] = true
            addedPresets++
        }
        var groupsSaved = addedGroups === 0 || root.persistPresetGroups(groups)
        var presetsSaved = addedPresets === 0 || root.persistSavedLinks(links)
        if (!groupsSaved || !presetsSaved) {
            root.spPlugin.showToast("预设已合并到当前页面，但配置保存失败，请检查 SP 日志",
                                    "error", "gdrive-preset-import-save-failed")
            return
        }
        root.spPlugin.showToast("导入完成：新增 " + addedGroups + " 个文件夹、"
                                + addedPresets + " 条预设；重复或无效链接跳过 "
                                + skippedPresets + " 条",
                                "success", "gdrive-preset-import-done")
    }

    function defaultPresetName(url) {
        if (root.pathStack && root.pathStack.length > 0) {
            var top = root.pathStack[root.pathStack.length - 1]
            if (top && top.name && String(top.name).length > 0)
                return String(top.name)
        }
        if (root.driveRows && root.driveRows.length === 1 && root.driveRows[0] && root.driveRows[0].name)
            return String(root.driveRows[0].name)
        return "谷歌网盘链接"
    }

    function bookmarkCurrentLink() {
        var url = String(linkField.text || "").trim()
        root.activeTab = "presets"
        if (!url) {
            presetPanel.openNewEditor("", "", "")
            root.spPlugin.showToast("请填写预设名称和网盘链接", "normal", "gdrive-preset-empty")
            return
        }
        for (var i = 0; i < root.savedLinks.length; i++) {
            if (String(root.savedLinks[i].url) === url) {
                presetPanel.openEditEditor(root.savedLinks[i], false)
                root.spPlugin.showToast("该链接已存在，可直接修改名称", "normal", "gdrive-preset-exists")
                return
            }
        }
        presetPanel.openNewEditor(root.defaultPresetName(url), url, "")
    }

    function savePreset(id, name, url, group) {
        var list = root.savedLinks.slice()
        var now = Date.now()
        var grp = String(group || "").trim()
        if (grp === "默认分组" || grp === "全部" || root.presetGroups.indexOf(grp) < 0)
            grp = ""
        if (id && id.length > 0) {
            for (var i = 0; i < list.length; i++) {
                if (String(list[i].id) === id) {
                    list[i] = {
                        "id": id,
                        "name": String(name || "未命名链接"),
                        "url": String(url),
                        "group": grp,
                        "updatedAt": now
                    }
                    root.persistSavedLinks(list)
                    root.spPlugin.showToast("已更新预设：" + list[i].name, "success", "gdrive-preset-saved")
                    return
                }
            }
        }
        list.unshift({
            "id": "p-" + now + "-" + Math.floor(Math.random() * 1000),
            "name": String(name || "未命名链接"),
            "url": String(url),
            "group": grp,
            "updatedAt": now
        })
        root.persistSavedLinks(list)
        root.spPlugin.showToast("已收藏预设：" + String(name), "success", "gdrive-preset-saved")
    }

    function deletePreset(id) {
        var next = root.savedLinks.filter(function(item) {
            return item && String(item.id) !== String(id)
        })
        root.persistSavedLinks(next)
        root.spPlugin.showToast("已删除预设", "normal", "gdrive-preset-deleted")
    }

    function pinPreset(id) {
        var list = root.savedLinks.slice()
        for (var i = 0; i < list.length; i++) {
            if (list[i] && String(list[i].id) === String(id)) {
                var item = list.splice(i, 1)[0]
                list.unshift(item)
                root.persistSavedLinks(list)
                root.spPlugin.showToast("已置顶：" + String(item.name), "normal", "gdrive-preset-pinned")
                return
            }
        }
    }

    function usePreset(url, autoParse) {
        linkField.text = String(url || "")
        root.activeTab = "list"
        if (autoParse)
            root.parseLink()
    }

    function collectFolderFiles(folderRow) {
        var files = []
        var unresolved = 0
        var seenFolders = ({})
        var seenFiles = ({})
        var stack = []
        var seedId = root.folderIdFor(folderRow)
        if (seedId)
            seenFolders[seedId] = true
        var seed = null
        if (folderRow.children !== undefined && folderRow.children !== null)
            seed = folderRow.children
        if (!seed && root.folderCache[seedId])
            seed = root.folderCache[seedId].items
        if (seed && seed.length === 0 && folderRow._loaded !== true)
            seed = null
        if (!seed) {
            root.spPlugin.log("勾选文件夹下载：无已解析子项 → " + String(folderRow.name || seedId))
            return {"files": [], "unresolved": 1}
        }
        stack.push(seed)
        while (stack.length > 0) {
            var items = stack.pop()
            for (var i = 0; i < items.length; i++) {
                var item = items[i]
                if (String(item.type || "") === "file") {
                    if (!item.downloadUrl || String(item.downloadUrl).length === 0)
                        continue
                    var fileId = String(item.id || "")
                    if (fileId && seenFiles[fileId])
                        continue
                    if (fileId)
                        seenFiles[fileId] = true
                    files.push(item)
                } else if (root.isFolderRow(item)) {
                    var folderId = String(item.id || item.folderId || "")
                    if (folderId && seenFolders[folderId])
                        continue
                    if (folderId)
                        seenFolders[folderId] = true
                    if (item._reused)
                        continue
                    var children = null
                    if (item.children !== undefined && item.children !== null)
                        children = item.children
                    if (!children && root.folderCache[folderId])
                        children = root.folderCache[folderId].items
                    if (!children || (children.length === 0 && item._loaded !== true)) {
                        unresolved++
                    } else {
                        stack.push(children)
                    }
                }
            }
        }
        root.spPlugin.log("勾选文件夹下载 展开=" + String(folderRow.name || seedId)
                          + " id=" + seedId + " 文件数=" + files.length
                          + (unresolved > 0 ? " 未解析子目录=" + unresolved : ""))
        return {"files": files, "unresolved": unresolved}
    }

    function downloadSelected() {
        var selected = table.selectedItems()
        if ((!selected || selected.length === 0) && table.currentItem && table.currentItem.type === "file")
            selected = [table.currentItem]
        if (!selected || selected.length === 0) {
            root.spPlugin.showToast("请先勾选要下载的文件或文件夹", "warning", "gdrive-no-selection")
            return
        }
        var targets = []
        var unresolved = 0
        for (var i = 0; i < selected.length; i++) {
            var row = selected[i]
            if (root.isFolderRow(row)) {
                var expanded = root.collectFolderFiles(row)
                targets = targets.concat(expanded.files)
                unresolved += expanded.unresolved
            } else if (row && row.downloadUrl && String(row.downloadUrl).length > 0) {
                targets.push(row)
            }
        }
        if (targets.length === 0) {
            root.spPlugin.showToast(unresolved > 0
                ? "所选文件夹尚未解析，请先在“全部解析”模式解析后再下载"
                : "请先选中要下载的文件",
                "warning", "gdrive-no-selection")
            return
        }
        root.spPlugin.log("开始下载选中项：文件 " + targets.length + " 个"
                          + (unresolved > 0 ? "；未解析子目录 " + unresolved + " 个" : ""))
        if (root.batchFinished())
            root.resetBatch()
        var addedCount = 0
        for (var j = 0; j < targets.length; j++) {
            if (root.enqueueDownload(targets[j], true))
                addedCount++
        }
        root.refreshQueueTasks()
        if (root.autoSwitchToQueue)
            root.activeTab = "queue"
        root.scheduleQueue()
        var message = addedCount > 0
            ? ("已加入下载队列 " + addedCount + " 个任务"
               + (addedCount < targets.length ? "（跳过 " + (targets.length - addedCount) + " 个重复项）" : ""))
            : "所选文件均已在下载队列中"
        if (unresolved > 0)
            message += "；另有 " + unresolved + " 个子目录未解析，需先进入解析"
        root.spPlugin.showToast(message, unresolved > 0 ? "warning" : (addedCount > 0 ? "success" : "normal"),
                                "gdrive-download-queued")
    }

    function contextActions(row, selectedRows) {
        var actions = []
        if (row && row.type === "folder")
            actions.push({"text": "打开", "action": "open"})
        if (selectedRows && selectedRows.some(function(item) {
                return item && (item.type === "file" || item.type === "folder")
            }))
            actions.push({"text": "下载选中项", "action": "download-selected"})
        if (root.pathStack.length > 0 && selectedRows && selectedRows.some(function(item) {
                return item && item.type === "file"
            })) {
            var missing = selectedRows.filter(function(item) {
                return item && item.type === "file" && !root.hasKnownSize(item)
            }).length
            actions.push({"text": "解析大小（" + missing + " 个）", "action": "probe-sizes"})
        }
        actions.push({"separator": true})
        if (root.pathStack.length > 0)
            actions.push({"text": "回到根目录", "action": "go-root"})
        actions.push({"text": "刷新当前链接", "action": "refresh"})
        return actions
    }

    function handleContextAction(action, row) {
        var current = row || root.contextRowData
        root.spPlugin.log("上下文动作 action=" + String(action || "") + " 类型=" + String((current && current.type) || ""))
        if (action === "open") {
            root.openFolder(current)
        } else if (action === "download-selected") {
            root.downloadSelected()
        } else if (action === "probe-sizes") {
            root.requestSelectedSizes()
        } else if (action === "refresh") {
            root.refreshCurrent()
        } else if (action === "go-root") {
            root.goToRoot()
        }
    }

    Connections {
        target: root.spPlugin

        function onBackendProgress(requestId, method, progress) {
            if (requestId !== root.requestId)
                return
            if (progress && progress.message)
                root.setActivity(String(progress.message));
            if (root.treeParsing && progress) {
                root.treeProgress = Math.max(0, Math.min(1, Number(progress.value || 0)))
                var details = progress.details || ({})
                if (details.completedFolders !== undefined)
                    root.parsedFolders = Number(details.completedFolders)
                if (details.discoveredFolders !== undefined)
                    root.discoveredFolders = Number(details.discoveredFolders)
            }
        }

        function onBackendFinished(requestId, method, response) {
            if (requestId === root.presetIoRequestId) {
                var ioMethod = root.presetIoMethod
                root.presetIoRequestId = ""
                root.presetIoMethod = ""
                if (!response.ok) {
                    root.spPlugin.showToast(String(response.error || "预设文件操作失败"),
                                            "error", "gdrive-preset-io-failed")
                    return
                }
                var ioResult = response.result || ({})
                if (ioMethod === "export_presets") {
                    root.spPlugin.showToast("预设已导出到：" + String(ioResult.path || ""),
                                            "success", "gdrive-preset-export-done")
                } else if (ioMethod === "import_presets") {
                    root.mergeImportedPresets(ioResult)
                }
                return
            }
            if (requestId === root.sizeRequestId) {
                var sizedFolderId = root.sizeFolderId
                root.sizeRequestId = ""
                var sizeResult = response.result || ({})
                if (!response.ok || String(sizeResult.folderId || "") !== sizedFolderId) {
                    root.spPlugin.showToast("文件大小解析失败，已停止后续请求", "error", "gdrive-size-failed")
                    root.cancelSizeRequest()
                    return
                }
                var snapshot = root.folderCache[sizedFolderId]
                if (snapshot) {
                    var sizes = sizeResult.sizes || ({})
                    var items = snapshot.items.map(function(item) {
                        var bytes = Number(sizes[String(item.id || "")] || 0)
                        if (!(bytes > 0))
                            return item
                        var copy = Object.assign({}, item)
                        copy.sizeBytes = bytes
                        copy.size = root.formatBytes(bytes)
                        return copy
                    })
                    root.rememberFolder(sizedFolderId, snapshot.name, items)
                }
                root.sizeCompleted += root.sizeBatchIds.length
                root.sizeResolved += Number(sizeResult.resolvedCount || 0)
                root.sizeBatchIds = []
                var currentId = root.pathStack.length > 0
                        ? String(root.pathStack[root.pathStack.length - 1].id || "") : ""
                if (currentId === sizedFolderId && root.folderCache[currentId]) {
                    var selectionState = table.selectionSnapshot()
                    root.showFolderSnapshot(currentId, root.pathStack)
                    table.restoreSelection(selectionState)
                }
                if (root.sizeQueueIds.length > 0)
                    root.startNextSizeBatch()
                else {
                    var complete = root.sizeResolved === root.sizeTotal
                    root.spPlugin.showToast(
                        "文件大小已获取 " + root.sizeResolved + "/" + root.sizeTotal + " 个",
                        complete ? "success" : "warning", "gdrive-size-complete")
                    root.cancelSizeRequest()
                }
                return
            }
            if (requestId !== root.requestId)
                return
            root.requestId = ""
            root.treeParsing = false
            if (!response.ok) {
                root.setActivity(root.pendingRefresh ? "刷新失败，保留已有目录" : "解析失败");
                root.spPlugin.showToast(String(response.error || "解析失败"), "error", "gdrive-resolve-fail")
                root.pendingFolderId = ""
                root.pendingPathStack = []
                root.pendingRestorePath = []
                root.pendingRefresh = false
                return
            }
            var result = response.result || {}
            if (method === "probe_link") {
                var kind = String(result.kind || "")
                var resolvedUrl = String(result.finalUrl || "")
                if (kind === "folder") {
                    var probedId = String(result.id || "")
                    if (probedId) {
                        root.loadFolder(resolvedUrl || root.folderUrl(probedId),
                                        [{"id": probedId, "name": ""}], false,
                                        root.depthMode === "tree")
                        return
                    }
                } else if (kind === "file") {
                    root.loadFileUrl(resolvedUrl || "https://drive.google.com/open?id=" + String(result.id || ""))
                    return
                }
                root.driveRows = []
                root.setActivity("无法识别该链接是文件还是文件夹");
                root.spPlugin.showToast("无法识别该链接类型，请确认分享链接有效", "warning", "gdrive-kind-unknown")
                return
            }
            if (method === "list_folder" || method === "list_folder_tree") {
                var folderId = String(result.folderId || root.pendingFolderId || "")
                var path = root.pendingPathStack.slice()
                var folderName = String(result.folderName ||
                                        (path.length > 0 ? path[path.length - 1].name : "") || "")
                if (root.pendingRefresh)
                    root.invalidateCacheBranch(folderId)
                if (method === "list_folder_tree") {
                    root.rememberTree(folderId, folderName, result.tree || [])
                    if (path.length === 1) {
                        root.treeCacheComplete = result.truncated !== true
                        root.treeCacheTruncated = result.truncated === true
                    } else if (result.truncated === true) {
                        root.treeCacheComplete = false
                        root.treeCacheTruncated = true
                    }
                    if (result.truncated === true)
                        root.spPlugin.showToast("目录过大或部分子目录读取失败；未缓存的目录首次进入仍需解析",
                                                "warning", "gdrive-tree-incomplete")
                } else {
                    root.rememberFolder(folderId, folderName, result.items || [])
                }
                var restorePath = root.pendingRestorePath
                var restoreId = restorePath.length > 0
                                ? String(restorePath[restorePath.length - 1].id || "") : ""
                if (!restoreId || !root.showFolderSnapshot(restoreId, restorePath))
                    root.showFolderSnapshot(folderId, path)
                root.pendingFolderId = ""
                root.pendingPathStack = []
                root.pendingRestorePath = []
                root.pendingRefresh = false
                return
            }
            var singleUrl = String(result.url || "")
            var singleItem = null
            if (singleUrl && singleUrl.length > 0) {
                singleItem = {
                    "id": "file-0",
                    "name": String(result.fileName || "文件"),
                    "size": "",
                    "type": "file",
                    "downloadUrl": singleUrl,
                    "path": "",
                    "checked": false
                }
                root.driveRows = [singleItem]
                root.totalSizeText = root.formatBytes(Number(result.totalSize || 0))
                root.setActivity("单文件解析完成；单击选中，点\"开始下载\"下载");
            } else {
                root.driveRows = []
                root.totalSizeText = ""
                root.setActivity("未解析到内容");
            }
        }

        function onDirectorySelected(requestId, path, completed) {
            if (requestId === root.presetExportPickerId) {
                root.presetExportPickerId = ""
                if (completed && path.length > 0) {
                    root.startPresetIo("export_presets", {
                        "directory": path,
                        "groups": root.presetGroups,
                        "presets": root.savedLinks
                    })
                }
                return
            }
            if (completed && path.length > 0) {
                root.saveDirectory = path
                root.spPlugin.set("saveDirectory", path)
            }
        }

        function onFilesSelected(requestId, paths, completed) {
            if (requestId !== root.presetImportPickerId)
                return
            root.presetImportPickerId = ""
            if (!completed || !paths || paths.length === 0)
                return
            root.startPresetIo("import_presets", {"path": String(paths[0])})
        }

        function onDownloadStarted(requestId, response) {
            var info = root.queueByRequest[String(requestId)]
            if (!info) {
                info = {
                    "uid": "q-" + (++root.queueSeq),
                    "key": "",
                    "name": "下载任务",
                    "url": "",
                    "directory": "",
                    "requestId": String(requestId),
                    "taskId": "",
                    "status": "submitting",
                    "receivedBytes": 0,
                    "totalBytes": 0,
                    "progress": 0,
                    "retries": 0,
                    "errorText": "",
                    "userPaused": false,
                    "needsRetry": false
                }
                root.queueByRequest[String(requestId)] = info
                root.queueTasks.push(info)
            }
            var taskId = ""
            if (response) {
                var nested = response.result || response.task || ({})
                taskId = String(response.taskId || response.task_id || response.id
                                || nested.taskId || nested.task_id || nested.id || "")
            }
            info.taskId = taskId
            root.spPlugin.log("下载已创建 req=" + String(requestId)
                              + " ok=" + String(response ? response.ok : "null")
                              + " taskId=" + taskId)
            if (response && response.ok === false) {
                if (info.status !== "failed" && info.status !== "completed")
                    root.recordFailure(info.name)
                info.status = "failed"
                info.errorText = String(response.error || "任务创建失败")
                root.refreshQueueTasks()
                root.spPlugin.showToast("任务创建失败：" + String(info.name), "error", "gdrive-queue-fail")
                root.updateBanner()
                root.scheduleQueue()
                return
            }
            if (taskId.length > 0) {
                root.queueByTask[String(taskId)] = info
            }
            if (info.userPaused || root.globalPaused) {
                info.status = "paused"
                if (taskId.length > 0)
                    root.spPlugin.controlDownload("pause", taskId, false)
            } else {
                info.status = "running"
            }
            root.refreshQueueTasks()
        }

        function onDownloadProgress(task) {
            if (!task)
                return
            var taskId = String(task.taskId || task.task_id || task.id || "")
            var info = taskId.length > 0 ? root.queueByTask[String(taskId)] : null
            if (!info) {
                var tKey = String(task.taskKey || task.task_key || "")
                if (tKey.length > 0) {
                    info = root.findTaskByKey(tKey)
                    if (info && taskId.length > 0) {
                        info.taskId = taskId
                        root.queueByTask[String(taskId)] = info
                    }
                }
            }
            if (!info) {
                // 页面刷新或重新解析后队列映射可能丢失；用任务自带的显示名兜底，
                // 不能静默丢弃，否则用户永远等不到完成提示。
                var fallbackName = String(task.displayName || task.display_name
                                          || task.fileName || task.file_name
                                          || task.name || "下载任务")
                info = {
                    "uid": "q-" + (++root.queueSeq),
                    "key": "",
                    "name": fallbackName,
                    "url": String(task.url || ""),
                    "directory": String(task.directory || ""),
                    "requestId": "",
                    "taskId": taskId,
                    "status": "running",
                    "receivedBytes": 0,
                    "totalBytes": 0,
                    "progress": 0,
                    "retries": 0,
                    "errorText": "",
                    "userPaused": false,
                    "needsRetry": false
                }
                if (taskId.length > 0)
                    root.queueByTask[String(taskId)] = info
                root.queueTasks.push(info)
                if (root.batchTotal <= 0)
                    root.batchTotal = 1
                root.spPlugin.log("下载进度任务未登记，已兜底跟踪：" + fallbackName
                                  + " state=" + String(task.state || task.status || ""))
            }
            var state = String(task.state || task.status || "")
            var bytesReceived = Number(task.receivedBytes || task.received_bytes
                                       || task.completedBytes || task.completed_bytes
                                       || task.downloadedBytes || task.downloaded_bytes
                                       || task.bytesReceived || task.bytes_received || 0)
            var bytesTotal = Number(task.totalBytes || task.total_bytes
                                    || task.total || task.fileSize || task.file_size || 0)
            var rawProgress = (task.progress !== undefined && task.progress !== null)
                              ? Number(task.progress) : -1
            if (bytesReceived > 0 || info.receivedBytes === 0)
                info.receivedBytes = bytesReceived
            if (bytesTotal > 0)
                info.totalBytes = bytesTotal
            if (info.totalBytes > 0) {
                info.progress = Math.max(0, Math.min(100, (info.receivedBytes / info.totalBytes) * 100))
            } else if (rawProgress >= 0) {
                info.progress = rawProgress <= 1.0 ? rawProgress * 100 : Math.min(100, rawProgress)
            }
            var isDone = /done|complete|finish|success/i.test(state)
            var isPaused = /pause|suspend|hold/i.test(state)
            var isFailed = /fail|error|abort|interrupt|timeout/i.test(state)
            if (info.status === "completed" || info.status === "failed") {
                // 幂等守卫：同一任务的重复完成事件不再重复计数、不再重复提示
                if (isDone || isFailed)
                    root.updateBanner()
                return
            }
            if (isDone || (info.totalBytes > 0 && info.receivedBytes >= info.totalBytes)) {
                info.status = "completed"
                info.progress = 100
                if (info.totalBytes > 0)
                    info.receivedBytes = Math.max(info.receivedBytes, info.totalBytes)
                root.finishedCount++
                root.queuedCount = Math.max(0, root.queuedCount - 1)
                root.completedList = root.completedList.concat([String(info.name)])
                if (root.completionDirectory.length === 0
                        && info.directory && String(info.directory).length > 0)
                    root.completionDirectory = String(info.directory)
                root.refreshQueueTasks()
                root.updateBanner()
                root.scheduleQueue()
            } else if (isPaused) {
                if (info.status !== "paused") {
                    info.status = "paused"
                    root.refreshQueueTasks()
                    root.scheduleQueue()
                } else {
                    root.refreshQueueTasks()
                }
            } else if (isFailed) {
                if (root.autoRetry && info.retries < 5 && info.taskId.length > 0 && !info.userPaused) {
                    info.retries++
                    info.status = "running"
                    root.spPlugin.log("下载中断，自动续传 " + info.retries + "/5：" + String(info.name))
                    root.spPlugin.controlDownload("resume", info.taskId, false)
                    root.refreshQueueTasks()
                } else {
                    info.status = "failed"
                    info.errorText = String(task.error || state || "下载失败")
                    root.recordFailure(info.name)
                    root.refreshQueueTasks()
                    root.spPlugin.showToast("下载失败：" + String(info.name), "error", "gdrive-fail")
                    root.updateBanner()
                    root.scheduleQueue()
                }
            } else {
                if (info.status === "queued" || info.status === "submitting")
                    root.queuedCount = Math.max(0, root.queuedCount - 1)
                if (!info.userPaused)
                    info.status = "running"
                root.refreshQueueTasks()
            }
        }

        function onDownloadControlFinished(requestId, response) {
        }
    }

    Row {
        anchors.fill: parent
        spacing: root.sectionSpacing

        // 左侧 4 分类导航栏
        Column {
            id: sidebar
            width: PluginTheme.dp(116)
            height: parent.height
            spacing: PluginTheme.dp(6)

            AppButton {
                width: parent.width
                text: "网盘列表"
                primary: root.activeTab === "list"
                onClicked: root.activeTab = "list"
            }

            AppButton {
                width: parent.width
                text: "预设管理" + (root.savedLinks.length > 0 ? " (" + root.savedLinks.length + ")" : "")
                primary: root.activeTab === "presets"
                onClicked: root.activeTab = "presets"
            }

            AppButton {
                width: parent.width
                text: {
                    var total = root.queueTasks ? root.queueTasks.length : 0
                    if (total <= 0)
                        return "下载队列"
                    return "下载队列 (" + root.activeDownloadCount() + "/" + total + ")"
                }
                primary: root.activeTab === "queue"
                onClicked: root.activeTab = "queue"
            }

            AppButton {
                width: parent.width
                text: "设置"
                primary: root.activeTab === "settings"
                onClicked: root.activeTab = "settings"
            }
        }

        // 竖向分隔线
        Rectangle {
            width: 1
            height: parent.height
            color: PluginTheme.border
        }

        // 右侧主内容区（每次仅显示当前选中的分类页）
        Item {
            id: contentArea
            width: Math.max(200, parent.width - sidebar.width - 1 - parent.spacing * 2)
            height: parent.height
            clip: true

            // 页面 1：网盘列表
            Column {
                anchors.fill: parent
                visible: root.activeTab === "list"
                clip: true
                spacing: root.sectionSpacing

                Row {
                    id: linkRow
                    width: parent.width
                    height: PluginTheme.controlHeight
                    spacing: root.sectionSpacing

                    AppTextField {
                        id: linkField
                        width: Math.max(PluginTheme.dp(100), parent.width - bookmarkButton.width
                                                            - parseButton.width - parent.spacing * 2)
                        placeholderText: text.length === 0 ? "粘贴分享链接（文件或文件夹）" : ""
                    }

                    AppButton {
                        id: bookmarkButton
                        text: "★ 收藏"
                        onClicked: root.bookmarkCurrentLink()
                    }

                    AppButton {
                        id: parseButton
                        width: root.actionButtonWidth
                        text: root.requestId.length > 0 ? "停止" : "解析"
                        onClicked: {
                            if (root.requestId.length > 0)
                                root.stopParsing()
                            else
                                root.parseLink()
                        }
                    }
                }

                // 快捷切换行：仅保留「原始层级」与「全部解析」两个下拉框
                Row {
                    id: modeRow
                    width: parent.width
                    height: PluginTheme.controlHeight
                    spacing: root.sectionSpacing

                    AppSelect {
                        id: storageBox
                        width: root.selectFitWidth(storageOptionMetrics, storageBox)
                        height: PluginTheme.controlHeight
                        model: ["原始层级", "仅使用父级", "当前目录"]
                        onActivated: function() {
                            var modes = ["original", "parent", "current"]
                            var m = (currentIndex >= 0 && currentIndex < modes.length) ? modes[currentIndex] : "original"
                            root.setStorageMode(m)
                        }
                    }

                    AppSelect {
                        id: depthBox
                        width: root.selectFitWidth(depthOptionMetrics, depthBox)
                        height: PluginTheme.controlHeight
                        enabled: root.requestId.length === 0
                        model: ["全部解析", "当前深度"]
                        onActivated: function() {
                            root.setDepthMode(currentIndex === 1 ? "current" : "tree")
                        }
                    }
                }

                Row {
                    width: parent.width
                    height: root.treeParsing ? PluginTheme.controlHeight : 0
                    visible: root.treeParsing
                    spacing: root.sectionSpacing

                    AppProgressBar {
                        requestedWidth: Math.max(0, parent.width - folderProgressLabel.width - parent.spacing)
                        minimumWidth: 0
                        maximumWidth: requestedWidth
                        value: root.treeProgress * 100
                        showPercentage: false
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        id: folderProgressLabel
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, parent.width * 0.55)
                        text: "已解析 " + root.parsedFolders + " / 已发现 "
                              + root.discoveredFolders + " 个目录"
                        color: PluginTheme.mutedText
                        font.family: PluginTheme.fontFamily
                        font.pixelSize: PluginTheme.smallFontSize
                        elide: Text.ElideRight
                    }
                }

        AppGroupBox {
            id: completionBanner
            width: parent.width
            visible: root.bannerVisible
            height: visible ? implicitHeight : 0

            Column {
                width: parent.width
                spacing: PluginTheme.dp(4)

                Row {
                    width: parent.width
                    spacing: PluginTheme.dp(8)

                    Text {
                        width: Math.max(0, parent.width - closeBannerButton.width
                                        - parent.spacing)
                        height: PluginTheme.controlHeight
                        verticalAlignment: Text.AlignVCenter
                        text: root.failedList.length > 0
                              ? "下载结束：成功 " + root.finishedCount + " 个，失败 "
                                + root.failedList.length + " 个"
                              : "下载完成：" + root.finishedCount + " 个文件"
                        color: root.failedList.length > 0
                               ? PluginTheme.danger : PluginTheme.primary
                        font.family: PluginTheme.fontFamily
                        font.pixelSize: PluginTheme.controlFontSize
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    AppButton {
                        id: closeBannerButton
                        text: "关闭"
                        onClicked: root.bannerVisible = false
                    }
                }

                Text {
                    width: parent.width
                    height: PluginTheme.controlHeight
                    verticalAlignment: Text.AlignVCenter
                    text: root.completionDirectory.length > 0
                          ? "已保存到 " + root.elidePath(root.completionDirectory)
                          : "已保存到 SP 临时下载目录（未设置保存目录）"
                    color: PluginTheme.mutedText
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                    elide: Text.ElideMiddle
                }

                Text {
                    width: parent.width
                    height: PluginTheme.controlHeight
                    visible: root.failedList.length > 0
                    verticalAlignment: Text.AlignVCenter
                    text: "失败：" + root.failedList.slice(0, 3).join("、")
                          + (root.failedList.length > 3
                             ? " 等 " + root.failedList.length + " 个" : "")
                    color: PluginTheme.danger
                    font.family: PluginTheme.fontFamily
                    font.pixelSize: PluginTheme.smallFontSize
                    elide: Text.ElideRight
                }

                Row {
                    width: parent.width
                    spacing: PluginTheme.dp(8)

                    AppButton {
                        text: "复制目录路径"
                        onClicked: root.copyDirectory()
                    }

                    AppButton {
                        text: "复制文件清单"
                        onClicked: root.copyFileList()
                    }
                }
            }
        }

        Row {
            id: navRow
            width: parent.width
            spacing: root.sectionSpacing
            visible: root.pathStack.length > 0

            IconButton {
                id: upButton
                iconName: "chevron-left"
                tooltip: "上一级"
                borderless: true
                enabled: root.pathStack.length > 1 && root.requestId.length === 0
                onClicked: root.goUp()
            }
            Flickable {
                id: breadcrumbView
                width: Math.max(0, parent.width - upButton.width
                                - refreshButton.width - parent.spacing * 2)
                height: upButton.height
                clip: true
                contentWidth: breadcrumbRow.implicitWidth
                contentHeight: height
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                onContentWidthChanged: contentX = Math.max(0, contentWidth - width)

                function scrollByWheel(distance) {
                    const limit = Math.max(0, contentWidth - width)
                    const next = Math.max(0, Math.min(limit, contentX + distance))
                    if (limit <= 0 || next === contentX)
                        return false
                    contentX = next
                    return true
                }

                WheelHandler {
                    target: null
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: function(event) {
                        if (event.modifiers & Qt.ControlModifier) {
                            event.accepted = false
                            return
                        }
                        const pixelDelta = event.pixelDelta.x !== 0
                                ? event.pixelDelta.x : event.pixelDelta.y
                        const angleDelta = event.angleDelta.x !== 0
                                ? event.angleDelta.x : event.angleDelta.y
                        const distance = pixelDelta !== 0
                                ? -pixelDelta : -(angleDelta / 120.0) * PluginTheme.dp(48)
                        event.accepted = breadcrumbView.scrollByWheel(distance)
                    }
                }

                Row {
                    id: breadcrumbRow
                    height: breadcrumbView.height

                    Repeater {
                        model: root.pathStack
                        delegate: Row {
                            id: crumb
                            required property int index
                            required property var modelData
                            height: breadcrumbRow.height

                            Text {
                                text: "/"
                                height: crumb.height
                                verticalAlignment: Text.AlignVCenter
                                color: PluginTheme.mutedText
                                font.family: PluginTheme.fontFamily
                                font.pixelSize: PluginTheme.smallFontSize
                            }

                            Text {
                                id: crumbText
                                text: String(crumb.modelData.name || crumb.modelData.id || "目录")
                                height: crumb.height
                                verticalAlignment: Text.AlignVCenter
                                color: crumbMouse.containsMouse ? PluginTheme.primary
                                      : PluginTheme.text
                                font.family: PluginTheme.fontFamily
                                font.pixelSize: PluginTheme.smallFontSize

                                MouseArea {
                                    id: crumbMouse
                                    anchors.fill: parent
                                    enabled: root.requestId.length === 0
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.goToPath(crumb.index)
                                }
                            }
                        }
                    }
                }
            }
            IconButton {
                id: refreshButton
                iconName: "update"
                tooltip: "刷新当前目录"
                borderless: true
                opacity: 0.6
                enabled: root.requestId.length === 0
                onClicked: root.refreshCurrent()
            }
        }

        GDriveFileTable {
            id: table
            width: parent.width
            height: Math.max(120, parent.height - y)
            rows: root.driveRows
            identityProvider: function(row, index) {
                return String((row || {}).id || index)
            }
            columns: [
                {"title": "类型", "width": PluginTheme.dp(70),
                 "formatter": function(row) { return row.type === "folder" ? "文件夹" : "文件" }},
                {"title": "名称", "weight": 3, "key": "name", "align": "left",
                 "formatter": function(row) { return String(row.name || "") }},
                {"title": "大小", "weight": 1,
                 "formatter": function(row) {
                     if (row.type === "folder")
                         return ""
                     return String(row.sizeDisplay || row.size ||
                                   (Number(row.sizeBytes || 0) > 0
                                    ? root.formatBytes(Number(row.sizeBytes)) : "—"))
                 }},
                {"title": "修改日期", "weight": 1.3,
                 "formatter": function(row) { return String(row.modifiedDisplay || "") }}
            ]
            contextActionsProvider: function(selectedRows, currentRow) {
                return root.contextActions(currentRow, selectedRows)
            }
            onRowActivated: function(row) {
                var rtype = String((row && row.type) || "")
                var rname = String((row && row.name) || "")
                var rid = String((row && (row.id || row.folderId)) || "")
                root.spPlugin.log("双击/激活行 type=" + rtype + " name=" + rname + " id=" + rid)
                if (root.isFolderRow(row))
                    root.openFolder(row)
                else
                    root.startDownload(row)
            }
            onActionRequested: function(action, row) {
                root.handleContextAction(action, row)
            }
        }
            } // end Tab 1: 网盘列表

            // 页面 2：预设管理
            PresetLinksPanel {
                id: presetPanel
                anchors.fill: parent
                visible: root.activeTab === "presets"
                presets: root.savedLinks
                groups: root.presetGroups
                onSavePresetRequested: function(id, name, url, group) { root.savePreset(id, name, url, group) }
                onDeletePresetRequested: function(id) { root.deletePreset(id) }
                onDeletePresetIdsRequested: function(ids) { root.deletePresets(ids) }
                onEmptyFolderRequested: function(name) { root.emptyFolderPresets(name) }
                onPinPresetRequested: function(id) { root.pinPreset(id) }
                onUsePresetRequested: function(url, autoParse) { root.usePreset(url, autoParse) }
                onCopyTextRequested: function(text, msg) { root.copyText(text, msg) }
                onCreateGroupRequested: function(name) { root.createPresetGroup(name) }
                onRenameGroupRequested: function(oldName, newName) { root.renamePresetGroup(oldName, newName) }
                onDeleteGroupRequested: function(name) { root.deletePresetGroup(name) }
                onGroupOrderRequested: function(name, direction) { root.reorderPresetGroup(name, direction) }
                onMovePresetToGroupRequested: function(id, targetGroup) { root.movePresetToGroup(id, targetGroup) }
                onMovePresetIdsToGroupRequested: function(ids, targetGroup) { root.movePresetsToGroup(ids, targetGroup) }
                onImportPresetsRequested: root.requestPresetImport()
                onExportPresetsRequested: root.requestPresetExport()
            }

            // 页面 3：下载队列
            DownloadQueuePanel {
                id: queuePanel
                anchors.fill: parent
                visible: root.activeTab === "queue"
                tasks: root.queueTasks
                globalPaused: root.globalPaused
                onPauseAllRequested: root.pauseAllTasks()
                onResumeAllRequested: root.resumeAllTasks()
                onRetryAllRequested: root.retryAllFailedTasks()
                onClearCompletedRequested: root.clearCompletedTasks()
                onClearAllRequested: root.clearAllTasks()
                onPauseTaskRequested: function(uid) { root.pauseTask(uid) }
                onResumeTaskRequested: function(uid) { root.resumeTask(uid) }
                onRetryTaskRequested: function(uid) { root.retryTask(uid) }
                onPrioritizeTaskRequested: function(uid) { root.prioritizeTask(uid) }
                onRemoveTaskRequested: function(uid, removeFile) { root.removeTask(uid, removeFile) }
                onCopyTextRequested: function(text, msg) { root.copyText(text, msg) }
            }

            // 页面 4：设置
            SettingsPanel {
                id: settingsPanel
                anchors.fill: parent
                visible: root.activeTab === "settings"
                maxConcurrent: root.maxConcurrentDownloads
                saveDirectory: root.saveDirectory
                storageMode: root.storageMode
                autoRetry: root.autoRetry
                autoSwitchToQueue: root.autoSwitchToQueue
                route: root.route
                depthMode: root.depthMode
                presetCount: root.savedLinks.length
                onMaxConcurrentUpdated: function(value) { root.setMaxConcurrent(value) }
                onChooseDirectoryRequested: root.chooseDirectory()
                onClearDirectoryRequested: root.clearDirectory()
                onStorageModeUpdated: function(mode) { root.setStorageMode(mode) }
                onAutoRetryUpdated: function(enabled) { root.setAutoRetry(enabled) }
                onAutoSwitchUpdated: function(enabled) { root.setAutoSwitchToQueue(enabled) }
                onRouteUpdated: function(r) { root.setRoute(r) }
                onDepthModeUpdated: function(mode) { root.setDepthMode(mode) }
                onResetDefaultsRequested: root.resetDefaultSettings()
            }
        } // end contentArea
    }

    footerActions: Row {
        spacing: PluginTheme.dp(6)

        Text {
            visible: root.activeTab === "queue"
            height: PluginTheme.controlHeight
            verticalAlignment: Text.AlignVCenter
            text: "并发上限"
            color: PluginTheme.text
            font.family: PluginTheme.fontFamily
            font.pixelSize: PluginTheme.smallFontSize
        }

        AppSpinBox {
            id: queueConcurrencySpin
            visible: root.activeTab === "queue"
            width: PluginTheme.dp(112)
            height: PluginTheme.controlHeight
            from: 1
            to: 20
            value: root.maxConcurrentDownloads
            suffixText: "个"
            onValueModified: root.setMaxConcurrent(value)
        }

        AppButton {
            text: "开始下载"
            primary: true
            visible: root.activeTab === "list"
            enabled: root.requestId.length === 0 && root.driveRows.length > 0
            onClicked: root.downloadSelected()
        }
    }
}
