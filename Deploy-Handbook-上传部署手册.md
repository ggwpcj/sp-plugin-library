# SP-谷歌网盘下载 上传部署手册（Deploy Handbook）

> **用途（必读）**：本手册是**发布/部署（打包、上传 GitHub Release、更新在线清单、提交 PR）的唯一权威步骤**。收录的是**经实测验收合格、SP 能正确检测并安装**的完整流程。
> 每次发布前必须先读：《铁律手册 Iron-Rules.md》（先看禁忌）+ 本手册（再按步骤执行）。
> 代码修改本身由《开发操作手册 DevOps-Handbook.md》负责，发布部署由本手册负责。

---

## 〇、本次发布前快照（模板表格，每轮复制一份填写）

```
发布轮次  : v1.4 第 3 轮（并行解析）→ 第 4 次上传 ✅ 2026-09 已完成
版本      : v1.4（不许升版本）
包名      : sp-gdrive-downloader-v1.4.pkg
sha256    : c7c01c8fad7540705711f3e810b5350af59149a03181718c3971cd513021a429 ✅
打包输出  : E:\yuanma\gugechajian-0905\release-v1.4-r4（全新目录）
Release ID: 384015546
旧asset ID: 549685100（已删）
新asset ID: 551686576 ✅
SAULT : source_files=10（含 3 手册）
推送    : 源码 8c3d285；PR #3 分支 a919000（open，待上游合并）
```

```
发布轮次  : v1.4 第 4 轮（表格交互修复：勾选框/单击折叠/双击进入）→ 第 5 次上传 ✅ 2026-09 已完成
版本      : v1.4（不许升版本）
包名      : sp-gdrive-downloader-v1.4.pkg
sha256    : e8bfaf0b6348f5220e3da252dd1c2ca865bdca3ce869e4cbe1817e729e1899ed ✅
打包输出  : E:\yuanma\gugechajian-0905\release-v1.4-r5（全新目录）
Release ID: 384015546
旧asset ID: 551686576（已删）
新asset ID: 552339492 ✅
SAULT : source_files=10（含 3 手册）
推送    : 源码 39c3f87→6f0ecdf；PR #3 分支 fcc9197（open，待上游合并）
```

```
发布轮次  : v1.5 重发（补最低SP版本+目录契约字段；排除cache产物）✅ 2026-09 已完成
版本      : v1.5
包名      : sp-gdrive-downloader-v1.5.pkg
sha256    : d0624f6326bd79e4a2476c3f46f55798aaaaecb46a4869c49352909979565c37 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.5-r2（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 388129300
新asset ID: 563356585 ✅（562469028 已删；旧sha 3e4c7339 作废）
SAULT : source_files=12（含 3 手册 + GDriveFileTable.qml + .sp-package-ignore；不含 cache/sqlite 产物）
推送    : 源码 20b46fb；PR #4 分支 bf5c9c7（open，待上游合并）
```

```
发布轮次  : v1.6 第 1 轮（勾选文件夹一键递归下载整个文件夹）✅ 2026-09 已完成
版本      : v1.6
包名      : sp-gdrive-downloader-v1.6.pkg
sha256    : f40d3defb23db9b4ce2e79300d5f10e9e3b3259919ae8fc023744130ac81a744 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.6-r1（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 395527811
新asset ID: 585613860 ✅ HASH_MATCH=YES
SAULT : source_files=12（新打包器 package-report.json：sha f40d3def…a744，36430B）
推送    : 源码 55eb759（功能+手册）→ 6887236（lists.yaml 落库）；PR #4 分支 310fd28（open，待上游合并）
```

```
发布轮次  : v1.7 第 1 轮（open?id= 分享链接自动识别文件/文件夹）✅ 2026-10 已完成
版本      : v1.7
包名      : sp-gdrive-downloader-v1.7.pkg
sha256    : c6a1ab06645bbe7c5f3104cbed946e200ea1eecd405909ada71b80626cf5b6ec ⚠️ 已被第 2 轮覆盖，作废
打包输出  : C:\SPdrive-buildw\pkg-v1.7-r1（作废）
Release ID: 400638540
新asset ID: 602387514（已删）⚠️ 用户实测仍下载失败 → 见第 2 轮
SAULT : source_files=12（package-report.json：39950B）
推送    : 源码 ba61fa5（功能+手册）→ bf81749（lists.yaml 落库）；PR #4 分支 783d7f8（open，mergeable=clean）
```

```
发布轮次  : v1.7 第 2 轮（加密/分卷压缩包 confirm=t 修复，同版本覆盖重发）✅ 2026-10 已完成
版本      : v1.7（用户明确要求直接覆盖 v1.7，不升版）
包名      : sp-gdrive-downloader-v1.7.pkg
sha256    : 61ccff04a06a55ce81e3c38f39c3b5ce42fafa87fcd5eab9e1cc9e45a50338f8 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.7-r2（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 400638540（沿用）
旧asset ID: 602387514（已删）
新asset ID: 602474065 ✅ HASH_MATCH=YES
SAULT : source_files=12（package-report.json：42670B）
推送    : 源码 ff3c4b1（功能+手册）→ eb84ebc（lists.yaml 落库）；PR #4 分支 1e422d6（open，base 4d91afe）
备注    : 同版本覆盖 → SP 端/CDN 可能缓存旧包，用户需清缓存后检查更新
```

```
发布轮次  : v1.8（下载完成提示层：页脚计数+完成横幅+批次汇总toast+复制目录路径）✅ 2026-10 已完成
版本      : v1.8（用户同意升版；v1.7 已实际安装过，不再同版本覆盖）
包名      : sp-gdrive-downloader-v1.8.pkg
sha256    : 4394c8349fb60ac6cb084aa28fc50d7ca9f52f0c14eca46968123d674954d50f ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.8-r1（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 403453253（新建 Release，tag=v1.8）
新asset ID: 611813042 ✅ HASH_MATCH=YES
SAULT : source_files=12（package-report.json：44558B）
推送    : 源码 7cf2661（功能+清单）→ b65c3dd（lists.yaml 落库）→ 手册回填提交；PR #4 分支 c085bf8（open，mergeable=clean，base 4d91afe）
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.7-publish-20261005（6ceff73）+ tag v1.7-backup-20261005-144019
备注    : "打开下载目录"改用显示完整路径 + copyText 复制（SP 无打开资源管理器的 API，见 R-27）
```

```
发布轮次  : v1.9（统一下载队列管理面板 + 并发限制默认3可自定义 + 全局/单任务暂停恢复 + 常用链接预设列表与右键菜单）✅ 2026-12 已完成
版本      : v1.9（用户明确要求升版并在 SP 在线更新测试）
包名      : sp-gdrive-downloader-v1.9.pkg
sha256    : 6fab7432e84bdb89c1c4e6276abb1b65271ceb0b277002826c25539355e3ca08 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.9-r1（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 481178846（新建 Release，tag=v1.9）
新asset ID: 878125729 ✅ HASH_MATCH=True
SAULT : source_files=14（含 ui/DownloadQueuePanel.qml、ui/PresetLinksPanel.qml，55294B）
推送    : 源码 33ba68d（功能+清单）→ lists.yaml 落库与手册回填
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.8-pre-v1.9-20261214
```

```
发布轮次  : v1.10（左侧4分类侧栏布局重构：网盘列表 / 预设管理 / 下载队列 / 独立设置页）✅ 2026-12 已完成
版本      : v1.10（用户明确要求重构侧栏与设置页并在 SP 在线更新测试）
包名      : sp-gdrive-downloader-v1.10.pkg
sha256    : f2a48a948f1006b06fb054d3c729169d1ddc29dc29f12c2122cac8a4167b5570 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.10-r1（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 481195818（新建 Release，tag=v1.10）
新asset ID: 878191668 ✅ HASH_MATCH=True
SAULT : source_files=15（含 ui/SettingsPanel.qml、ui/DownloadQueuePanel.qml、ui/PresetLinksPanel.qml，56718B）
推送    : 源码 d78f279（功能+清单）→ lists.yaml 落库与手册回填
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.9-pre-v1.10-20261214
```

```
发布轮次  : v1.11（修复预设与队列面板根容器、右键菜单、收藏跳转、路径提示裁切及表格越界露底）✅ 2026-12 已完成
版本      : v1.11（修复 v1.10 实测反馈）
包名      : sp-gdrive-downloader-v1.11.pkg
sha256    : 01e80287856231aa9d2807a597b5bc95c50c36e4260dadba92a0b2616c700575 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.11-r1（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 481208693（新建 Release，tag=v1.11）
新asset ID: 878242993 ✅ HASH_MATCH=True
SAULT : source_files=15（57134B）
推送    : 源码 e44eb20（功能+清单）→ lists.yaml 落库与手册回填
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.10-pre-v1.11-20261214
```

```
发布轮次  : v1.12（修复预设持久化保存与下载链路容错）✅ 2026-12 已完成
版本      : v1.12（修复 v1.11 实测反馈）
包名      : sp-gdrive-downloader-v1.12.pkg
sha256    : fdca648222189e7d7f334db5111ad476d78aa1b518a6f9b266e07a5b5c287124 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.12-r1（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 481229041（新建 Release，tag=v1.12）
新asset ID: 878328726 ✅ HASH_MATCH=True
SAULT : source_files=15（57566B）
推送    : 源码 a0064b7（功能+清单）→ lists.yaml 落库与手册回填
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.11-pre-v1.12-20261214
```

```
发布轮次  : v1.13（兼容 snake_case 进度字段并修复队列进度条显示；线路改为二级代理/一级代理）✅ 2026-12 已完成
版本      : v1.13（第2轮同版本覆盖，用户要求保持 v1.13 不升版）
包名      : sp-gdrive-downloader-v1.13.pkg
sha256    : b980ffe9a61f82be2f5db42093e6f666efa6890ab8eef22558655cade3df257e ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.13-r2（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 481241774（沿用 Release，tag=v1.13）
旧asset ID: 878379999（已删）
新asset ID: 878406700 ✅ HASH_MATCH=True
SAULT : source_files=15（58030B）
推送    : 源码与 lists.yaml 落库与手册回填
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.12-pre-v1.13-20261214
```

```
发布轮次  : v1.14（修复 PluginTheme.hoverBackground 未定义 QColor 警告）✅ 2026-12 已完成
版本      : v1.14（根据桌面诊断日志修复并升版）
包名      : sp-gdrive-downloader-v1.14.pkg
sha256    : 962c59096fbeded56c80c48acadd4f940a63522d73594ffd382e5f5fbfbf2f34 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.14-r1（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 481263789（新建 Release，tag=v1.14）
新asset ID: 878468644 ✅ HASH_MATCH=True
SAULT : source_files=15（58142B）
推送    : 源码 2765489（功能+清单）→ lists.yaml 落库与手册回填
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.13-pre-v1.14-20261214
```

```
发布轮次  : v1.15（三态实心/空心/红色进度条、ListModel增量更新、滚轮上下滚动、断点续传不重下及四类筛选标签）✅ 2026-12 已完成
版本      : v1.15
包名      : sp-gdrive-downloader-v1.15.pkg
sha256    : 508b15ac0dac661b177077ea7f8c1e685b38fa57745bd3eb6c1d068a4b99a7e6 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.15-r2（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 481289003（新建 Release，tag=v1.15）
新asset ID: 878561426 ✅ HASH_MATCH=True
SAULT : source_files=15（59390B）
推送    : 源码 ec0d7f3（功能+清单）→ 6cfd6ac / f896ecc（lists.yaml 落库与引号修复）
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.14-pre-v1.15-20261214
```

```
发布轮次  : v1.16（预设管理新增分组管理：新建/改名/删除/按组筛选/右键移动/持久化）✅ 2026-12 已完成
版本      : v1.16
包名      : sp-gdrive-downloader-v1.16.pkg
sha256    : f01a05cbc3def73eea491dfe3e6f82a98b1e38271ffda1e4876194016e3cb9ab ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.16-r1（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 483143810（新建 Release，tag=v1.16）
新asset ID: 884870877 ✅ HASH_MATCH=True
SAULT : source_files=15（61438B）
推送    : 源码 a7da9e2（功能+清单）→ lists.yaml 落库与手册回填
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.15-pre-v1.16-20261215
```

```
发布轮次  : v1.17（预设管理重构为列表内文件夹树样式、网盘Logo及单解析按钮）✅ 2026-12 已完成
版本      : v1.17
包名      : sp-gdrive-downloader-v1.17.pkg
sha256    : b3741f4ae98bc32e2fc9b367f64635c1110e97bb88a57d6cf877815b168a5598 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.17-r1（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 483358051（新建 Release，tag=v1.17）
新asset ID: 885506148 ✅ HASH_MATCH=True
SAULT : source_files=15（62494B）
推送    : 源码 b13ab45（功能+清单）→ cb6d529（lists.yaml 落库与手册回填）
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.16-pre-v1.17-20261215
```

```
发布轮次  : v1.18（预设独立弹窗/多选/高亮/拖放排序导入导出，队列单排筛选与页脚统计）✅ 2026-12 已完成
版本      : v1.18
包名      : sp-gdrive-downloader-v1.18.pkg
sha256    : 8f3ab1b12a1323598b6fc711f13ed27efe8415bb6581cb907d745ba7fb42dd87 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.18-r3（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 489597925（新建 Release，tag=v1.18）
新asset ID: 908454476 ✅ HASH_MATCH=True
SAULT : source_files=15（66926B）
推送    : 源码 3ab616f（功能+清单）→ 558af83 / 0cae8eb（lists.yaml 落库与手册回填）
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.17-pre-v1.18-20261220
```

```
发布轮次  : v1.19（收窄预设弹窗、右键建组、页脚显示预设数、双击直接解析及去掉队列下拉）✅ 2026-12 已完成
版本      : v1.19
包名      : sp-gdrive-downloader-v1.19.pkg
sha256    : b01fb597414be14b8ded7ac55ff897de8b95e9155dd78f8359d5248f56706b1b ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.19-r1（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 489999741（新建 Release，tag=v1.19）
新asset ID: 910558350 ✅ HASH_MATCH=True
SAULT : source_files=15（67182B）
推送    : 源码 fb91d00（功能+清单）→ 467486b（lists.yaml 落库与手册回填）
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.18-pre-v1.19-20261220
```

```
发布轮次  : v1.20（根治预设全选、多选拖拽进出文件夹及批量右键移动删除）✅ 2026-12 已完成
版本      : v1.20
包名      : sp-gdrive-downloader-v1.20.pkg
sha256    : c1e40c748ccfb5dbb57dd33f194db288d860df2cf50e4c7e84a69a1fb85332c5 ✅
打包输出  : C:\SPdrive-buildw\pkg-v1.20-r1（新打包器，5项校验全过含plugin-api-capabilities）
Release ID: 490016253（新建 Release，tag=v1.20）
新asset ID: 910643240 ✅ HASH_MATCH=True
SAULT : source_files=15（68382B）
推送    : 源码 e2984dd（功能+清单）→ lists.yaml 落库与手册回填
契约    : 插件API版本保持 1、最低SP版本保持 3.0-beta-1；未引入 API 1 之外的任何能力
打包前备份: 分支 backup/v1.19-pre-v1.20-20261220
```

---

## 一、SP 在线更新机制与校验契约（部署铁律）

```
SP 校验：线上 lists.yaml 的 sha256 == 实际下载的 pkg 文件哈希
（包内自带的 lists.yaml 不参与 SP 校验）
```

**必须遵守的顺序（第 2 轮踩坑结论）：**
1. 先打包 → 得 pkg + 真实 sha256。
2. 上传 pkg（新版本=创建 Release；沿用版本=删旧 asset→重传同名）。
3. 远程下载 pkg → 验证 远程哈希 == 本地打包哈希 == 期望（三处一致）。
4. 把该**已验证哈希**写进线上 `lists.yaml` 的 `sha256`（**小写**），提交推送。
5. **写完哈希后禁止重打包**（哈希会变 → SP 校验失败）。

---

## 二、前置条件（当前环境实测路径）

1. Python 3.10+，`python` 可用（且已安装 `PyYAML`）。
2. 7-Zip：`C:\Program Files\7-Zip\7z.exe`。
3. `qmllint`：Qt `qmllint` 在 `PATH` 中可用（用于 QML 静态检查）。
4. Token：`d:\gugechajian-0905\GITHUB_TOKEN.txt`（敏感，仅临时 remote/API 用，推后立即还原；绝不写入任何文件/提交/包/聊天）。
5. 源码仓库：`d:\gugechajian-0905\谷歌网盘下载\` = `origin https://github.com/ggwpcj/sp-plugin-library.git`。
6. **发布前一键校验脚本**：`d:\gugechajian-0905\scripts\verify_release.py`（自动校验 `py_compile`、`qmllint`、`lists.yaml` YAML 语法、三处版本号一致及 `CHECKSUMS.yaml` 全量 SHA-256）。
7. **一键创建 Release 并上传脚本**：`d:\gugechajian-0905\scripts\publish_release.ps1`。
8. **Windows 代理与 TLS 注意事项（关键）**：
   - `git` 推送需带 `-c safe.directory='*' -c http.sslBackend=openssl`（避免 `dubious ownership` 与 Schannel `CRYPT_E_REVOCATION_OFFLINE`）。
   - GitHub API / Release 上传与远程校验使用 `curl.exe --ssl-no-revoke -x "http://127.0.0.1:1081"`（避免 PowerShell `Invoke-RestMethod` 连不上或吊销检查失败）。
9. 商城 PR fork：`C:\SPdrive-buildw\pluginfork`（分支 `update-gdrive-v1.x`，对应 PR #4，若需要同步上游清单时使用）。

---

## 三、完整部署步骤（按顺序执行，禁止跳步）

### 步骤 1：确认开发阶段已验收（哥哥）
回到《开发操作手册》勾完「四、验收清单」全项；源码已 commit。**未验收不发版。**

### 步骤 2：一键本地验收与核对源码校验（必跑）
```powershell
python "d:\gugechajian-0905\scripts\verify_release.py"
```
若修改了源码文件，先更新 `CHECKSUMS.yaml` 对应文件的大写 SHA-256，再重跑 `verify_release.py` 直到输出 `[ALL CHECKS PASSED]`。
- **注意**：`lists.yaml` 的 `introduction:` **必须用双引号包裹**，且内部不要出现未转义的英文冒号加空格（`: `），否则 `yaml.safe_load` 会直接报 `ScannerError` 导致 SP 回退官方旧版（`1.2`）。
- **注意**：源码目录内的 `cache/` 是运行数据，保留 `.gitignore` 和 `.sp-package-ignore`，打包后确认归档不含 `cache/`；辅助脚本放 `d:\gugechajian-0905\scripts\`，不要放进 `谷歌网盘下载\`。

### 步骤 3：确认 lists.yaml 为待发布版本内容
编辑 `E:\yuanma\gugechajian-0905\谷歌网盘下载\lists.yaml`：
```yaml
- name: SP-谷歌网盘下载
  version: '1.4'
  package: https://github.com/ggwpcj/sp-plugin-library/releases/download/v1.4/sp-gdrive-downloader-v1.4.pkg
  sha256: <占位，步骤 8 再填真实哈希>
  author: ggwpcj
  introduction: <本次功能介绍>
```
> `version` 必须与 `METADATA.yaml` 的 `插件版本` 一致。

### 步骤 4：打包装（sp-plugin-packager）
```powershell
python "E:\yuanma\gugechajian-0905\sp-plugin-packager\package_plugin.py" `
  --source "E:\yuanma\gugechajian-0905\谷歌网盘下载" `
  --output "C:\SPdrive-buildw\pkg-vX.Y-rN" `
  --release-url "https://github.com/ggwpcj/sp-plugin-library/releases/download/vX.Y" `
  --author "ggwpcj" `
  --introduction "<本次功能介绍>" `
  --seven-zip "C:\Program Files\7-Zip\7z.exe"
```
- `--output` 每次用**全新不存在的目录**（不存在否则 FileExistsError）。
- 记录输出 JSON：`file`、`sha256`、`bytes`、`source_files`。
- `source_files` 以 `package-report.json` 的实际清单为准，不沿用旧版 7/10 的固定数量。三个手册和 `.sp-package-ignore` 是预期文件；逐项核对包内没有 `cache/`、凭据、临时测试文件或下载产物。
- verification 应含 `manifest, plugin-api-capabilities, python-syntax, archive-round-trip, all-file-hashes`（新打包器）。
- **新打包器（2026-09 维护者更新后）必查**：打包前确认 `METADATA.yaml` 含 `最低SP版本`（API1→`3.0-beta-1`、API2→`3.0-beta-2`、API3→`3.0-beta-3`，且 API1 不得填晚于 `3.0-beta-1` 的值）；所有 `spPlugin.*` 与 QML 组件必须在 API 合约已登记能力内，否则打包直接失败 `Missing manifest field`/`unregistered spPlugin capability`。`source_files` 以 `package-report.json` 为准；逐项核对包内没有 `cache/`、凭据、临时测试文件或下载产物（`cache/folders.sqlite3` 曾混入 v1.5-r1，由 `.sp-package-ignore` 排除）。`--release-url` 必须是固定版本 HTTPS 目录、不带 latest/凭据/查询参数。

### 步骤 5 & 6：创建 Release、上传 `.pkg` 并远程验证哈希（一键脚本）
> 注意：本机 PowerShell `Invoke-RestMethod` / `Invoke-WebRequest` 常因代理或吊销检查失败，统一使用 `curl.exe --ssl-no-revoke -x "http://127.0.0.1:1081"`（已封装进 `publish_release.ps1`）。

```powershell
# 新版本首次发布（自动跑 verify_release.py → 创建 Release → 上传 .pkg → 下载校验 HASH_MATCH=True）
powershell -ExecutionPolicy Bypass -File "d:\gugechajian-0905\scripts\publish_release.ps1" `
  -Version "X.Y" `
  -PkgPath "C:\SPdrive-buildw\pkg-vX.Y-r1\sp-gdrive-downloader-vX.Y.pkg" `
  -ReleaseNotes "vX.Y: <本次更新说明>"
```
> 若沿用同版本覆盖：先用 `curl.exe --ssl-no-revoke -x "http://127.0.0.1:1081" -X DELETE "https://api.github.com/repos/ggwpcj/sp-plugin-library/releases/assets/<旧ASSET_ID>" -H "Authorization: token $token"` 删除旧 asset，再上传新包并下载校验 `HASH_MATCH`。

### 步骤 7：提交并推送源码（含 CHECKSUMS.yaml、lists.yaml 占位）
```powershell
# 发布前先建备份分支
git -C "d:\gugechajian-0905\谷歌网盘下载" -c safe.directory='*' branch backup/v<上版本>-pre-v<新版本>-<日期>

git -C "d:\gugechajian-0905\谷歌网盘下载" -c safe.directory='*' add <修改的文件清单>
git -C "d:\gugechajian-0905\谷歌网盘下载" -c safe.directory='*' commit -m "<说明>"

$token = (Get-Content -LiteralPath "d:\gugechajian-0905\GITHUB_TOKEN.txt" -Raw).Trim()
git -C "d:\gugechajian-0905\谷歌网盘下载" -c safe.directory='*' remote set-url origin "https://x-access-token:$token@github.com/ggwpcj/sp-plugin-library.git"
git -C "d:\gugechajian-0905\谷歌网盘下载" -c safe.directory='*' -c http.sslBackend=openssl push origin main
git -C "d:\gugechajian-0905\谷歌网盘下载" -c safe.directory='*' remote set-url origin "https://github.com/ggwpcj/sp-plugin-library.git"
Write-Output "REMOTE_RESTORED"
```
> 建议先执行步骤 7（push 源码到 `main`），再执行步骤 5 & 6（创建 Release 并上传 `.pkg`），这样 GitHub tag 会精确指向本次源码提交。

### 步骤 8：把验证哈希写进 lists.yaml 并推送（关键，漏掉 SP 检测不到）
编辑 `lists.yaml` 的 `sha256:` 为步骤 6 的**小写**哈希（64 位），用 `python -c "import yaml; yaml.safe_load(open('lists.yaml', encoding='utf-8'))"` 验证无语法错误后，再次 git 提交推送：
```powershell
curl.exe -sSL --ssl-no-revoke -x "http://127.0.0.1:1081" "https://raw.githubusercontent.com/ggwpcj/sp-plugin-library/main/lists.yaml" | Select-Object -First 8
# 确认 raw 内容：version='X.Y' 且 sha256=新哈希（GitHub Raw CDN 有最多 300 秒缓存，若未立即刷新请稍等后再抓）
```
> 顺序注意：先步骤 4 打包 → 上传 → 验证 → **最后**填哈希。填完哈希后**不再重打包**（铁律 R-1）。

### 步骤 9：同步商城 PR #4 分支（fork）
```powershell
# 工作目录 C:\SPdrive-buildw\pluginfork，分支 update-gdrive-v1.x（PR #4）
# 若临时目录已被清理，先重新 clone fork：git clone https://github.com/ggwpcj/plugins.git pluginfork（见 F-09）
# 可先 rebase 到 upstream/main（避免 PR 冲突），再将本地 lists.yaml 的（version/package/sha256/introduction）同步到 fork 的 lists.yaml
# 在 fork 内: git commit → token push 到 update-gdrive-v1.x
# 确认 PR #4 mergeable=YES（head 更新为最新提交）
```

### 步骤 9b：回填手册真实发布数字（必做，漏了会留占位符——见 F-14）
在拿到 Release/asset/PR head 的**当下**立即编辑三本手册，把所有 `<部署后回填>`/`<提交号>`/`<head>` 占位符替换为真实值：
```powershell
# 1. Deploy-Handbook：本次发布快照框（sha256/打包输出/Release ID/新asset ID/推送/PR head）+ 版本历史 v1.x 行
# 2. DevOps-Handbook：「六、修改记录」新条目 状态行（sha/asset id/提交号/PR head）
# 3. Iron-Rules：R-2 当前版本号、自检清单版本/PR 引用
git add -A; git commit -m "手册回填 vX.Y 发布数字（sha/Release/asset/PR head）"
# token push main → 还原 remote（见步骤 7 的 remote set-url 还原）
```
> 铁律：占位符换成真实值必须趁数据还热时做；三本手册都回填完再宣布发布完成。

### 步骤 10：SP 端验证
- SP 自定义清单源已指向 `https://raw.githubusercontent.com/ggwpcj/sp-plugin-library/main/lists.yaml`。
- 刷新/检查更新 → 应检测到 v1.4 且能安装。
- 若仍旧版：查 raw 是否更新（缓存可能延迟）；勿动 `spworker2026/plugins`。

---

## 四、部署验收清单（每次全过）

- [ ] 代码已 py_compile/qmlcheck 通过；CHECKSUMS.yaml 已同步
- [ ] 实际 SP 中验证长目录路径可滚轮横移、点击各级目录有效、到边界后外层页面仍可滚动
- [ ] lists.yaml 为待发布版本内容（哈希占位已预留）
- [ ] pkg 已打包：逐项核对文件清单不含 `cache/` 等运行数据，verification 全过
- [ ] Release/asset 上传或替换完成（记录新 asset id）
- [ ] 远程下载哈希 == 本地 == 期望（HASH_MATCH）
- [ ] 源码已 push；token remote 已还原
- [ ] lists.yaml sha256 已写入并 push；raw 已确认
- [ ] PR #4 分支已同步、mergeable=YES
- [ ] SP 自测通过
- [ ] 手册已同步更新（DevOps 手册「六、修改记录」+ 部署快照 + 铁律），发布数字已回填**非占位符**（步骤 9b）
- [ ] 本轮新增的用户可见状态都能在页面上找到渲染位置（R-25）
- [ ] 铁律总表编号连续无重复（R-1~R-27），且条目顺序正确（R-22/R-23/R-24 曾被插错位置，见 F-14 同类问题）
- [ ] 发布前已建备份分支/tag（发版前 `git branch backup/vX.Y-<日期>` + `git tag -a vX.Y-backup-<时间戳>`；**不要**占用将来要用的 `vX.Y` tag 名）

---

## 五、版本历史（结合开发手册六）

- v1.0：初始发布（官方总目录收录）
- v1.1：树形目录浏览
- v1.2：连接池、检索深度、目录存储、表格交互、线路——官方 PR #1（open）
- v1.4 第 1 轮：解析提速（分页+直链）——首包 df03c52d（已被替代）
- v1.4 第 2 轮：移除链接池——上线 0b5c26，asset 549685100，PR #3 head c229e1e（open）
- v1.5 第 1 轮：勾选文件夹一键递归下载整个文件夹——**已发布**（sha d0624f63，asset 563356585，PR #4 head bf5c9c7 open，待上游合并）
- v1.6 第 1 轮：勾选文件夹一键递归下载整个文件夹（collectFolderFiles 重写，下载阶段文件夹递归展开）——**已发布**（sha f40d3def，asset 585613860，PR #4 head 310fd28 open，待上游合并）
- v1.7 第 1 轮：`open?id=` 分享链接自动识别文件/文件夹（probe_link 跟随 302 判定，R-23/F-15）——**已发布但被覆盖**（sha c6a1ab06 已作废；用户实测"能解析但下载失败"→ 根因是 confirm 页，见第 2 轮）
- v1.7 第 2 轮：下载直链统一附加 `confirm=t`，修复加密/分卷压缩包下载到病毒扫描确认页 HTML（R-24/F-16）——**已发布**（sha 61ccff04，asset 602474065，PR #4 head 1e422d6 open，待上游合并）
- v1.8：下载完成提示层（页脚常驻计数 + 批次结束完成横幅 + 一次汇总 toast + 复制目录路径/文件清单），并修复"完成无提示"的四个根因（R-25/R-26/R-27、F-17）——**已发布**（sha 4394c834，asset 611813042，Release 403453253，PR #4 head c085bf8 open，待上游合并）
- v1.9：统一下载队列管理面板（关闭分散悬浮小窗，收拢进插件内嵌队列）、默认 3 并发 + 用户自定义设置、全局/单任务暂停恢复重试移除、常用链接预设列表（添加/改名/编辑/置顶/搜索/删除/右键菜单）——**已发布**（sha 6fab7432，asset 878125729，Release 481178846）
- v1.10：左侧 4 分类侧栏布局重构（网盘列表 / 预设管理 / 下载队列 / 独立设置页），将目录存储路径与网络线路设置移入设置页，列表页仅保留「原始层级」「全部解析」两个快捷下拉框——**已发布**（sha f2a48a94，asset 878191668，Release 481195818）
- v1.11：修复预设与队列面板 `AppGroupBox` 根容器导致的无响应与任务不显示问题、补全预设列表右键菜单、修复「★ 收藏」跳转、修复设置页保存目录提示文字裁切与切页表格露底——**已发布**（sha 01e80287，asset 878242993，Release 481208693）
- v1.12：修复预设列表关闭重开无法持久化保存的问题（改用 JSON 字符串 `savedLinksJson` 落盘），增强下载链路容错（未勾选仅高亮单文件时直接下载、空请求 ID 失败兜底、点击下载稳定切到队列页）——**已发布**（sha fdca6482，asset 878328726，Release 481229041）
- v1.13：全面兼容宿主 `downloadStarted` / `downloadProgress` 的 snake_case 与嵌套字段（`received_bytes` / `completed_bytes` / `downloaded_bytes` / `total_bytes` / `progress` / `task_id`），修复队列进度条不动问题，线路调整为二级代理/一级代理——**已发布**（sha b980ffe9，asset 878406700，Release 481241774）
- v1.14：根据 SP 实测诊断日志，修复 `PluginTheme.hoverBackground` 未定义导致的 `ui-runtime` QColor 报错刷屏——**已发布**（sha 962c5909，asset 878468644，Release 481263789）
- v1.15：队列改用 `ListModel` 原地增量更新，移除「全部」仅保留「进行中 / 已暂停 / 已完成 / 失败」，实现未下载空心、下载中实时填充百分比、已完成实心满条、失败红色的直观进度条，支持断点续传跳过已完成不重复下载，并为队列与预设列表加入滚轮上下滚动——**已发布**（sha 508b15ac，asset 878561426，Release 481289003）
- v1.16：预设管理新增分组管理（新建分组、重命名、删除自动移回默认分组、按组筛选统计、编辑/收藏选组、右键移动到目标分组及持久化保存）——**已发布**（sha f01a05cb，asset 884870877，Release 483143810）
- v1.17：重构预设管理为列表内「分组文件夹树」样式（去掉顶部全部与默认分组标签、去掉链接前默认分组前缀），每条预设前方展示谷歌网盘三色 Logo、右侧仅保留「解析」按钮，支持列表内新建/展开/折叠/重命名/删除文件夹及右键移动——**已发布**（sha b3741f4a，asset 885506148，Release 483358051）
- v1.18：预设管理改用圆角独立弹窗，支持预设单选/多选、整行颜色高亮、拖放分组、分组默认折叠并置顶/上下排序，支持预设 JSON 导入合并与导出；下载队列操作筛选合并为单排，队列统计与并发上限移至页脚——**已发布**（sha 8f3ab1b1，asset 908454476，Release 489597925）
- v1.19：收窄预设弹窗、去掉多余提示与顶部「文件夹+」及「根目录/移动/清除」栏（新建分组全部收进右键菜单）、将「常用链接预设 (N)」移至底部状态栏显示、双击预设直接跳转网盘列表开始解析，并去掉下载队列的「进行中」状态下拉菜单——**已发布**（sha b01fb597，asset 910558350，Release 489999741）
- v1.20：根治预设全选与批量移动/移除问题（支持 `Ctrl+A` 与右键全选/取消全选/全选文件夹内预设、跟随光标浮动拖拽代理与根目录拖放区、多选右键批量移动/移至根目录/删除、文件夹右键一键全部移出到根目录）——**已发布**（sha c1e40c74，asset 910643240，Release 490016253）
