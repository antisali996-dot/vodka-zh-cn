# VODKA 本机维护档案

本机工作区为 `D:\GTA6\VODKA-Device`，安装目录为 `D:\GTA6\VODKA`，构建、备份和自检日志在 `D:\GTA6\work\vodka-device`。上游基线为 VODKA v0.7.5（926b76cb）。

## 设备档案

| 部件 | 已核实的设备数据 |
|---|---|
| CPU | Intel Core i7-12800HX，8 P 核和 8 E 核。Intel 标称 24 线程，当前 Windows 实际枚举 16 个逻辑线程，每核 1 线程。AVX2 可用，AVX-512F 不可用。 |
| GPU | NVIDIA GeForce RTX 4070 Laptop GPU，8188 MiB 显存，档案建立时驱动 621.47。支持硬件光追、DLSS 超分与 DLSS 帧生成。 |
| 内存 | 单条 16 GiB DDR5，Windows 报告 5400 MT/s。D 盘页面文件由系统管理，建档时约 14.5 GiB。 |
| 存储 | KINGSTON OM8PGP41024N-A0，1 TB NVMe SSD，C/D 同盘。 |
| 主屏 | HKC G24H3S 经典版，HDMI 下 1920×1080 @ 240 Hz。支持 HDR 与 Adaptive-Sync，建档时 Windows HDR 关闭，当前链路的 VRR 生效状态未确认。 |
| 系统 | Windows 11 家庭中文版，建档时版本 22631，硬件加速 GPU 调度开启。 |

## 个人配置红线

- 发布、部署和回滚仅替换安装目录中的 `vodka.exe` 和 `vodka-launcher-zh-CN.exe`。
- 保护 `launcher-config.json`、`settings.ini`、键位文件、存档、`mods/`（含 Kerosene 汉化和 ViceHook）与当前缓存。构建脚本使用维护工作区，自检使用独立运行目录与数据、缓存副本。
- 现用参数为 Series S、1080p、30 FPS 基础上限、DLSS 平衡 + DLSS 2×、渲染记录线程 6、硬件光追、窗口模式、流送和显存预算自动。升级保持文件内容逐字节一致。

## 专属补丁

- 中文启动器、运行库说明、F10 中文词条和中文字形绘制。来源和许可见仓库 README。
- Windows 拓扑确认当前是单处理器组的 8P/8E 各 8 线程后，沿用游戏与渲染关键线程的 P 核亲和性。管线准备、管线编译、管线缓存落盘、驱动缓存修剪、窗口标题更新、DirectStorage 后台磁盘缓存以及 `dstorage 0..N` 流送解压线程均放到 E 核（受 `VODKA_DEVICE_BACKGROUND=0` 一键关闭），管线编译池最多 8 个；菜单阻塞预编译期临时放开至全核以缩短等待，进入游戏世界后立即收回 E 核。实时音频、同步日志和驱动线程维持原调度。
- 已释放的流送 arena 页面留存上限保持 `256 MiB`（减少高速开车换街区时的页表抖动，现有 `LARP_ARENA_KEEP` 覆盖方式继续可用）。驱动缓存修剪采用上游的虚拟地址扫描逻辑。游戏的原生池、显存预算和纹理流送配置维持原有语义。
- D3D12 命令录制使用 v0.5.4 的多线程延迟列表、无分配权重计算和 CALL 线程局部存储复用。保留上游音频线程优先级和管线编译的物理内存与提交量节流。
- 本机构建优先用维护目录 `tools/dxc-1.10.2611` 中的微软 DXC 编译当前版本的官方替换着色器，并将它们嵌入 `vodka.exe`。可用 `DXC` 指向其他兼容编译器。安装目录的默认 `shader-replace` 路径使用内置版本，单独指定的其他目录仍由内核加载。部署时逐文件核对受保护目录的 SHA-256；升级后在启动器运行一次「准备着色器」重建缓存。
- NVIDIA DXGI 探测结果按启动器进程缓存。PC 体检、存档扫描、运行库哈希和更新检查按需触发。中文版 `--device-play` 改为纯原生无 WebView2 直启（可双击 `一键无WebView2直启.cmd`），沿用原路径检查、环境变量与 `logs/launcher.log` 落盘格式；GUI 游玩期最小化窗口时暂停前端实时日志 IPC 推送。
- 内核与启动器按 `target-cpu=native`、Fat LTO、`codegen-units=1` 编译，检查 AVX2 可用，支持二阶段 LLVM PGO（`-PgoCollect` 采样 + `启动PGO采样版.cmd` + `-PgoUse` 合并编译）。保留行号 PDB 供故障定位。
- GPU 区域重叠日志来自 descriptor 主机侧的窗口映射。日志中有 `descriptor/host.rs:2417` 和 `:2759` 两处调用点，`shadow.rs` 发现对齐窗口与 GPU 持有缓冲区相交，窗口取的是主机副本，可能与 GPU 写入不同。现有日志没有证明具体渲染缺陷或可安全修复的同步点，因此保留原逻辑和错误级别。

- 2026-12-15 升级到 v0.7.5：上游 v0.7.2+ 改用 VSH5 着色器缓存与 warm-manifest-v2，v1 清单不导入；BCPack 解码器身份随 v0.7.1 修复变化，DirectStorage 解码缓存会一次性重建。首次启动需重新预热管线清单，之后同内核启动恢复清单跳过。
- 保持 BCPack 源码为 LF，避免 Windows 检出换行差异改变 DirectStorage 缓存的解码器标识。隔离自检遇到旧缓存会被清空的记录时停止部署。

## 构建、回滚与上游同步

- 双击 `构建并部署本机版.cmd` 进行完整流程，或运行 `pwsh -NoProfile -File .\scripts\device-maintain.ps1`。需要 Rust stable、MSVC、Windows SDK/DXC、Node.js、pnpm 和 WebView2。检查打包后的源提交、构建 ID 和 SHA-256 后，先做隔离启动自检，再备份并替换两个 exe。
- 双击 `回滚上一版.cmd` 恢复最近一次成功部署前的两个 exe。备份索引为 `D:\GTA6\work\vodka-device\last-deploy.json`。回滚也校验 SHA-256。
- **更新口令**是「更新这台电脑的 VODKA 维护版」。先 `git fetch upstream --tags`。切换到本地 `upstream`，以 `git merge --ff-only upstream/main` 同步官方代码，再回到 `device/12800hx-4070`，合并核实过的官方发布标签，按上面的补丁清单解决冲突。先测试再部署，遇到构建、验证或文件保护错误，保留上一次可启动的产物。官方最新源码与发布标签分别核对，之后更新本档案中的基线。
- 故障口令是「检查这台电脑的 VODKA 最新日志」。先运行 `pwsh -NoProfile -File .\scripts\device-inspect.ps1`，以最后一个 Play 区段为准，核对构建 ID、首帧、线程、返回码和报错；若有崩溃日志，先核对时间，再对照同一版本源码。报告直接观察到的错误和复现条件，涉及内存同步或渲染核心的变更须有可复现证据。
- E 核隔离可通过启动进程的环境变量 `VODKA_DEVICE_BACKGROUND=0` 暂停，用来定位回归。该诊断开关不需要修改个人配置。
