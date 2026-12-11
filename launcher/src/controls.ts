import type { Definition, LaunchOptions, Paths, SettingsTab } from './types'

export interface PathFieldMeta {
  key: keyof Paths
  label: string
  shortLabel: string
  optional?: boolean
  advanced?: boolean
  ext?: string
  help: string
}

export const pathFields: PathFieldMeta[] = [
  {
    key: 'gameDir',
    label: '游戏目录',
    shortLabel: 'Game',
    help: '包含 game_scarlett_master.exe 的目录',
  },
  {
    key: 'larpExe',
    label: 'VODKA 内核（vodka.exe）',
    shortLabel: 'vodka.exe',
    ext: 'exe',
    help: 'vodka.exe 的路径',
  },
  {
    key: 'dataDir',
    label: '数据目录',
    shortLabel: 'Data',
    help: '存档和 settings.ini',
  },
  {
    key: 'cacheDir',
    label: '着色器缓存目录',
    shortLabel: 'Cache',
    help: '保存已编译的着色器与图形管线',
  },
  {
    key: 'bindings',
    label: '键鼠绑定',
    shortLabel: 'Bindings',
    optional: true,
    ext: 'ini',
    help: '可选的自定义 bindings.ini 文件',
  },
  {
    key: 'shaderReplace',
    label: '替换着色器目录',
    shortLabel: 'Shaders',
    optional: true,
    advanced: true,
    help: '留空将使用随附的 shader-replace 目录',
  },
]

export type LaunchControlType = 'segmented' | 'select' | 'toggle' | 'integer' | 'decimal' | 'dll'

export interface LaunchFieldMeta {
  key: keyof LaunchOptions
  label: string
  description: string
  control: LaunchControlType
  choices?: [string, string][]
  placeholder?: string
  unit?: string
  min?: number
  max?: number
}

const pairChoices = (...values: string[]): [string, string][] => values.map(v => [v, v])

export const launchFields: LaunchFieldMeta[] = [
  {
    key: 'console',
    label: '主机预设',
    description: 'Series S 占用的显存较少，Series X 使用更高的主机画质预设。',
    control: 'segmented',
    choices: [
      ['series-s', 'Series S'],
      ['series-x', 'Series X'],
    ],
  },
  {
    key: 'useMfgUnlocker',
    label: '内置 MFG-Unlocker',
    description: '为 RTX 20/30/40 启用 Streamline DLSS 原生帧生成（2×–4×）。',
    control: 'toggle',
  },
  {
    key: 'perfOverlay',
    label: '性能面板',
    description: '游戏内显示帧率、帧时间和显存占用。按 F9 切换。',
    control: 'toggle',
  },
  {
    key: 'dsTriggers',
    label: 'DualSense 自适应扳机',
    description: '把游戏的扳机阻力传到 DualSense 的 L2 和 R2，连接手柄后自动启用。有线和蓝牙均可使用。',
    control: 'toggle',
  },
  {
    key: 'dsTriggerStrength',
    label: '扳机力度',
    description: '调节按下 L2 和 R2 时的阻力。',
    control: 'select',
    choices: [
      ['strong', 'Strong (PS5)'],
      ['medium', 'Medium'],
      ['weak', 'Weak'],
      ['off', 'Off'],
    ],
  },
  {
    key: 'dsLightbar',
    label: '灯条',
    description: '选「随游戏变化」后，手柄灯条会随游戏变色。例如被警察追捕时会红蓝交替闪烁。',
    control: 'select',
    choices: [
      ['dynamic', 'Dynamic (game)'],
      ['off', 'Off'],
      ['blue', 'Blue'],
      ['red', 'Red'],
      ['amber', 'Amber'],
      ['magenta', 'Magenta'],
      ['white', 'White'],
    ],
  },
  {
    key: 'dsHaptics',
    label: 'DualSense 触觉反馈（USB）',
    description: '让 DualSense 播放游戏的触觉反馈。需要 USB 连接，手柄扬声器不会发声。',
    control: 'toggle',
  },
  {
    key: 'ultrawide',
    label: '超宽屏',
    description: '按显示器的超宽分辨率（如 21:9 或 32:9）渲染，同时调整界面位置。更多选项在 ultrawide/uw-options.ini。',
    control: 'toggle',
  },
  {
    key: 'allowTearing',
    label: '允许画面撕裂（VRR / 低延迟）',
    description: '允许 DXGI 以低延迟呈现，支持 G-SYNC / FreeSync。若在非 VRR 或混合显卡屏幕上看到横向撕裂，可关闭此项。',
    control: 'toggle',
  },
  {
    key: 'vsync',
    label: '垂直同步（VSync）',
    description: '让画面呈现与显示器刷新同步（间隔 1），消除撕裂。驱动支持时也适用于 DLSS 帧生成。',
    control: 'toggle',
  },
  {
    key: 'skipIntro',
    label: '跳过开场视频',
    description: '跳过开场标志，直接进入标题画面。',
    control: 'toggle',
  },
  {
    key: 'weatherFix',
    label: '动态天气修复（实验性）',
    description: '修复天气锁定无法解除、季节日程推进和第 0 天预报回绕的问题。默认关闭。',
    control: 'toggle',
  },
  {
    key: 'asyncCompute',
    label: '异步计算队列',
    description: '让计算任务在专用的 D3D12 计算队列上运行，以改善 1% 最低帧率。旧版驱动若出现显卡设备丢失崩溃，可关闭此项。',
    control: 'toggle',
  },
  {
    key: 'lazyPipelines',
    label: '按需编译图形管线',
    description: '按需编译，用于测试。平时建议关闭，避免在游戏中突然卡住几秒。',
    control: 'toggle',
  },
  {
    key: 'subrenderWorkers',
    label: '渲染线程数',
    description: '并行录制渲染指令的线程数，范围为 5 至 8。运行时会限制超出范围的值。',
    control: 'select',
    choices: pairChoices('5', '6', '7', '8'),
  },
  {
    key: 'dlssPreset',
    label: 'DLSS 渲染预设',
    description: '选择 DLSS 使用的模型预设。自动使用 K。',
    control: 'select',
    choices: [['default', 'Default (K)'], ...pairChoices('M', 'L', 'K', 'J', 'E', 'D', 'C', 'B', 'A')],
  },
  {
    key: 'dlssInt8',
    label: 'DLSS INT8 加速（RTX 20/30）',
    description: '仅适用于 RTX 20/30。自动模式加速光线重建和 DLSS 性能档；M/L 会对其他画质档也使用 INT8。启用 MFG 时，由 INT8 组件负责帧生成，避免同时加载两个组件导致崩溃。',
    control: 'select',
    choices: [
      ['off', 'Off (Stock FP16)'],
      ['auto-precision', 'Auto · Precision (INT8)'],
      ['auto-performance', 'Auto · Performance (INT8 2:4)'],
      ['m-int8', 'Preset M · Precision (INT8)'],
      ['m-perf', 'Preset M · Performance (INT8 2:4)'],
      ['l-int8', 'Preset L · Precision (INT8)'],
      ['l-perf', 'Preset L · Performance (INT8 2:4)'],
    ],
  },
  {
    key: 'mipBias',
    label: '纹理 MIP 偏移',
    description: '调整纹理采样的精细程度。负值更锐利，也可能让远处纹理更容易闪烁。',
    control: 'decimal',
    placeholder: 'Auto',
  },
  {
    key: 'streamBudget',
    label: '纹理加载预算',
    description: '限制游戏用于加载纹理和场景模型的内存。留空由 VODKA 自动分配。',
    control: 'integer',
    min: 1,
    placeholder: 'Default',
    unit: 'MB',
  },
  {
    key: 'cardBudget',
    label: '显存预算',
    description: '限制 VODKA 可以分配的显存。留空由 VODKA 自动管理。',
    control: 'integer',
    min: 1,
    placeholder: 'Default',
    unit: 'MB',
  },
  {
    key: 'dstorageCacheGb',
    label: 'DirectStorage 缓存上限',
    description: 'DirectStorage 在硬盘上保留的解压数据量上限。',
    control: 'integer',
    min: 0,
    placeholder: '256',
    unit: 'GB',
  },
  {
    key: 'mfgUnlocker',
    label: '自定义 MFG-Unlocker DLL',
    description: '指定另一个 MFG-Unlocker DLL。留空使用随附并经过校验的版本。',
    control: 'dll',
  },
  {
    key: 'ultimateEdition',
    label: '终极版',
    description: '终极版附加内容的授权选项（9PN4LLBR8RCH）。',
    control: 'toggle',
  },
  {
    key: 'viceCityPack',
    label: '罪城内容包',
    description: '罪城内容包的授权选项（9PLVSSH8849X）。',
    control: 'toggle',
  },
]

export const settingsTabs: { id: SettingsTab; label: string }[] = [
  { id: 'graphics', label: '画面' },
  { id: 'upscaling', label: '超分辨率与帧生成' },
  { id: 'keybinds', label: '键位' },
  { id: 'game', label: '游戏与路径' },
  { id: 'advanced', label: '高级' },
]

export interface KeybindActionMeta {
  key: string
  label: string
  pad: string
  description: string
}

export interface KeybindGroupMeta {
  title: string
  collapsible?: boolean
  actions: KeybindActionMeta[]
}

export const sprintModeOptions: SegmentedOption[] = [
  { value: 'tap', label: '轻按 A' },
  { value: 'holda', label: '长按 A' },
  { value: 'click', label: '按下左摇杆' },
  { value: 'hold', label: '长按左摇杆' },
]

export const promptStyleOptions: SegmentedOption[] = [
  { value: 'auto', label: '自动（PC）' },
  { value: 'keys', label: '键鼠键位' },
  { value: 'xbox', label: 'Xbox' },
  { value: 'playstation', label: 'PlayStation' },
]

export const autoCenterOptions: SegmentedOption[] = [
  { value: 'auto', label: '自动（1.5 秒）' },
  { value: 'off', label: '关闭' },
  { value: 'on', label: '原版' },
]

export const keybindGroups: KeybindGroupMeta[] = [
  {
    title: '原生 PC 操作',
    actions: [
      { key: 'Headlights', label: '车灯', pad: 'Native', description: '默认 H。开关车灯时不会触发蹲下。' },
      { key: 'QuickThrow', label: '快速投掷／引爆', pad: 'Native', description: '默认 G。瞄准时投掷当前投掷物，也可引爆已放置的炸药。' },
      { key: 'SwitchShoulder', label: '切换左右肩视角', pad: 'Native', description: '默认 X。瞄准时在左肩和右肩视角之间切换。' },
      { key: 'Dive', label: '潜水', pad: 'Native', description: '默认 Ctrl。游泳时下潜。' },
      { key: 'VehicleAim', label: '车内或船上瞄准', pad: 'Native', description: '默认鼠标右键。开车或开船时举枪瞄准。' },
      { key: 'Focus', label: '专注／特殊能力', pad: 'LS+RS', description: '默认 Caps Lock 或鼠标侧键 4。触发专注或角色特殊能力。' },
    ],
  },
  {
    title: '载具与飞行器',
    actions: [
      { key: 'Handbrake', label: '手刹', pad: 'Car A', description: '驾驶汽车时拉手刹。空格在步行和开船时仍用于跳跃。' },
      { key: 'AircraftYawLeft', label: '飞行器向左偏航', pad: 'Air X', description: '默认 Q。驾驶飞机、直升机或飞艇时让机头向左转。' },
      { key: 'AircraftYawRight', label: '飞行器向右偏航', pad: 'Air B', description: '默认 E。驾驶飞机、直升机或飞艇时让机头向右转。' },
    ],
  },
  {
    title: '移动与冲刺',
    actions: [
      { key: 'MoveUp', label: '向前移动／加速', pad: 'LS Up', description: '向前走、跑，或给载具加速。' },
      { key: 'MoveDown', label: '向后移动／刹车', pad: 'LS Down', description: '后退，或让载具刹车、倒车。' },
      { key: 'MoveLeft', label: '向左移动／左转', pad: 'LS Left', description: '向左横移，或驾驶载具左转。' },
      { key: 'MoveRight', label: '向右移动／右转', pad: 'LS Right', description: '向右横移，或驾驶载具右转。' },
      { key: 'Sprint', label: '自动冲刺键（可选）', pad: 'Sprint', description: '可额外绑定一个自动冲刺键。经典布局下，Shift 已可用来冲刺。' },
    ],
  },
  {
    title: '战斗与动作',
    actions: [
      { key: 'RT', label: '开火／攻击', pad: 'RT', description: '徒步或驾驶载具时开火。' },
      { key: 'LT', label: '瞄准／刹车', pad: 'LT', description: '徒步时瞄准，在电影镜头模式下降低速度。' },
      { key: 'A', label: '跑步／冲刺／确认', pad: 'A', description: '经典布局下按住 Shift 跑步或冲刺，菜单里按 Enter 确认。' },
      { key: 'B', label: '换弹／取消／近战', pad: 'B', description: '换弹、近战，或返回上一级菜单。' },
      { key: 'X', label: '跳跃／攀爬／驾船起跳', pad: 'X', description: '跳跃、攀爬、驾船起跳，或启用电影镜头自动驾驶。' },
      { key: 'Y', label: '进入／离开载具', pad: 'Y', description: '上车、抢车或下车。' },
      { key: 'LB', label: '武器轮盘', pad: 'LB', description: '按住 Tab 呼出武器轮盘。用鼠标选择，滚轮切换同类武器。' },
      { key: 'RB', label: '掩护／车上开火', pad: 'RB', description: '徒步时进入掩体，驾驶载具时开火。' },
      { key: 'LS', label: '蹲下／喇叭／起落架', pad: 'LS', description: '徒步时蹲下，开车时按喇叭，飞行时收放起落架。' },
      { key: 'RS', label: '向后看', pad: 'RS', description: '步行或开车时回头看。默认 C 或鼠标中键。' },
    ],
  },
  {
    title: '菜单与方向键',
    actions: [
      { key: 'Menu', label: '暂停菜单', pad: 'Menu', description: '打开暂停菜单和地图。' },
      { key: 'View', label: '切换视角', pad: 'View', description: '切换镜头距离和第一人称视角。' },
      { key: 'DpadUp', label: '方向键上／手机', pad: 'D-Up', description: '打开手机，在菜单中向上选择。' },
      { key: 'DpadDown', label: '方向键下', pad: 'D-Down', description: '打开角色轮盘或缩放小地图。' },
      { key: 'DpadLeft', label: '方向键左', pad: 'D-Left', description: '触发左侧情境操作或控制电台。' },
      { key: 'DpadRight', label: '互动／方向键右', pad: 'D-Right', description: '与角色或物品互动、打开同伴菜单，也可作为车灯备用键。' },
    ],
  },
  {
    title: '小游戏右摇杆控制',
    collapsible: true,
    actions: [
      { key: 'RightStickMouse', label: '按住以鼠标模拟右摇杆', pad: '360° RS', description: '在车辆搭线、开锁或钓鱼时，按住 Alt 用鼠标模拟右摇杆。识别到相应小游戏时也可自动启用。' },
      { key: 'LookUp', label: '右摇杆向上', pad: 'RS Up', description: '用键盘代替右摇杆向上，默认 I。' },
      { key: 'LookDown', label: '右摇杆向下', pad: 'RS Down', description: '用键盘代替右摇杆向下，默认 K。' },
      { key: 'LookLeft', label: '右摇杆向左', pad: 'RS Left', description: '用键盘代替右摇杆向左，默认 J。' },
      { key: 'LookRight', label: '右摇杆向右', pad: 'RS Right', description: '用键盘代替右摇杆向右，默认 L。' },
    ],
  },
]

/** Player-facing primary Graphics tab fields (in clean player priority order). */
export const graphicsTabFields: string[] = [
  'console',
  'display_mode',
  'hdr',
  'resolution',
  'ultrawide',
  'allowTearing',
  'vsync',
  'frame_rate',
  'texture_detail',
  'gamma',
  'perfOverlay',
]

/** DualSense options shown on the Controls page. */
export const dualsenseFields: string[] = ['dsTriggers', 'dsTriggerStrength', 'dsLightbar', 'dsHaptics']

/** Post-processing & screen effect toggles shown under Graphics. */
export const postfxFields: string[] = [
  'motion_blur',
  'depth_of_field',
  'vignette',
  'aim_vignette',
  'dark_edges',
  'heat_haze',
]

/** World detail & population: lower to cut CPU load in the city (applied live). */
export const worldFields: string[] = ['draw_scale', 'crowd_density', 'traffic_density']

/** Dedicated Upscaling & Frame Gen tab fields. */
export const upscalingTabFields: string[] = [
  'upscaler',
  'upscaler_mode',
  'dlssPreset',
  'ray_reconstruction',
  'dlssInt8',
  'upscaler_sharpening',
  'upscaler_sharpener',
  'frame_generation',
  'frame_generator',
  'useMfgUnlocker',
  'reflex',
]

/** Game & everyday paths tab (launch preference + core user directories). */
export const gameTabLaunchFields: string[] = ['skipIntro', 'weatherFix']
export const gameTabPathKeys: (keyof Paths)[] = ['gameDir', 'larpExe', 'dataDir', 'cacheDir', 'bindings']

/** Advanced tuning fields moved cleanly out of everyday tabs. */
export const advancedEngineFields: string[] = [
  'asyncCompute',
  'lazyPipelines',
  'subrenderWorkers',
  'mipBias',
  'streamBudget',
  'cardBudget',
  'dstorageCacheGb',
  'scaling_mode',
  'taa',
  'motion_blur_limit',
  'motion_blur_scale',
  'sync_interval',
]

export const advancedOverrideFields: string[] = ['mfgUnlocker', 'ultimateEdition', 'viceCityPack']

/** Friendly player-facing description overrides for common settings.ini fields. */
export const friendlyDescriptions: Record<string, string> = {
  display_mode: '无边框模式铺满屏幕，并可快速 Alt+Tab 切换。窗口模式可拖动。按 Alt+Enter 可切换。',
  hdr: 'HDR10 输出（BT.2020 PQ）。需在 HDR 显示器上开启 Windows HDR，否则使用 SDR。下次启动时生效。',
  resolution: '输出分辨率。',
  frame_rate: '基础渲染帧率上限，可选 20、30、40 或 60 FPS。',
  upscaler: '以较低的内部分辨率渲染，再用 DLSS、FSR 或 XeSS 放大。',
  upscaler_mode: '质量越高，实际渲染的像素越多。性能模式可提高帧率。原生 / DLAA 以全分辨率渲染，仅在 Series X 预设可用，显存占用也更高。',
  ray_reconstruction: '用 DLSS 光线重建（预设 F）替换默认光追降噪。需要在运行库中安装 nvngx_dlssd.dll。',
  upscaler_sharpening: '超分辨率之后的锐化强度。DLSS 支持 RCAS 和 CAS，FSR 使用内置 RCAS。',
  upscaler_sharpener: 'DLSS 锐化滤镜。RCAS 可减轻边缘光晕和光追颗粒感，CAS 可增强局部对比度。',
  frame_generation: '在实际渲染帧之间插帧。FSR 支持 2×，XeSS 在 NVIDIA / AMD 上支持 2×，在 Intel Arc 上最高支持 4×。',
  frame_generator: 'DLSS 通过 NVIDIA Streamline 支持 2× 至 4×。FSR 支持 2×。XeSS 在 NVIDIA / AMD 上支持 2×，在 Intel Arc 上最高支持 4×。',
  reflex: '降低操作延迟，开启 DLSS 帧生成时尤其有用。',
  texture_detail: '降低纹理细节可节省显存，适用于 8 GB 显卡。',
  motion_blur: '控制镜头和物体的动态模糊。',
  depth_of_field: '实验选项。关闭后可让远处景物和背景保持清晰，下次启动时生效。',
  vignette: '实验选项。关闭后可移除暗角，下次启动时生效。',
  aim_vignette: '实验选项（游戏 1.0.2.1）。关闭后可移除瞄准或高速驾驶时的额外暗角。',
  dark_edges: '实验选项。关闭后可减轻屏幕边缘的阴影，出现块状瑕疵时可重新开启。',
  heat_haze: '实验选项。关闭后可跳过热浪扭曲，保留天空和大气效果。',
  draw_scale: '实时调整物体和草地的绘制距离。低于 100% 可减少城区的 CPU 绘制调用。',
  crowd_density: '实时调整生成的行人数量。降低密度可减少 CPU 的 AI 运算和绘制负载。',
  traffic_density: '实时调整道路车辆和停放车辆数量。降低密度可减少 CPU 的模拟和绘制负载。',
  gamma: '显示亮度曲线。自动使用主机默认值（2.40）。',
}

export interface SegmentedOption {
  value: string
  label: string
  matches?: string[]
  disabled?: boolean
  title?: string
}

export const segmentedTitleControls: Record<string, SegmentedOption[]> = {
  display_mode: [
    { value: 'default', label: '无边框', matches: ['default', 'borderless'] },
    { value: 'windowed', label: '窗口' },
  ],
  hdr: [
    { value: 'default', label: '关闭', matches: ['default', 'off'] },
    { value: 'on', label: '开启' },
  ],
  frame_rate: [
    { value: 'default', label: '自动' },
    { value: '20', label: '20' },
    { value: '30', label: '30' },
    { value: '40', label: '40' },
    { value: '60', label: '60' },
  ],
  upscaler: [
    { value: 'default', label: '自动' },
    { value: 'off', label: '关闭' },
    { value: 'dlss', label: 'DLSS' },
    { value: 'fsr', label: 'FSR' },
    { value: 'xess', label: 'XeSS' },
  ],
  ray_reconstruction: [
    { value: 'off', label: '关闭', matches: ['default', 'off'] },
    { value: 'on', label: '开启' },
  ],
  upscaler_sharpener: [
    { value: 'default', label: 'RCAS', matches: ['default', 'rcas'] },
    { value: 'cas', label: 'CAS' },
  ],
  frame_generation: [
    { value: 'default', label: '关闭', matches: ['default', 'off'] },
    { value: '2x', label: '2×' },
    { value: '3x', label: '3×' },
    { value: '4x', label: '4×' },
  ],
  frame_generator: [
    { value: 'default', label: '自动' },
    { value: 'dlss', label: 'DLSS' },
    { value: 'fsr', label: 'FSR' },
    { value: 'xess', label: 'XeSS' },
  ],
  reflex: [
    { value: 'default', label: '自动' },
    { value: 'off', label: '关闭' },
    { value: 'on', label: '开启' },
    { value: 'boost', label: '增强' },
  ],
  texture_detail: [
    { value: 'default', label: '完整', matches: ['default', 'full'] },
    { value: '1 level down', label: '−1 Level' },
    { value: '2 levels down', label: '−2 Levels' },
  ],
  taa: [
    { value: 'default', label: '自动' },
    { value: '0', label: 'Off (0)' },
    { value: '1', label: '1' },
    { value: '2', label: '2' },
  ],
  motion_blur: [
    { value: 'default', label: '自动' },
    { value: 'off', label: '关闭' },
    { value: 'on', label: '开启' },
  ],
}

export function isBinarySwitchDef(def: Definition): boolean {
  return def.choices.length === 2 && def.choices[0] === 'off' && def.choices[1] === 'on'
}

export function advancedGroup({ key }: Definition): string {
  if (key.includes('shadow') || key.startsWith('rt_') || key === 'bvh_quality') return 'Shadows & Ray Tracing'
  if (
    /(lighting|illumination|transmission|subsurface|volumetrics|lens_flares|timecycle)/.test(key) &&
    !key.startsWith('water_')
  ) {
    return 'Lighting & Global Illumination'
  }
  if (/(water|mirror|reflection|ssro)/.test(key)) return 'Water & Reflections'
  if (key.startsWith('vehicle_') || key.startsWith('ped_')) return 'World, Vehicles & Peds'
  if (/(lod|texture|tex_|mip|cull|imposter)/.test(key) && !key.startsWith('weapon_')) return 'LOD & Streaming'
  return 'World, Vehicles & Peds'
}

export const advancedGroups = [
  'Shadows & Ray Tracing',
  'Lighting & Global Illumination',
  'Water & Reflections',
  'LOD & Streaming',
  'World, Vehicles & Peds',
]

export const runtimeHighlights: Record<string, string> = {
  agility: 'Core D3D12',
  sdl: 'Window & Input',
  dlss: 'RTX Upscaling',
  'dlss-rr': 'RTX Ray Reconstruction',
  'dlss-int8': 'RTX 20/30 INT8 Acceleration',
  fsr: 'Universal FSR',
  xess: 'Intel XeSS 超分辨率与帧生成',
  streamline: 'DLSS Frame Gen + Reflex',
  mfg: 'RTX 20/30/40 DLSS FG Unlocker',
}

/* Crisp 1.5px stroke monochrome SVG icons (100% inline, CSP 'self' compliant) */
export const icons = {
  setup: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M8 1.8 13.2 4v3.6c0 3.1-2.2 5.6-5.2 6.6-3-1-5.2-3.5-5.2-6.6V4L8 1.8Z"/><path d="m5.6 8 1.7 1.7 3.2-3.4"/></svg>`,
  brand: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" aria-hidden="true"><rect x="3" y="3" width="18" height="18" rx="3"/><path d="M7.5 7.5 12 16.5l4.5-9" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
  play: `<svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M4.2 2.8a.6.6 0 0 1 .9-.52l8.1 4.8a.6.6 0 0 1 0 1.04l-8.1 4.8a.6.6 0 0 1-.9-.52V2.8Z"/></svg>`,
  stop: `<svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><rect x="3.5" y="3.5" width="9" height="9" rx="1.2"/></svg>`,
  shaders: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M8 2.2 13.5 5.4v5.2L8 13.8 2.5 10.6V5.4L8 2.2Z"/><path d="M2.5 5.4 8 8.6l5.5-3.2M8 8.6v5.2"/></svg>`,
  settings: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" aria-hidden="true"><path d="M2.5 4.2h11M2.5 8h11M2.5 11.8h11"/><circle cx="5.5" cy="4.2" r="1.5" fill="var(--bg-elevated)"/><circle cx="10.5" cy="8" r="1.5" fill="var(--bg-elevated)"/><circle cx="6.8" cy="11.8" r="1.5" fill="var(--bg-elevated)"/></svg>`,
  runtimes: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M8 2 13.5 5 8 8 2.5 5 8 2Z"/><path d="M2.5 8 8 11l5.5-3"/><path d="M2.5 11 8 14l5.5-3"/></svg>`,
  console: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="2" y="2.5" width="12" height="11" rx="1.8"/><path d="M4.8 6.4 7 8.4l-2.2 2M8.4 10.4h2.8"/></svg>`,
  palette: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" aria-hidden="true"><circle cx="8" cy="8" r="5.8"/><path d="M8 2.2a5.8 5.8 0 0 1 0 11.6V2.2Z" fill="currentColor"/></svg>`,
  search: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" aria-hidden="true"><circle cx="7.2" cy="7.2" r="4.5"/><path d="m10.8 10.8 2.8 2.8"/></svg>`,
  revert: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 5.5H10a3.5 3.5 0 1 1 0 7H6.5"/><path d="M6.2 3.2 3.8 5.5l2.4 2.3"/></svg>`,
  folder: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M2 4.2A1.2 1.2 0 0 1 3.2 3h3l1.3 1.5h5.3A1.2 1.2 0 0 1 14 5.7v6.1a1.2 1.2 0 0 1-1.2 1.2H3.2A1.2 1.2 0 0 1 2 11.8V4.2Z"/></svg>`,
  copy: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="5.5" y="5.5" width="8" height="8" rx="1.2"/><path d="M10.5 5.5V3.7A1.2 1.2 0 0 0 9.3 2.5H3.7a1.2 1.2 0 0 0-1.2 1.2v5.6a1.2 1.2 0 0 0 1.2 1.2h1.8"/></svg>`,
  check: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m3.5 8.4 3 3 6-6.4"/></svg>`,
  shieldCheck: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M8 2 13 4v4c0 3.1-2.1 5.1-5 6-2.9-.9-5-2.9-5-6V4l5-2Z"/><path d="m5.8 8.1 1.5 1.5 3.1-3.3"/></svg>`,
  chevron: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m4.5 6.2 3.5 3.6 3.5-3.6"/></svg>`,
  close: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" aria-hidden="true"><path d="m4.2 4.2 7.6 7.6M11.8 4.2l-7.6 7.6"/></svg>`,
  spark: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M8 2.2v11.6M2.2 8h11.6M4.2 4.2l7.6 7.6M11.8 4.2l-7.6 7.6"/></svg>`,
  refresh: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M13 8a5 5 0 1 1-1.3-3.4L13 6"/><path d="M13 2.8V6H9.8"/></svg>`,
  download: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M8 2.5v7.8M5 7.5 8 10.6l3-3.1M3 13h10"/></svg>`,
  upload: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M8 10.5V2.7M5 5.6 8 2.5l3 3.1M3 13h10"/></svg>`,
  info: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" aria-hidden="true"><circle cx="8" cy="8" r="5.8"/><path d="M8 7.3v3.5"/><circle cx="8" cy="5.1" r=".6" fill="currentColor" stroke="none"/></svg>`,
  arrowRight: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M3.5 8h9M8.8 4.2 12.5 8l-3.7 3.8"/></svg>`,
  chat: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M1.8 3.6A1.4 1.4 0 0 1 3.2 2.2h6.2a1.4 1.4 0 0 1 1.4 1.4v3.8a1.4 1.4 0 0 1-1.4 1.4H5.6L3.2 10.6V8.8A1.4 1.4 0 0 1 1.8 7.4V3.6Z"/><path d="M12.6 5.6h.2a1.4 1.4 0 0 1 1.4 1.4v3.6a1.4 1.4 0 0 1-1.4 1.4v1.8l-2.4-1.8H7.8a1.4 1.4 0 0 1-1.3-.9"/></svg>`,
  kofi: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M2.2 4.4h9v5.2a3 3 0 0 1-3 3h-3a3 3 0 0 1-3-3V4.4Z"/><path d="M11.2 5.6h.9a1.9 1.9 0 0 1 0 3.8h-1"/><path d="M6.7 10.2S4.6 9 4.6 7.6a1.05 1.05 0 0 1 2.1-.4 1.05 1.05 0 0 1 2.1.4c0 1.4-2.1 2.6-2.1 2.6Z" fill="currentColor" stroke="none"/></svg>`,
  winMin: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" aria-hidden="true"><path d="M3.5 8.5h9"/></svg>`,
  winMax: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.35" aria-hidden="true"><rect x="3.5" y="3.5" width="9" height="9" rx="1"/></svg>`,
  winRestore: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.35" aria-hidden="true"><rect x="3.2" y="5" width="7.8" height="7.8" rx="1"/><path d="M5.5 5V3.8a1 1 0 0 1 1-1h5.8a1 1 0 0 1 1 1v5.8a1 1 0 0 1-1 1H11"/></svg>`,
  winClose: `<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.45" stroke-linecap="round" aria-hidden="true"><path d="m4 4 8 8M12 4l-8 8"/></svg>`,
}
