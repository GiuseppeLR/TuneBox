# TuneBox · 调机工具箱

面向 Windows 的游戏调机与硬件工具箱：把硬件监控、压测、帧率工具、系统优化、注册表调优、反作弊进程限制收进一个深色界面，并配了一个给新手用的「一键优化」首页。

> 版本：**v2.3.0** · Windows 10/11 x64 · Flutter 桌面应用（Dart + Win32 FFI）
>
> 项目地址：<https://github.com/GiuseppeLR/TuneBox>

![TuneBox 首页](docs/shot-home.png)

## v2.3.0 新功能

- **检查更新界面显示 Release 说明**：弹窗内直接渲染 GitHub Release 的 Markdown 正文（标题 / 列表 / 粗体 / 行内代码 / 链接 / 代码块 / 分割线），并显示版本号、发布名称、日期、当前版本与更新包大小
- **应用内下载并安装更新**：无需打开浏览器 —— 点「下载并安装」→ 进度条按字节显示下载进度 → 自动校验 SHA-256（GitHub digest）→ 用系统 tar 解压到 `data\update\staging` → 点「重启并安装更新」后写入 PowerShell 更新助手，应用退出 → 自动覆盖 TuneBox.exe / flutter_windows.dll / native_assets.json / data\app.so / icudtl.dat / data\flutter_assets → 自动重新启动新版。用户数据（custom-paths.txt、tweaks-backup.json、ui-mode.txt、tools\、reports\）不受影响
- **界面主题**：顶栏「主题」按钮，6 套配色：幽蓝（默认）/ 纯黑 OLED / 暮紫 / 森林绿 / 暖橙 / 浅色；点击立即生效并保存到 `data\theme.txt`，下次启动沿用（切换主题后整个界面会重建并回到首页）

## 功能一览

### 首页（简单模式）

给不想折腾的人准备的入口，默认只显示 3 个页签（首页 / 工具库 / 系统体检）：

- **一键游戏优化**：高性能电源计划 + 计时器分辨率 0.5 ms + 清理待机内存，可「恢复默认」，结果逐条显示
- **快捷卡片**：系统体检 / 启动项管理 / 生成诊断报告 / 工具库
- **常用工具**：HWiNFO64、CPU-Z、GPU-Z、AIDA64、ZenTimings、CrystalDiskInfo 一键启动（需要管理员的自动带 UAC）
- 顶部：**使用帮助**、**GitHub**、**检查更新**；右上角「简单 / 专家」模式切换（会记住选择）。启动约 3 秒后会在后台静默检查一次更新：只有发现新版本才弹提示并给「检查更新」按钮加红点，已是最新或网络失败不打扰

### 工具库

- 目录共 100 项：76 个外部工具 + 23 个系统面板 + 1 个内置操作（含 13 个随应用附带的内置便携小工具，见下）
- 自动识别顺序：自定义路径 → exe 旁的 `tools\` 目录（支持子目录）→ 常见安装路径 → PATH → 卸载注册表
- 搜索、分类计数、状态标签（已找到 / 未找到 / 内置）
- 详情卡片：启动 / 管理员启动 / 打开官网 / **复制安装命令（winget）** / **内置下载** / 指定路径 / 定位文件
- **内置下载**：在程序内执行 `winget install ...`，实时显示输出、可停止，完成后自动重新扫描；没有 winget 源的工具改为打开官网下载页

### 内置便携小工具（v2.2.1）

随应用附带 13 个**单文件**小工具（合计约 13.6 MB），打包于 `assets/bundled_tools.zip`（约 6.7 MB）；首次启动自动解压补齐到 exe 同级 `tools\` 目录（已存在不覆盖），工具库直接显示「已找到」：

| 工具 | 大小 | 用途 / 分类 |
|---|---|---|
| CPU-Z (`cpuz_x64.exe`) | 6.9 MB | CPU / 内存 / 主板信息（硬件监控） |
| NVIDIA Profile Inspector | 1.0 MB | NVIDIA 驱动配置（超频调压） |
| Rufus (`rufus.exe`) | 1.9 MB | U 盘启动盘制作（备份还原） |
| BlueScreenView x64 | 143 KB | 蓝屏 dump 查看（压测验证） |
| Core Temp x64 | 1.9 MB | CPU 温度监控（硬件监控） |
| C2C Latency | 193 KB | 缓存延迟测试（压测验证） |
| Super PI | 103 KB | 单线程 π 计算测试（压测验证） |
| BatteryInfoView | 78 KB | 笔记本电池信息（硬件监控） |
| DesktopOK | 736 KB | 桌面图标布局备份（系统优化） |
| KeyTweak | 216 KB | 键盘改键（外设测试） |
| MouseTester | 56 KB | 鼠标回报率 / 延迟测试（外设测试） |
| Mouse Rate Checker | 20 KB | 鼠标刷新率查看（外设测试） |
| H2testw | 409 KB | U 盘 / 存储卡容量与速度检测（压测验证） |

> 新增「外设测试」分类。第三方工具版权归各自作者所有，再分发请遵守各自许可。
### 系统体检

- 系统版本、CPU、显卡、内存、主板、BIOS、机型、硬盘、运行时间、计时器分辨率、电源计划
- 内存占用 Top 10 进度条
- **生成 HTML 诊断报告**（自包含样式，可筛选工具状态，自动复制路径并打开）
- 创建还原点、**启动项管理**弹窗（注册表 Run/RunOnce + 启动文件夹，支持筛选/搜索/复制）
- 打开报告目录

![系统体检 / 报告](docs/shot-report.png)

### 内置工具（专家模式）

- 一键游戏优化 / 恢复默认
- 电源计划：高性能 / 平衡 / 卓越性能
- 计时器分辨率：0.5 ms / 恢复
- 清理待机内存（`NtSetSystemInformation`）
- 鼠标加速开关（`SystemParametersInfoW`）
- DNS 测速（阿里 / 腾讯 / 百度 / Cloudflare / Google，并行 ping）
- 系统清理：删除 1 天前的临时文件并报告释放空间、刷新 DNS 缓存
- 进程管理：内存占用 Top 12、可结束进程
- Ping 延迟测试（最小/平均/最大/抖动/丢包）
- CPU 压力测试（每个逻辑核一个 Isolate 满载）

![内置工具](docs/shot-builtin.png)

### 进阶调优（专家模式，Pavise 风格）

所有改动先把原值备份到 `data\tweaks-backup.json`，页顶「恢复全部原始值」可一键还原。

- **注册表开关**：HAGS 硬件加速 GPU 计划、MPO 多平面叠加、Windows 游戏模式、Game DVR / 后台录制、VBS + HVCI（含 `bcdedit hypervisorlaunchtype`）、内存压缩、网络限流（SystemResponsiveness / NetworkThrottleIndex）、辅助功能快捷键
- **全屏优化（FSO，按 exe）**：写入 `AppCompatFlags\Layers`，原值备份
- **GPU MSI 模式**：切换物理显卡的 `MSISupported`
- **页面文件**：恢复 Windows 系统托管
- **反作弊进程 CPU 核心限制**：检测 ACE / Vanguard / BattlEye / EAC / FACEIT 进程，限制到所选逻辑核心并可同时设为低于正常优先级，支持解除限制
- 第三方工具自动下载与检查更新（GitHub Releases API）

![进阶调优](docs/shot-tuning.png)

### 更多截图

| 工具库 | 启动项管理 | 内置下载 | 管理员检测 |
|---|---|---|---|
| ![工具库](docs/shot-tools.png) | ![启动项](docs/shot-startup.png) | ![内置下载](docs/shot-download2.png) | ![管理员检测](docs/shot-gate.png) |

## 运行

从 Releases 页面下载编译好的 Windows 版本（如果还没有 Release，可按下面的步骤自行构建）：

- 解压后目录里必须有 `TuneBox.exe`、`flutter_windows.dll` 和 `data\`（三者同目录）
- 双击 `TuneBox.exe`。程序启动时**需要管理员权限**：未提权时会显示提示页，点「以管理员身份重新启动」走 UAC；也可以右键「以管理员身份运行」
- 调试时可用 `--dev-skip-admin` 跳过提权检测；`--tab=N` 可直接打开指定页签（0 首页 / 1 工具库 / 2 系统体检 / 3 内置工具 / 4 进阶调优）

## 从源码构建

环境要求：

- Flutter 3.35.x（Dart 3.9.x）
- Visual Studio 2022 Build Tools，勾选「使用 C++ 的桌面开发」并带 Windows SDK（Flutter Windows 构建必需）

```powershell
flutter pub get
flutter build windows --release
```

产物在 `build\windows\x64\runner\Release\`（`TuneBox.exe` + `flutter_windows.dll` + `data\`）。

检查和测试：

```powershell
flutter analyze
flutter test
```

## 目录结构

```
lib/
├─ main.dart            入口、管理员检测、主框架（简单/专家模式、页签）
├─ models.dart          数据模型
├─ catalog.dart         读取 assets/catalog.json（工具目录）
├─ scanner.dart         工具探测 + 自定义路径
├─ ps.dart              PowerShell 编码执行 / JSON 解析
├─ system_probe.dart    系统快照、启动项（WMI / 注册表）
├─ builtin.dart         电源计划、计时器、Ping、CPU 压测、进程列表、清理
├─ native.dart          dart:ffi：提权/完整性/ShellExecute/计时器/内存/鼠标/进程亲和性
├─ reg_ops.dart         注册表批量读写（PowerShell）
├─ tweaks.dart          注册表开关定义、备份/恢复、FSO、MSI、页面文件
├─ shell_ops.dart       剪贴板、文件选择框、TuneBoxShell 定位、还原点
├─ report.dart          HTML 诊断报告
├─ update_check.dart    版本比较 + GitHub Releases 检查
└─ ui/                  theme / admin_gate / home_view / tools_view / system_view /
                        builtin_view / tuning_view / startup_dialog / install_dialog / update_dialog
assets/                 catalog.json（91 项目录）、TuneBoxShell.exe（Shell 定位助手）
windows/                Flutter Windows runner（标题、1280×800、最小 1180×740、图标）
test/                   界面测试（home_view_test.dart）
tool/                   开发脚本（检查注册表状态、测试 apply/restore、检查更新）
docs/                   README 截图
```

## 数据与文件

| 路径（exe 同级） | 用途 |
|---|---|
| `data\custom-paths.txt` | 手动绑定的工具路径 |
| `data\tweaks-backup.json` | 进阶调优的注册表原值备份 |
| `data\ui-mode.txt` | 简单 / 专家模式记忆 |
| `tools\` | 便携工具扫描目录（会自动递归查找 .exe/.bat/.cmd/.ps1） |
| `reports\` | 生成的 HTML 诊断报告 |

## 注意事项

- 「进阶调优」会写入注册表，部分项还会改 `bcdedit`（VBS/HVCI）；所有改动都先备份原值，可用「恢复全部原始值」还原。HAGS、MPO、VBS、内存压缩等需重启生效
- 反作弊进程限制只是用户态 CPU 亲和性（`SetProcessAffinityMask`）；内核驱动保护的进程可能拒绝修改，界面会显示失败计数
- 「检查更新」会访问 `api.github.com/repos/GiuseppeLR/TuneBox/releases/latest`；仓库还没有 Release 或网络不通时会给出对应提示
- 第三方工具的下载与安装由 winget / 官网完成，请遵循各工具自己的许可

## 许可证

本项目采用 [GNU General Public License v3.0](LICENSE) 许可。

