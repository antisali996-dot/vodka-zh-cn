# VODKA 简体中文深度优化版（含 AI Agent 首次部署与设备专属调优手册）

基于上游 [skuza-oss/vodka v0.7.0](https://github.com/skuza-oss/vodka/tree/v0.7.0)（提交 [`ad61e45`](https://github.com/skuza-oss/vodka/commit/ad61e45)）维护的简体中文与深度性能优化发行版。

- **完整简体中文界面**：桌面启动器（`vodka-launcher-zh-CN.exe`）与游戏内 **`F10` 中文设置菜单**、中文字形渲染及运行库中文说明。
- **深度性能优化**：二阶段 **LLVM PGO + Fat LTO + Native** 编译、Intel 大小核（P/E 核）精细调度隔离、菜单预编译期全核动态释放、纯原生无 WebView2 直启模式（`--device-play`，常驻内存 <10 MB）与 16 GB 内存流送调优。
- **配套全汉化单机修改器**：推荐搭配本仓库同作者维护的全界面简体中文修改器 [**Kerosene-zh-CN**](https://github.com/antisali996-dot/Kerosene-zh-CN)（全菜单、通知、HUD、289 武器与 6,175 件官方中文服装）。

> **版权与合规声明**：本仓库及所有 Release 压缩包**仅包含开源源码与开源编译产物**（`vodka.exe`、`vodka-launcher-zh-CN.exe`、辅助 `.cmd` 脚本、`LICENSE`、`README.md`），**不包含**任何游戏本体文件、存档、着色器缓存或闭源第三方运行库（D3D12 / DLSS / FSR / Streamline 请通过启动器官方渠道按需下载）。

---

## 一、零基础首次上手指南（写给玩家，也写给接手环境的 AI Agent）

如果你（或你的 AI Coding Agent）是**第一次拿到本启动器 + 一堆下载好的游戏本体分卷压缩包**，请严格按以下 5 步执行，能避开 99% 的空间爆炸、解压失败、缓存重编和 Mod 冲突坑：

### 第 0 步：目录规划与防踩坑红线（AI Agent 必读）
1. **不要把游戏本体、缓存或临时文件放在 C 盘系统盘**：推荐在空间充足的数据盘建立清晰隔离的目录结构，例如：
   - `D:\GTA6\Extracted\...` —— 存放解压后的游戏本体（含 `game_scarlett_master.exe`）
   - `D:\GTA6\VODKA\` —— 存放本启动器、运行库、配置、存档、缓存与 `mods\`
   - **严禁**把 VODKA 直接解压到游戏本体根目录里，也**不要**把游戏本体放进 VODKA 目录内。
2. **保护盘空间，拒绝无意义堆积**：每次更新仅保留**最近 2 个版本**的二进制回滚备份；隔离自检产生的临时目录（`smoke-*`）用完必须立即清理，避免动辄吃掉 5–10 GB 空间。
3. **只读核查先行**：改动任何配置或文件前先查清现有目录、磁盘剩余空间和硬件规格，**严禁**覆盖已有存档（`saves/`）、设置（`launcher-config.json` / `settings.ini` / `bindings.ini`）与缓存（`cache/`）。

### 第 1 步：如何正确解压多个游戏本体分卷压缩包
很多人（或新手 Agent）拿到几十个 `.part01.rar` / `.part02.rar`、`.7z.001` / `.7z.002` 或 `.zip.001` 分卷时容易出错，正确做法如下：
1. **先核对分卷完整性**：
   - 把**所有分卷放在同一个文件夹**下，确保文件名完全一致且编号连续、没有缺失，除最后一卷外其余每卷体积应基本一致。
   - 检查目标解压盘剩余空间：**至少预留 150 GB 以上**（游戏本体解压后体积巨大，加上后续 5+ GB 着色器缓存与 15–20 GB Windows 页面文件）。
2. **仅对「第 1 个分卷」执行一次性解压**（千万不要逐个分卷点解压，也**绝对不要**用 Windows 自带资源管理器解压多卷压缩包）：
   - 推荐使用 `7-Zip` 命令行直接解压到目标盘（避免先解到 C 盘 `%TEMP%` 撑爆系统盘）：
     ```powershell
     # 示例：自动识别所有后续分卷并流式解压到 D:\GTA6\Extracted
     7z x "D:\Downloads\GameArchive.part01.rar" -o"D:\GTA6\Extracted"
     # 若是 .7z.001 / .zip.001 格式，同样只指定 .001 即可：
     7z x "D:\Downloads\GameArchive.7z.001" -o"D:\GTA6\Extracted"
     ```
   - 也可以用 WinRAR / 7-Zip 图形界面右键**仅选中第 1 卷** → 提取到目标目录。
3. **定位核心可执行文件**：
   - 解压完成后，在目标目录内搜索确认找到 **`game_scarlett_master.exe`**（Xbox Series v1.0.2.1）及其同级 `data\` 目录。
   - 确认文件完整且能正常被启动器识别后，再删除原始分卷以释放磁盘空间。

### 第 2 步：首次安装 VODKA 启动器与官方运行库
1. 从本仓库 [Releases](https://github.com/antisali996-dot/vodka-zh-cn/releases/latest) 下载最新 Release 压缩包（如 `vodka-v0.7.0-zh-CN-pgo-win64.zip`）与 `SHA256SUMS.txt`，核对 SHA-256 后解压到独立可写目录（如 `D:\GTA6\VODKA`）。
   - > **CPU 架构提醒**：预编译 Release 包是在 **Intel 12 代 Alder Lake（AVX2 + VAES/GFNI/SHA）** 上用 `target-cpu=native` 编译的，兼容 Intel 12/13/14 代 / Core Ultra 及 AMD Zen 4+。如果你是更早期的 AVX2 CPU（如 Intel 6–11 代或 AMD Zen 2/3）且启动报非法指令错误，请按下方「从源码构建」用通用 `x86-64-v3` 重新编译，或直接让你的 AI Agent 按本机硬件编译 PGO 版。
2. 双击 **`vodka-launcher-zh-CN.exe`**（首次配置需要 Windows 自带的 WebView2）：
   - 在 **设置 / 游戏与路径** 中指向第 1 步解压出来的 `game_scarlett_master.exe` 所在目录。
   - 打开 **运行库（Runtimes）** 页面，一键下载并校验官方运行库：
     - 必装：**Direct3D 12 Agility SDK**
     - NVIDIA RTX 显卡强烈建议装：**DLSS** + **Streamline** + **MFG-Unlocker**（RTX 20/30/40 原生 DLSS 帧生成）+ **SDL3**
     - 也可在启动器目录用 PowerShell 命令行一次装齐：
       ```powershell
       .\scripts\get-runtimes.ps1 -Components D3D12,DLSS,Streamline,MFG,FSR,SDL3
       ```
   - 打开 **电脑检查（PC Setup）** 页面逐项核查：
     - **16 GB 内存电脑必查**：必须在数据盘开启**系统管理页面文件（虚拟内存）**，并保证剩余空间 ≥20 GB，否则进城极易提交量耗尽闪退；
     - 开启 Windows **硬件加速 GPU 调度（HAGS）**（DLSS 帧生成必需）；
     - 双显卡笔记本确认 `vodka.exe` 绑定至 **NVIDIA 独立显卡**，并应用推荐的 NVIDIA 着色器缓存设置。

### 第 3 步：首次着色器预编译与「高速补编管线」避坑（非常重要！）
1. 首次进游戏或升级大版本后，先在启动器里点击 **准备着色器（Prepare Shaders）** 离线预转译。
2. **关键避坑：为什么首次进游戏编译管线会特别慢？**
   - 本优化版为了日常游玩不卡顿，默认将游戏内的后台管线编译压到低并发并隔离在 **E 核**（上游默认 `in_world_pipeline_workers=2`）。这在缓存已热时极度丝滑，但**第一次冷缓存或刚升级完要补编几千条管线时会等很久**！
   - **正确做法**：首次补编管线时，直接双击包内附带的 **`高速补编管线启动.cmd`**（自动临时设置 `LARP_PIPELINE_WORKERS=8`、`LARP_IN_WORLD_PIPELINE_WORKERS=6`、`VODKA_DEVICE_BACKGROUND=0`，不改你任何配置文件），进游戏跑几分钟等右上角/HUD 管线编译数降为 **`making=0`** 后退出。
   - **日常游玩**：缓存热透后，日常直接双击 **`一键无WebView2直启.cmd`**（等价于 `vodka-launcher-zh-CN.exe --device-play`），**完全不拉起 WebView2 浏览器内核**，常驻内存不到 10 MB，直进游戏最流畅！

### 第 4 步：可选安装全汉化单机修改器（Kerosene-zh-CN + ViceHook）
1. 从官方 [0x000NULL/vicehook](https://github.com/0x000NULL/vicehook/releases) 下载 `ViceHook.dll` 放入 `D:\GTA6\VODKA\mods\`。
2. 从 [**antisali996-dot/Kerosene-zh-CN**](https://github.com/antisali996-dot/Kerosene-zh-CN/releases) 下载全汉化版，将 `Kerosene.asi` 和 `Kerosene\` 文件夹放入 `D:\GTA6\VODKA\mods\`。
3. **绝对避坑红线**：`vodka.exe` 原生会自动加载 `mods\ViceHook.dll` 并把 `.asi` 交给它——**严禁在 VODKA 根目录放置 `xinput1_4.dll`**，否则会引发双重 Hook 冲突或闪退！仅限离线单机剧情模式使用。

### 第 5 步：日后版本升级——哪些必须保留、哪些需要替换？

| 操作分类 | 文件 / 目录 | 说明 |
|---|---|---|
| **覆盖替换** | `vodka.exe`、`vodka-launcher-zh-CN.exe`、辅助 `.cmd` / `scripts\` | 升级前先备份这两个 exe |
| **绝对保留（严禁删除或覆盖）** | `launcher-config.json`、`data\settings.ini`、`bindings.ini` | 你的画面、路径与键位设置 |
| **绝对保留（严禁删除或覆盖）** | `saves\`（及 `%LOCALAPPDATA%\larp\` 存档） | 游戏进度存档 |
| **绝对保留（严禁删除或覆盖）** | `cache\`（约 5+ GB 着色器与管线缓存） | 删掉后需要重新编译几十分钟！升级后只需在启动器跑一次「准备着色器」增量更新 |
| **绝对保留（严禁删除或覆盖）** | `mods\`、`D3D12\`、`dlss\`、`streamline\`、`mfg\`、`fsr\`、`SDL3.dll` | 修改器与已校验下载的运行库 |

---

## 二、深度优化是怎么做的？（给其他 AI Agent 的设备定制调优手册）

本仓库不仅是一个汉化发行版，更是一套**「让 AI Agent 当你这台电脑的专属分支维护者」**的工程实践。下面完整记录我们是如何一步步优化、以及**其他 Agent 拿到别人的电脑后应该怎么依样复现并定制**的：

### 核心原则：先量化找真瓶颈，严禁拍脑袋盲改
1. **硬件体检（只读）**：
   - 先实测本机 CPU 的**真实物理拓扑**（P 核数 / E 核数 / Windows 当前可用逻辑线程数 / 超线程状态 / AVX2 支持情况）、GPU 显存容量（8 GB 显存与 12+ GB 策略不同）、内存容量与通道数（单条 16 GB DDR5 对内存占用和页表抖动极度敏感）、SSD 与页面文件大小。
2. **日志量化拆解（核心依据）**：
   - 不要凭体感猜卡顿原因！每次实机游玩后，读取 `logs\launcher.log` 最后一个 `Play` 区段，筛选世界内采样窗口（`draws >= 500`），量化统计：
     - `draws/frame`（绘制调用规模，城区开车通常 6,000–12,000）
     - 基础渲染 FPS 与 `Present` 间隔的 **P95 / P99**
     - **`preparing`（ms/帧 以及归一化后的 `ms / 1k draws`）**：衡量兼容层 CPU 命令录制/写监控热路径效率（**往往是城区掉帧的第一大瓶颈**）
     - `copies`、`gpuWait`、`copying back`（判断是否真卡在 GPU 或拷贝）
     - `making` / `pso_wait_ms`（判断是否卡在管线编译）
     - `ERROR` 行与 `hitch: frame interval`（排查尖峰来源）
   - **只有定位到第一瓶颈后，才做小步修改并在同存档、同路线、热缓存下对照复测。**

### 五大核心深度优化技术（可按目标机器按需裁切）

#### 1. 二阶段 LLVM PGO + Fat LTO + Native 编译（最核心的 CPU 帧率收益）
- **为什么有效**：在市区 7,000–12,000 draws/帧的重场景下，`vodka.exe` 每帧要在 `larp-hle` ↔ `larp-gpu` 和 D3D12 命令提交热路径上循环执行上万次。静态编译器猜不准每条分支的真实热度，而 **PGO（Profile-Guided Optimization，反馈导向优化）**能用你真实进城开车采集到的热点数据，重新排布指令布局、热点内联与分支预测——**零业务逻辑风险，纯底层执行提速**。
- **完整执行步骤（含关键避坑）**：
  1. **对齐 LLVM 版本（避坑 #1）**：不要混用系统里其他路径的旧版 `llvm-profdata`！必须执行：
     ```powershell
     rustup component add llvm-tools
     ```
     使用当前 `rustc` 自带同版本 LLVM 的 `llvm-profdata.exe`。
  2. **防止多线程 `.profraw` 计数损坏（避坑 #2）**：多核游戏线程并发写 PGO 计数器时，编译插桩版**必须**开启原子计数器：
     ```
     -C profile-generate=<prof_dir> -C llvm-args=-instrprof-atomic-counter-update-all
     ```
     并且不要在游戏运行时用后台线程强行周期性 flush 覆盖 `.profraw`，等游戏正常退出自动落盘即可。
  3. **采集高质量热点样本**：运行插桩版进入大世界，在**压力最大的城区街道高速开车 + 步行 + 切视角约 3–5 分钟**，正常退出游戏，确认生成约 `10–11 MiB` 的有效 `.profraw`。
  4. **合并并满血编译**：用 `llvm-profdata merge` 合并为 `.profdata`，再以 `-C profile-use=<profdata> -C target-cpu=native -C lto=fat -C codegen-units=1` 重新编译 `vodka.exe`（并嵌入本机 DXC 编译的替换着色器）。
  - **本机实测效果**（i7-12800HX + RTX 4070 Laptop 8GB + 16GB DDR5）：重场景单位绘制 CPU `preparing` 开销从 ~2.1 ms/1k draws 降至 **~1.33 ms/1k draws（效率提升约 30%–38%）**。
  - 仓库已内置自动化编排脚本：[`scripts/device-maintain.ps1`](scripts/device-maintain.ps1)（支持 `-PgoCollect` 与 `-PgoUse` 模式）与 [`启动PGO采样版.cmd`](启动PGO采样版.cmd)。

#### 2. 混合架构大小核（P/E 核）精细调度隔离 + 菜单期动态释放
- **适用硬件**：Intel 12/13/14 代及 Core Ultra 等带 P 核 + E 核的混合架构 CPU（全大核 AMD CPU 会自动检测并跳过，不影响兼容性）。
- **调度策略**：
  - **P 核专属**：游戏主逻辑线程与 `subrender` D3D12 渲染录制线程保留在 P 核。
  - **E 核隔离**：将所有非帧关键的后台线程隔离到 E 核——包括 `pipeline-preload`、`pipeline-compile`（上限收紧防抢占）、`pipeline-blobs` 写盘池、`driver-cache`、`caption`、`dstorage-cache` 以及 `dstorage 0..N` 流送解压线程（源码见 `crates/larp-hle/src/modules/placement.rs`、`crates/larp-gpu/src/device_placement.rs`）。
  - **菜单阻塞期动态释放**：加载/菜单阻塞编译管线期间（P 核闲置）自动放开全核加速，进入游戏世界后立即收回 E 核。
  - **紧急一键开关**：任意时候设置环境变量 `VODKA_DEVICE_BACKGROUND=0` 即可瞬间关闭全部 E 核绑定，用于 A/B 对比或冷缓存高速补编。

#### 3. 渲染录制线程数（`subrenderWorkers`）与 16 GB 内存减压调优
- **避开 100% P 核挤死**：在 8 个 P 核（未开超线程，共 8 个 P 核线程）的机器上，把 `subrenderWorkers` 从默认的 `8` 下调到 **`6`**，专门留出 2 个 P 核余量给游戏主循环与音频/系统调度，显著缓解城区开车 P 核满载抢占导致的帧时间毛刺。（若是 6P/12T 或 8P/16T 开启超线程的机器，可做 `6` vs `8` 的日志 A/B 实测择优。）
- **流送内存留存（`LARP_ARENA_KEEP`）**：默认保持 `256 MiB` 以减少高速开车跨街区反复释放/重映射页表造成的微卡顿；若 16 GB 内存机器后台程序多、提交量紧张，可通过环境变量 `LARP_ARENA_KEEP=128` 动态收紧。
- **DirectStorage 缓存防失效保护**：通过 [`.gitattributes`](.gitattributes) 强制锁定 BCPack 解码源码为 LF 换行，防止 Windows Git 检出 CRLF 改变解码器指纹而意外清空现有 680+ MiB 缓存。

#### 4. 启动器零常驻开销（纯原生无 WebView2 直启 + 按需体检）
- Tauri 桌面启动器内嵌的 WebView2（Chromium 多进程）在游戏运行时如果一直开着，会白白吃掉 **150–350 MB 物理内存 + 独立 GPU 合成上下文**，而且每 60 ms 通过 IPC 向前端推送日志。
- **优化改造**：
  - 给 `vodka-launcher-zh-CN.exe` 增加了 **`--device-play` 纯 Rust 无 WebView2 直启路径**：直接校验路径、拼装环境变量并拉起 `vodka.exe`，正常落盘 `logs/launcher.log`，全程**不创建任何浏览器窗口与 WebView2 进程**（常驻内存 <10 MB）；
  - 普通 GUI 模式也改为按需触发 PC 体检/存档扫描/运行库校验，并在最小化进入游戏时暂停前端高频日志 IPC。

#### 5. 严苛的工程保护与维护自动化
- **受保护文件 SHA-256 校验**：[`scripts/device-deploy.ps1`](scripts/device-deploy.ps1) 部署前先做独立目录隔离自检（绝不污染正式缓存与存档），部署前后核对 `launcher-config.json`、`settings.ini`、`bindings.ini`、`saves/`、`mods/`、`cache/` 的哈希，保证**逐字节零改动**。
- **轻量备份策略**：旧版本回滚备份只保留最近 2 版，支持双击 [`回滚上一版.cmd`](回滚上一版.cmd) 一键还原；同时维护诊断脚本 [`scripts/device-inspect.ps1`](scripts/device-inspect.ps1) 快速提取最近一局日志指标。

---

## 三、给其他 AI Agent 的现成复用指令模板

你可以直接把以下任意一段复制给你的 AI Agent（Claude Code / Codex / Antigravity / Cursor 等）：

- **场景 A｜首次拿到游戏分卷 + 本启动器，一键帮你搭好**：
  > 请先阅读本仓库 `README.md` 的「零基础首次上手指南」。我在 `<你的下载路径>` 有多个 GTA VI 游戏本体分卷，请不要把任何大文件或缓存放到 C 盘，帮我核对分卷完整性并用 7-Zip 流式解压到 `<D:\GTA6\Extracted>`，确认 `game_scarlett_master.exe` 存在后，把 VODKA 解压到独立目录 `<D:\GTA6\VODKA>`，安装必要运行库、检查页面文件与 HAGS，并告诉我何时使用「高速补编管线启动」和「一键无WebView2直启」。

- **场景 B｜让 Agent 针对你自己的电脑硬件做专属深度优化 + PGO 编译**：
  > 请参考本仓库 `README.md` 的「深度优化技术指南」与 `DEVICE_MAINTAINER.md`，作为我这台电脑的专属 VODKA 维护者：先**只读**体检我的 CPU（P/E 核与线程拓扑）、GPU 显存、内存容量与最近一局 `logs/launcher.log`（量化 draws、FPS、P99、preparing ms/1k draws、making 与报错）；不要盲目照搬 12800HX 参数，而是按我的硬件给出针对性的线程隔离、编译参数和 PGO 采样重编方案，等我确认后再小步实施与复测，且绝对不要改动我的存档、配置和现有缓存，备份最多保留最近 2 版。

- **场景 C｜上游发新版本后同步升级**：
  > 先 `git fetch upstream --tags` 检查 `skuza-oss/vodka` 最新 Release，对比变更后合并到我的本机维护分支，保留中文界面、P/E 核隔离、无 WebView2 直启与本机优化，先编译测试再隔离自检部署，升级期间严格保护 `saves/`、`cache/`、`mods/` 和所有 `.ini`/`.json` 配置文件。

---

## 四、Windows x64 从源码自行构建

准备 Git、PowerShell、Rustup（版本见 [`rust-toolchain.toml`](rust-toolchain.toml)）、Visual Studio 2022 C++ x64 构建工具、Windows SDK、支持 Shader Model 6.6 的 x64 DXC、Node.js、pnpm 和 WebView2。

- **通用兼容版（`x86-64-v3`，适合所有支持 AVX2 的 CPU）**：
  ```powershell
  .\scripts\build-release.ps1 -SkipInstaller
  ```
- **本机硬件满血版（`target-cpu=native` + Fat LTO，支持 `-PgoCollect` / `-PgoUse` 二阶段 PGO）**：
  ```powershell
  # 1. 普通本机优化构建 + 隔离自检 + 部署
  pwsh -NoProfile -File .\scripts\device-maintain.ps1
  # 2. 二阶段 PGO：先编译采样版 -> 进城玩 3-5 分钟退出 -> 合并 PGO 重编
  pwsh -NoProfile -File .\scripts\device-maintain.ps1 -PgoCollect
  pwsh -NoProfile -File .\scripts\device-maintain.ps1 -PgoUse
  ```
- 运行 F10 中文菜单单元测试：
  ```powershell
  cargo test --locked --release -p larp-hle --lib settings::menu
  ```

## 来源与许可

- VODKA 上游和本仓库修改按 [**GPL-3.0-or-later**](LICENSE) 发布，完整对应源码与构建脚本均随本仓库公开。
- F10 中文词条、中文字形绘制和字符宽度处理源自 [CNF LARP 社区版本](https://github.com/KenethGreen/larp-GTA6/tree/0ef11a7f9bc6d7fec6b21563cac09da3394b3fbc)。
- 部分桌面启动器用语参考 [TanTanTanS/larp-launcher](https://github.com/TanTanTanS/larp-launcher/blob/9d9e21122d852a99036486f15976cb200bc855c8/src/l10n.tsv)（[MIT 许可](licenses/larp-launcher-MIT.txt)）。

---

## Upstream README

# VODKA

**[💬 Join VODKA on Fluxer](https://fluxer.gg/KWtkSeP9)** · **[☕ Support on Ko-fi](https://ko-fi.com/skuza)**

VODKA (by **skuza**) is a high-performance standalone Windows x64 fork of `larp`, an Xbox Series compatibility layer. It runs the title from a copy you supply and focuses on pushing rendered frame rates, VRAM stability, and effortless PC setup.

**This repository and its release ZIP contain no original game files, game code, game assets, saves, caches, or proprietary SDK binaries.** Supply your own copy of the Xbox Series title. The project is independent of the game's developer and publisher. The layer uses replacement HLSL written by hand or adapted from the layer's own shader translation output. See `shaders/replace/README.md` in the source tree.

## Community & support

- Chat, help and news: [VODKA on Fluxer](https://fluxer.gg/KWtkSeP9)
- Support development: [Ko-fi](https://ko-fi.com/skuza)
- Mirror (code and releases, used by the launcher when GitHub is down): [git.gtahub.st/skuza/vodka](https://git.gtahub.st/skuza/vodka)

## Requirements

- **NVIDIA GeForce RTX** is the tested Windows configuration. **AMD Radeon RDNA 2 and newer** support is experimental. Start with FSR and leave NVIDIA features off. GPUs without mesh shaders may show missing objects. Intel graphics remain unverified.
- Selected Radeon RX 7000 cards enable the car glass shader by default. RX 6000, RX 9000 and unrecognized Radeon devices skip it because some drivers hang or crash during compilation. Car windows may appear dark or flicker when it is skipped. Set `LARP_AMD_GLASS_PREPASS=0` before starting the launcher to disable the shader on other Radeon cards.
- Windows 10 or 11 x64 and an x86-64-v3 CPU with AVX2. For experimental Linux support, see the [Linux guide](linux/README.md).
- A Direct3D 12 GPU and driver with enhanced barriers, Shader Model 6.6, Resource Binding Tier 3 for direct descriptor indexing, and support for 32-lane waves. Hardware ray tracing requires DXR. The benchmark below used an RTX 3070 and the Series S preset. Other GPUs, drivers, and the Series X preset may behave differently. [Direct3D 12 descriptor indexing requirements](https://microsoft.github.io/DirectX-Specs/d3d/HLSL_SM_6_6_DynamicResources.html#device-capability).
- On Windows, Microsoft Direct3D 12 Agility SDK 1.620.2 beside the executable. The downloader also offers DLSS, FidelityFX, Streamline, and SDL3 for the features you use.

## Quick start

For a per-user Windows installation, download `VODKA-Setup.exe` and `SHA256SUMS.txt` from the same release. Compare the installer hash using `Get-FileHash -Algorithm SHA256 .\VODKA-Setup.exe` before running it. Choose a dedicated VODKA folder.

For a portable installation, download `vodka-win64.zip` and `SHA256SUMS.txt` from the same release. Compare the listed hash with the output of `Get-FileHash -Algorithm SHA256 .\vodka-win64.zip`, then extract the ZIP to a writable folder outside your game directory.

To keep launcher settings beside the executable, create an empty file named `vodka-portable.txt` next to `vodka-launcher.exe` before first launch. Existing saves and settings stay where they are.

New installations follow the Windows display language. Choose **Settings → Game & Paths → Launcher Language** to switch languages or return to **System Default**. This setting only changes the launcher. The game has its own text and subtitle setting.

With multiple controllers connected, Auto checks for duplicate input from remapping software. This can delay PlayStation buttons and triggers by about 16 ms. Two simultaneous button presses on different controllers can look like a duplicate.

If a PlayStation controller does not respond, install **SDL3** under **Runtimes** and choose **SDL** under **Settings → Controls → DualSense Controller → PlayStation input**. Restart the game. **Native** gives the controller priority and pauses other controllers while it reports input. **Auto** respects your existing environment overrides. Switching input modes keeps your saved trigger and vibration preferences.

If the mouse pointer stays visible while you use a controller, try setting `LARP_HIDE_PAD_CURSOR=1`. You can also edit `bindings.ini` during play. The game reloads saved changes automatically.

### GUI launcher

Keep `vodka-launcher.exe` beside `vodka.exe`. Start on **Play**, choose your game folder and install the recommended files under **Runtimes**. Use **Repair** for files that fail verification. Set graphics options on **Play** and remap keys in **Settings → Controls**. Changes save automatically. If the launcher reports a missing Microsoft Edge WebView2 Runtime, install or repair the Evergreen Runtime and reopen the launcher. The `vodka.exe` command line works without WebView2.

To watch the opening videos, turn off **Settings → Game & Paths → Skip Intro Movies** before starting the game.

**Go back to an older version** in **Settings → Game & Paths → Previous versions**. Select an eligible stable release from v0.4.15 onward, then confirm **Install and restart**. This changes the VODKA launcher and runtime together. Game files, saves and caches stay in place. Older launchers may ignore newer settings, so keep a copy of custom settings and shaders. Use **Check updates** to return to the latest release.

### First-person camera

First-person FOV requires the supported 1.0.2.1 game executable. Open **Settings → Graphics → First-person FOV** or use **F10 → Picture** in the game. Select **Default** to keep the original camera, or choose 70° to 120°. The number is the base horizontal angle on a 16:9 screen. Zoom and camera effects can change the visible angle. **F7** switches camera mode on supported builds.

### Linux launcher

Windows and Linux use the same Tauri launcher. On Linux, install GTK 3 and WebKitGTK 4.1, extract `vodka-linux-x86_64.tar.gz` on a Linux filesystem and run `./vodka-launcher` inside the extracted `vodka` directory. In **System**, choose Proton with umu or an initialized Wine prefix for the Windows runtime, then select **Check setup**. Linux support is experimental. See the [Linux guide](linux/README.md) for dependencies, manual updates and command-line helpers.

### Command line

Open PowerShell in the extracted folder. This example downloads the Direct3D runtime, DLSS, Streamline, MFG-Unlocker (for RTX 20/30/40 DLSS Frame Generation), FidelityFX, and SDL3. Use `-Components D3D12` for the Direct3D runtime alone. The downloader verifies pinned SHA-256 digests and saves upstream license terms beside them.

```powershell
.\scripts\get-runtimes.ps1 -Components D3D12,DLSS,Streamline,MFG,FSR,SDL3
$env:LARP_DLSS_PATH = Join-Path $PWD.Path 'dlss'
$env:LARP_STREAMLINE_DIR = Join-Path $PWD.Path 'streamline'
$env:LARP_MFG_UNLOCKER = Join-Path $PWD.Path 'mfg\MFGUnlocker.dll'
$env:LARP_FSR_PATH = Join-Path $PWD.Path 'fsr'
$env:LARP_RESOLUTION = '1920x1080'
$env:LARP_FRAME_RATE = '60'
.\vodka.exe run 'F:\Games\Xbox Series Title\game_scarlett_master.exe' --execute --console series-s
```

Run `.\vodka.exe config` to see the active data and cache paths. On Windows they default to `%LOCALAPPDATA%\larp\data` and `%LOCALAPPDATA%\larp\cache`. If a `data` or `cache` folder already exists beside `vodka.exe`, as in a portable installation, that folder is used instead, and the launcher picks it up on first run too. Set `LARP_DATA_DIR` and `LARP_CACHE_DIR` to use other locations outside the source checkout.

### DLSS 5 Neural Rendering

Neural Rendering is experimental and off by default. It requires native Windows, an active upscaler and a current NVIDIA driver. Use **Get Runtimes** to install the model. GeForce RTX 50 and recognized RTX PRO Blackwell workstation and laptop GPUs require a signed NVIDIA model and confirmation from NGX. GeForce RTX 20/30/40 and recognized RTX A-series and RTX Ada workstation and laptop GPUs prefer the signed model and can use the SHA-256-verified openNR fallback with driver 610.88 or newer. A model number alone, such as RTX 5000, does not identify the architecture.

### Native DLSS Frame Generation on RTX 20/30/40/50 (Built-in MFG-Unlocker)

On NVIDIA RTX GPUs (including RTX 20/30/40 series), the launcher integrates [Universal MFG-Unlocker v1.7.3](https://github.com/dashdogy/MFG-Unlocker) directly alongside NVIDIA Streamline so you get **native DLSS Frame Generation (2×–4×) + NVIDIA Reflex** with much higher visual quality than FSR Frame Generation:

```ini
upscaler = dlss
upscaler_mode = quality
frame_generator = dlss
frame_generation = 2x
reflex = on
```

Game Default (TAAU) uses the game’s own upscaler. At 1920×1080 it renders at 1280×720. Existing `upscaler = off` settings keep this behavior.

`upscaler_mode` takes `native` (DLAA with DLSS), `ultra quality`, `quality`, `balanced`, `performance` or `ultra performance`.

For Series S DLAA, select an output resolution up to 2560×1440, then choose DLSS and Native / DLAA. Auto works if it selects DLSS. Native mode is experimental on Series S and falls back to Quality if the memory checks fail.

On either profile, DLSS at 1920×1080 uses 1920×1080 for DLAA, 1280×720 for Quality and 960×544 for Performance. Scaled modes round to whole 16-pixel tiles to keep reflection buffers aligned. The launcher shows the expected input size beside each mode. Press F9 to see the game’s actual render and output sizes. The separate DLSS model preset changes how DLSS processes the image.

Choose **Performance overlay size** in **Graphics** or **F10 → Picture** to resize the F9 panel from 75% to 200%. The panel shrinks to fit smaller windows. The default is 100%. An explicit `LARP_PANEL_SCALE` value such as `125%` overrides the saved size.

**XeSS frame generation** — Install **Intel XeSS** under **Runtimes**, set **Frame generation** to **2x**, then select **XeSS** as the **Frame generator** on NVIDIA or AMD. Restart the game. You can keep DLSS as your upscaler. This selects Intel’s swap chain and skips MFG Unlocker. It does not load a separate XeSS engine from an external SM86 pack.

FSR is also available for both upscaler and frame generator (`frame_generator = fsr`, `frame_generation = 2x`). The benchmark figures below count native rendered frames with frame generation disabled.

### PC Setup

The launcher's **PC Setup** page checks the usual causes of crashes and low frame rates: pagefile, NVIDIA shader cache profile, which GPU runs `vodka.exe` on PCs with two GPUs, hardware-accelerated GPU scheduling, driver version, game files, controller remappers, overlays, RAM and disk space, plus settings for your card's VRAM. **Apply all recommended** fixes them in one go (pagefile and GPU scheduling ask for administrator approval and a restart). Coming from LarpCity? The same page finds your LarpCity saves and imports them, backing up VODKA's own saves first.

### Mods

Open **Mods** in the launcher and select **Open folder**. Copy trusted `.dll` or `.asi` files directly into the `mods` folder beside `vodka.exe`. Return to the launcher to refresh the list. Mods can access your files and run code on your PC.

Close the game before switching mods on or off. The next launch uses the enabled files. Check **Console** for load errors. The optional extra folder is searched first. Duplicate names can be skipped, and ViceHook manages nearby ASI files.

**Native mods** and **VISE** are separate. Disabling native mods leaves VISE active. If VISE is installed, manage its loader, plugins and scripts in its own section. Luau scripts need `vise-luau.asi`. The launcher leaves conflicting files alone.

For command-line use, `LARP_MODS_DIR` adds a search folder and `LARP_NO_MODS=1` disables native mods. Native loading is based on LarpCity.

### Ultrawide (built-in VI-Ultrawide)

Turn on **Ultrawide** in the launcher's Graphics page (or set `LARP_ULTRAWIDE=1`) to play at your monitor's own resolution: 21:9, 32:9 or any other shape, with the HUD and menus laid out for it and the loading art fitted. It is [VI-Ultrawide](https://github.com/outcome/VI-Ultrawide) by **outcome**, built into `vodka.exe` (no `dxgi.dll` needed). Its options (a fixed `res_x`/`res_y` instead of the monitor's, `fov_scale`, `hud_scale`, `disable_upscaling`, ...) are in `ultrawide\uw-options.ini` beside `vodka.exe`, created on the first start with it on. Off by default; 16:9 players need nothing.

**Ultrawide and 16:10 monitors** — Choose **3440×1440** or a 16:10 size under **Resolution**, or set `LARP_RESOLUTION` to a preset such as `3440x1440`. These presets use VI-Ultrawide’s resolution, aspect ratio and UI fixes automatically, even with the Ultrawide toggle off. They ignore `uw-options.ini`. To return to a standard mode, turn off Ultrawide and choose Default or a 16:9 resolution.

### Native PC Keyboard & Mouse Controls

VODKA ships with native 1:1 raw mouse aiming, context-aware per-seat driving/boat/aircraft controls, surgical native RAGE actions (`H` headlights, `G` quick throw/detonate, `X` swap camera shoulder, `Ctrl` underwater dive, `RMB` drive-by aim without braking, scroll-wheel weapon switching, 0 ms minigame right-stick detection), PC keyboard key-cap / PlayStation button prompts, and a live in-game **`F10 → Controls`** editor (ported from `CNF-Mouse-Keyboard`, `Night6767/NativeKeyboardandMouse`, `Darner`, and `larpcity/larp`, GPL-3.0-or-later).

Keep your current controller scheme. With the default keyboard bindings, use **Shift** to run, **Space** to jump or use the handbrake, **Ctrl** to crouch or lean, **N** for the horn, and **Enter** to confirm menus. For automatic repeated taps, assign **Shift** to **Auto-Sprint Key** and choose **Tap A** under **Sprint Mode**. To mute controller feedback, set **Vibration & Haptics Strength** to **0** in the game's controller settings.

**Partial trigger pressure** — For a minigame that needs a steady trigger, hold **U** for LT or **O** for RT. Each starts at 50%. For a single-trigger prompt, a vehicle interaction, or a minigame that doesn't detect these keys, hold **Alt** as well (the default **RightStickMouse** modifier).

| Hold | Decrease | Increase |
| --- | --- | --- |
| **U** for LT | **7** | **8** |
| **O** for RT | **9** | **0** |

Use the top row of number keys. Release the number to keep that pressure, then release **U** or **O** to let go of the trigger. You can hold both triggers at different levels. For example, to steady engine RPM, hold **Alt + O**, tap **9** or **0** until the gauge is in range, then keep holding **Alt + O**. Existing key assignments take priority. In detected two-trigger minigames, the mouse buttons also raise pressure gradually while held and lower it on release.

**Aircraft** — With keyboard driving enabled, pilots use **W/S** for throttle, **Shift/Ctrl** for pitch, **Q/E** for yaw and **G** for landing gear. Throttle follows the forward and back bindings. Choose two non-conflicting pitch keys under **Vehicles & Aircraft** to keep those keys on throttle. If either direction has no usable key, forward and back control pitch instead.

- **Live hotkeys:** `F5` Force On-Foot toggle · `F6` cursor lock/unlock · `F7` First-Person View · `F8` cycle vehicle camera auto-center (`auto` 1.5 s / `off` / `on`) · `[` / `]` live AimSensitivity · `F9` performance HUD · `F10` settings & live Controls · `Alt+Enter` borderless fullscreen toggle.

### Post-Processing & Screen Effects

In **Settings → Graphics → Post-Processing & Screen Effects** (also in `settings.ini` and the in-game `F10` menu), you can toggle:

- **Motion Blur** (`motion_blur`) — camera and object motion blur.
- **Depth of Field** (`depth_of_field` / `LARP_DEPTH_OF_FIELD=0`) — *experimental*; disables depth-of-field blur so everything stays in focus.
- **Vignette** (`vignette` / `LARP_VIGNETTE=0`) — *experimental*; disables final-pass corner darkening (re-translates only the ~13 composite shaders on next launch).
- **Aim & Speed Vignette** (`aim_vignette` / `LARP_AIM_VIGNETTE=0`) — *experimental, build 1.0.2.1*; disables the extra dark vignette and exposure shift while aiming or driving fast.
- **Dark Screen Edges** (`dark_edges` / `LARP_DARK_EDGES=0`) — *experimental, partial*; disables the dark top/bottom/side screen gradients in both the composite and local-exposure grid.
- **Heat Haze** (`heat_haze` / `LARP_HEAT_HAZE=0`) — *experimental*; takes the built-in zero-heat-haze skip path in `PS_EarlyComposite_HeatHaze_*` and `CS_*ApplyDiffusionInScattering_HeatHaze`, removing heat shimmer distortion while keeping sky and atmospheric scattering intact.

All five shader/hook toggles default to **On** (leaving the title's look and full shader cache untouched until toggled off).

## Performance

Measured on an **RTX 3070 8 GB** + **Ryzen 5 7600 (6C/12T)**, Xbox Series S preset, **1920×1080**, **DLSS Quality (Preset K)**, **Hardware Ray Tracing ON**, **Native / Frame Generation OFF**, 8 subrender workers, warm caches:

### VODKA v0.4.0 vs LarpCity `v1.2.6-rc.2` (Back-to-Back Warm Runs, `-NoCardTimes`)

| Benchmark | **VODKA v0.4.0** | LarpCity `v1.2.6-rc.2` (`06c7b857`) | Gain |
| --- | ---: | ---: | ---: |
| **City — Median (120 s open world)** | **`30.4 fps`** (`33.0 ms`) | `25.4 fps` (`39.4 ms`) | **+19.7%** (`+5.0 fps` / `-6.4 ms`) |
| **City — Matched Draws (`8.4k–9.1k`)** | **`29.8 fps`** | `26.0 fps` | **+14.6%** (`+3.8 fps`) |
| **City — 1% Low (p99 frametime)** | **`23.4 fps`** (`42.8 ms`) | `20.4 fps` (`49.1 ms`) | **+14.7%** (`+3.0 fps`) |
| **City — CPU Frame Prep** | **`3.9 ms`** | `6.3 ms` | **-38.1%** (`-2.4 ms`) |
| **Prologue — Median (best of 2 `rc.2`)** | **`47.0 fps`** | `43.2 fps` | **+8.8%** (`+3.8 fps`) |
| **Prologue — 1% Low (p99 frametime)** | **`36.2 fps`** | `33.0 fps` | **+9.7%** (`+3.2 fps`) |
| **Prologue — Peak VRAM** | **`6,122 MB`** | `6,414 MB` | **-292 MB** |

### Deterministic Prologue Cutscene (Historical Progression, `-NoCardTimes`)

| Metric / Draw Band | Original `cnf` v2 (`ce75e9b`) | **VODKA v0.2.2** | **VODKA v0.3.0 (Fat LTO + PGO)** | Gain vs `cnf` v2 |
| --- | --- | --- | --- | --- |
| **Overall Median FPS** | `40.20 fps` (`25.60 ms`) | `49.70 fps` (`20.10 ms`) | **`49.70 fps`** (`20.10 ms`) | **+23.6%** (`-5.50 ms`) |
| **Overall Mean FPS** | `36.34 fps` | `45.59 fps` | **`47.11 fps`** | **+29.6%** |
| **500–2000 draws** (interior / close-ups) | `43.80 fps` (`23.90 ms`) | `52.50 fps` (`19.10 ms`) | **`55.20 fps`** (`18.10 ms`) | **+26.0%** (`-5.80 ms`) |
| **3000–4500 draws** (heavy outdoor / water) | `27.60 fps` (`36.20 ms`) | `35.90 fps` (`27.80 ms`) | **`38.60 fps`** | **+39.9%** |
| **4500–7000 draws** (peak complexity) | `31.50 fps` (`31.70 ms`) | `35.90 fps` (`27.80 ms`) | **`36.90 fps`** | **+17.1%** |
| **Time to World Entry** | `60.5 s` | `52.4 s` | **`42.4 s`** | **-29.9%** (`-18.1 s`) |
| **Peak VRAM** | `7511 MB` | `7428 MB` | **`6415 MB`** | **-1096 MB** |

### Apples-to-Apples Same-Path `v0.2.2` → `v0.3.0` Progression (`LARP_CARD_TIMES=1`, `-Fast`)

| Build (same binary path & warm cache) | Overall Median | Mean | 1% Low | CPU Prep Median | `500–2000` draws | `3000–4500` draws |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| **VODKA v0.2.2** baseline | `38.70 fps` (`26.00 ms`) | `39.67 fps` | `25.40 fps` | `6.20 ms` | `49.50 fps` (`22.00 ms`) | `30.20 fps` |
| **VODKA v0.3.0 (Fat LTO + PGO)** | **`50.00 fps`** (`20.00 ms`) | **`47.14 fps`** | **`33.40 fps`** | **`3.00 ms`** | **`55.70 fps`** (`18.40 ms`) | **`37.60 fps`** |
| **Net `v0.3.0` Gain vs `v0.2.2`** | **+11.30 FPS (+29.2%)** | **+7.47 FPS** | **+8.00 FPS (+31.5%)** | **-3.20 ms (>2×)** | **+6.20 FPS (-3.60 ms)** | **+7.40 FPS (+24.5%)** |

### Open-World City Stress Test (`v0.3.0`, 15 s warmup + 120 s measurement, `-NoCardTimes`, 7000+ draws)

- **Overall:** **`33.00 fps` median** (`30.30 ms`), **`32.96 fps` mean**, **`48.4 s` world entry**, **`5867 MB` peak VRAM** (with NVIDIA DXCache trimmer reclaiming up to **~3.0 GB** of system RAM working set and `sendprep` gaining up to **1.29 ms/frame** of CPU/GPU overlap).
- **By draw band:** `3000–4500`: **`37.70 fps`** · `4500–7000`: **`33.10 fps`** · `7000+`: **`32.00 fps`** (`31.30 ms`).

In addition to Sprints 1–8 (which cut D3D12 command-list submissions from **152.5 to 78 lists/frame** and stripped >28,000 static DXIL instructions while keeping bit-exact unfused `SV_Position` invariance), `v0.3.0` adds Fat LTO + Prologue/City PGO (`x86-64-v3`), `RaytraceVBuffer` release-counter removal & `RAY_FLAG_SKIP_PROCEDURAL_PRIMITIVES` across 81 compute RT shaders, VRAM `LiveSlab` + `PREFER_FAST_TRACE` DXR acceleration, lock-free descriptor & region hot paths, 8 GB VRAM size-segregated heaps + `ownedslab` + `placeline`, split `sendprep` submissions, the complete **Gimzzy v3.0.0** audio-crackling and RAM/VRAM leak fix pack, and `larp-shader` exact mesh output counts & native f16/interp fixes. See the [changelog](CHANGELOG.md) for full details.

### Offline shader prewarming

To pre-translate shaders into the active `LARP_CACHE_DIR\shaders` cache before launching (also integrated into the GUI launcher):

```powershell
.\vodka.exe prepare-shaders 'F:\Games\Xbox Series Title' --pipelines
```

Choose **Settings → Advanced → Shader preparation**. **Full** is the launcher default. **Balanced** prepares compute shaders and graphics shaders used in previous draws. **Fast** translates shaders without preparing pipelines. On the command line, use `--prepare-mode full`, `--prepare-mode balanced` or `--prepare-mode fast`. The CLI defaults to Fast. The existing `--pipelines` flag selects Full and cannot be combined with `--prepare-mode`.

## Diagnosing long frames

For a repeatable GPU crash, enable **Settings → Advanced → GPU crash details** before launching again. This adds diagnostic overhead. Turn it off after collecting the log. Command-line users can set `LARP_D3D12_DRED=hw` for hardware breadcrumbs on supported devices.

Keep the shader cache when updating. The first launch can take longer while VODKA refreshes the pipeline manifest. It loads previously used pipelines and shadow casters while there is enough free RAM and Windows commit space.

The log reports frame intervals of 65 ms or more after startup. Search for `hitch: frame interval` and `DLSS frame generation: paused`. Times are in milliseconds. The preparation, wait and presentation counters can overlap, so adding them can overstate the delay.

Each hitch report shows the time and volume of data copied from the game's memory during preparation (`copies_ms`, `copies_mb`). `copyback_ms` measures time spent comparing and copying results back, and `copyback_mb` counts the data that changed. Both pairs measure activity between consecutive presents. Worker activity can cross frame boundaries, so compare several reports from the same view before attributing a slowdown to copying or streaming.

Optional environment variables for troubleshooting are listed below. Restart the game after changing one.

| Variable | Effect |
| --- | --- |
| `LARP_HITCH_MS=100` | Log frames of 100 ms or longer. Set to `0` to disable these reports. |
| `LARP_HOST_RAM_FLOOR_MB=768` | Skip new optional GPU copies when free system memory drops below 768 MiB. Off by default. Host copies may take more memory and run slower. |
| `LARP_THIN_PRIORITY=normal` | Restore the previous translator thread priority and Windows power policy. |
| `LARP_THIN_PRIORITY=normal-unthrottled` | Keep translator threads at normal priority while requesting the same Windows power policy as the default demand mode. Use this to test priority inheritance separately from power throttling. |
| `LARP_BG_ECORES=0` | Disable background efficiency-core placement on hybrid CPUs. |
| `LARP_ADAPTIVE_MIP_LIMITS=1` | Experimental. Allow up to four times as many texture requests per frame after two slow frames. Keeps the game's page budget and returns to normal under RAM or VRAM pressure. Off by default. |
| `LARP_IN_WORLD_PIPELINE_WORKERS=2` | Limit pipeline workers after startup to two, capped by the startup worker count. |
| `LARP_LAZY_PIPELINES=1` | Skip replay of the full pipeline list. Compute, bake, cull and previously used graphics pipelines still load at startup. Leave Lazy Pipeline Compilation off for the smoothest first visit to a scene. |
| `LARP_PIPELINE_BANNER=startup` | Show compilation progress only during startup. The launcher's hide option still takes precedence. |
| `LARP_KEEP_GRAPHICS_PIPELINES=base` | Keep extra base pipelines in RAM. `all` adds quad variants. Both can increase startup time and memory use. Extra retention stops below 4 GiB of physical or commit headroom. Leave unset for selective preloading. |
| `LARP_RR_PREWARM_SR=0` | Skip early creation of the fallback upscaler on high-memory GPUs. |
| `LARP_DLSS_KEEP_SR=0` | Release Super Resolution while Ray Reconstruction is active to conserve VRAM. A transition can take longer. |

Scheduling, pipeline retention and long-frame diagnostics incorporate work from [recompdev/Tequila v0.1.0](https://github.com/recompdev/tequila/tree/b1bafc74a939a183e36f98b175cb277c15a50b1f) under the GNU GPL.

## Build from source

Install Rust via rustup, Visual Studio Build Tools with the C++ x64 workload and Windows SDK, and an x64 DirectX Shader Compiler. This checkout specifies its Rust toolchain in `rust-toolchain.toml`. Set `DXC` to select a specific compiler. The launcher also needs Node.js 24, pnpm 11 and WebView2. Install NSIS for the Windows installer.

Run checks from the repository root in PowerShell. The launcher check installs the locked dependencies and builds the web UI before compiling the Tauri tests. These checks do not require game files.

```powershell
.\scripts\check.ps1                   # Runtime and launcher
.\scripts\check.ps1 -Scope Runtime    # Runtime only
.\scripts\check.ps1 -Scope Launcher   # Launcher only
.\scripts\tests\build-release.ps1     # Temporary packaging fixtures
```

Keep `shader-replace` beside `vodka.exe` when moving a build. If you use a custom Cargo target directory, build with that directory selected to stage the matching shaders. You can also point `LARP_SHADER_REPLACE` to an existing compiled shader folder.

Keep Cargo build outputs separate for each checkout. Sharing a target directory between checkouts can reuse stale binaries. Cargo's registry cache can still be shared. Replacement shaders compile with up to four DXC workers. Use `cargo build -j 1` to compile them serially.

To package a clean checkout, run the release script. For a local test build with uncommitted changes, pass `-AllowDirty`.

```powershell
.\scripts\build-release.ps1
```

The script builds `vodka.exe` with `-C target-cpu=x86-64-v3` and bundles it with `vodka-launcher.exe` and the replacement shaders. It writes the portable folder, ZIP, installer and checksums under `dist\`. Use `-SkipInstaller` for a portable build. This also removes any previous installer from `dist\`. Use `-TargetDir` for a dedicated Cargo output directory or `-SkipBuild` to repackage an existing compatible release build. Extract the resulting ZIP outside the checkout and follow the quick start.

## License and credits

VODKA is licensed under **GPL-3.0-or-later**. Third-party source retains its upstream notices. Publish each binary release alongside equivalent access to the complete corresponding source for that exact build at no additional charge, including its build scripts, shader sources, and launcher sources when applicable. See [LICENSE](LICENSE) and [GPLv3 section 6](https://www.gnu.org/licenses/gpl-3.0.html#section6).

- **VIctory**, by Marvisak and contributors, provides the original Xbox Series compatibility layer. [VIctory](https://github.com/Marvisak/VIctory).
- **XCL**, by ivall and contributors, served as a reference for title behavior. The resulting fixes were written in VIctory's code. [XCL](https://github.com/ivall/xcl).
- **[@frizzynero](https://github.com/nerofrizzy)** (GitHub nerofrizzy) contributed the ideas and implementation behind the shader cache write fallback and opt-in sun-shadow tile packing adapted from [Whiskey v0.1.1](https://github.com/nerofrizzy/Whiskey/releases/tag/v0.1.1).
- **[oVolkra](https://github.com/skuza-oss/vodka/pull/991)** corrected the layout of 3D texture mip levels across depth blocks in VODKA and [LarpCity](https://github.com/larpcity/larp/pull/4123).
- **[wh0am-i](https://github.com/skuza-oss/vodka/pull/1314)** contributed the design for retaining warm pipeline lists across configurations.
- **[borxR](https://github.com/skuza-oss/vodka/pull/1324)** contributed save read size checks.
- **[YCX81](https://github.com/skuza-oss/vodka/pull/1327)** contributed launcher diagnostics for fatal missing imports.
- **[CreativeNa](https://github.com/skuza-oss/vodka/issues/1323)** reported a compiler compatibility problem in two replacement shaders.
- **[VGLALALA](https://github.com/VGLALALA/vodka-rdna/pull/63)** identified five pixel shaders for the optional Radeon discard workaround.
- **[geektechniquestudios](https://github.com/larpcity/larp/pull/2998)** developed the fog tile bounds fix, ported to VODKA by **[rinsrevenge](https://github.com/skuza-oss/vodka/pull/404)**.
- **Darner**, by TrustNo1 and contributors, provided mouse and keyboard bindings, 1:1 mouse look, map and menu hooks, and post-processing shader/hook strips (`depth_of_field`, `vignette`, `aim_vignette`, `dark_edges`, originally by way of VIda and ZiZc3's VI-Patch) ported from `v2026.12.04.01`. Darner also provided the benchmark baseline. [Darner](https://git.gtahub.st/TrustNo1/Darner).
- **larp (CNF build)** and its contributors provided the direct source base for this fork. [CNF-larp-GTA-6](https://github.com/roystonfernz21/CNF-larp-GTA-6).
- **Community Enhanced larp** (`gamingwithhomie/larp`) and its contributors provided several ported correctness, stability, performance, and screen-effect toggles (save recovery, indirect-record validation, BC7 dictionary decoding, GPU buffer sync/readback, `Wait32BitValueX` mask, Chapter 1 hang fix, upload deduplication, VRAM/RT/query optimizations, and PR #591 screen-effect wiring). [gamingwithhomie/larp](https://github.com/gamingwithhomie/larp).
- **VI-Ultrawide**, by outcome, provides ultrawide and any-resolution support with a scaled HUD (v0.1.9, built in as `crates/larp-ultrawide`). [outcome/VI-Ultrawide](https://github.com/outcome/VI-Ultrawide).
- **Universal MFG-Unlocker** (`dashdogy/MFG-Unlocker`), downloaded on demand with pinned SHA-256 verification by the launcher and `scripts/get-runtimes.ps1`, unlocks native Streamline DLSS Frame Generation on RTX 20/30/40 GPUs. [dashdogy/MFG-Unlocker](https://github.com/dashdogy/MFG-Unlocker).
- **OceanDrive**, by SpaYco and contributors (GPL-3.0), provided async depth-tested geometry / depth-only / shadow / quad-mask PSO compilation, slow PSO stall diagnostics, Series S native TAAU upscaler fallback, and automatic NVIDIA shader-heap profile setup. [OceanDrive](https://oceanport.site/SpaYco/OceanDrive).
- **Upstream `larpcity/larp`** contributors (GPL-3.0-or-later) provided dozens of ported CPU/GPU/DXR/shader/correctness improvements integrated across `v0.3.0`–`v0.4.0` (including `#930`, `#1017`, `#1092`, `#1127`, `#1140`, `#1400`, `#1403`, `#1418`, `#1432`, `#1436`, `#1437`, `#1444`, `#1447`, `#1459`, `#1465`, `#1477`, `#1526`, `#1549`, `#1585`, `#1640`, `#1679`, `#1684`, `#1700`, `#1712`, `#1713`, `#1716`, `#1717`, `#1719`, `#1735`, `#1755`, `#1769`, `#1774`, `#1818`, `#1820`, `#1837`, `#1860`, `#1864`, `#1874`, `#1965`, `#2458`, `#3096`, `#3121`, `#3145`, `#3251`, `#3531`). [larpcity/larp](https://github.com/larpcity/larp).
- **GIMZZY** (`GimzzyLarpSrcV3.0.0`, GPL-3.0-or-later) provided the audio crackling fix suite (MMCSS `"Pro Audio"` + `THREAD_PRIORITY_TIME_CRITICAL`, x86_64 MXCSR FTZ+DAZ denormal flushing, 60 ms XMA decoded-ahead lead buffer, pooled XMA/Opus buffers, non-blocking refill, 50 ms dry-hold), RAM/VRAM leak & settle-hitch cures (`drivercache` NVIDIA DXCache working-set trimmer, `sweepfree`, `cardwait`, placed-view shape ring & descriptor normalization), GPU overlap/RT improvements (`sendprep`, `placeline`, `cullfirst`, `LARP_RT_FAST_TRACE`), and `larp-shader` passes (`meshexact`, `interphigh`, `f16native`).
- **DropItLikeItsHot** (`RicerBoy/DropItLikeItsHot`, GPL-3.0-or-later), **MiniXS** (`Androtim/MiniXS`, GPL-3.0-or-later), and **Boxon** (`CaullenOmdahl/Boxon`, GPL-3.0-or-later) provided `LARP_FILLED_LEVELS` (`#764`), the `descriptor::remake` / `with_host_or_pending` fixes (`#469`/`#471`), 64-way address-striped `watch.rs` + 4 KiB dirty tracking + 2 MiB `cold_skip` + hybrid `frame.rs` spin-sleep + dynamic MMCSS `"Games"` worker boost (`MiniXS #482`).
