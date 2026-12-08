# harmony-splash-mask · 鸿蒙启动页（整图无缝 · 冷启动零白屏）

uni-app（Vue3）打 **HarmonyOS NEXT** App 时，冷启动链路「系统门帘移除 → webview 首帧 → 页面渲染」会出现多段白屏、闪动。本插件把它做成一个**启动页**能力：你配置**一张启动图**或**一套渐变+logo+文案**，插件用**原生 ArkUI 全屏子窗口**渲染启动页，并无缝衔接「系统门帘 → 原生启动页 → App 首屏」——顺带彻底治理冷启动白屏。首屏就绪后信号驱动淡出销毁，支持最短展示时长与超时兜底。模式、配色、文案、图标尺寸/资源、淡出/兜底时长全部参数化，换图换主题无需改代码。

## 两种启动页模式

| 模式 | 配置 | 衔接效果 | 适合 |
|---|---|---|---|
| **整图 `image`（默认）** | 一张全屏启动图（即系统门帘 `startIcon`） | 门帘↔遮罩**逐像素重合、零跳动**（同图同几何变换、不缩放） | 有美术出图、追求极致无缝 |
| **组合 `composed`** | 渐变背景 + 顶部图标 + 底部文案 | 背景铺满物理屏，门帘↔遮罩轻微色差 | 没有整图、想快速配色 |

## 平台支持

| 平台 | 支持 |
|---|---|
| Android / iOS | 不支持（也无此问题）；调用处须 `#ifdef APP-HARMONY` 隔离 |
| HarmonyOS NEXT | ✅ 支持（API ≥ 12，HBuilderX / uni-app ≥ 4.31） |
| H5 / 小程序 | 不支持（无此概念） |

## 功能特性

- **启动页 + 零白屏一体**：原生全屏子窗口既是漂亮启动页，又盖住 webview 冷启空档。
- **整图无缝（默认）**：与系统门帘共用同一 `startIcon`，运行时同步读原图像素尺寸、按 `px2vp` 居中不缩放（`Fill`），任意宽高比逐像素重合、门帘移除零跳动；`syncLoad` 首帧即全显。
- **组合式跨机型不变形**：背景层 `expandSafeArea` 铺满整物理屏（含状态栏/导航条下方）盖住白屏；内容层不扩安全区自动避开刘海/导航条，图标固定 vp、`layoutWeight` 按比例定位，任意宽高比不拉伸不跳动。
- **最短展示时长 `minShowMs`**：首帧信号早到也至少展示这么久再淡出，避免启动页一闪而过。
- **参数化**：`mode`、`baseColor`、渐变顶/底色、标题文案与颜色字号、图标尺寸与 rawfile 资源、`minShowMs`、淡出时长、兜底超时全部可配（`SplashConfig`）。
- **幂等 + 兜底**：撤除多次调用只生效一次；JS 信号丢失时超时自动撤，绝不困住用户。
- **跨端隔离**：`closeHarmonySplash` 在非鸿蒙端为 no-op，可无条件调用。

## 快速上手

### 1) 安装

HBuilderX 从插件市场导入，或将 `uni_modules/harmony-splash-mask` 拷入工程 `src/uni_modules/`。

### 2) 合入原生建窗（必做一次，见 native-integration/README.md）

冷启动建窗时机敏感、UTS 层拿不到 `WindowStage`，需在宿主鸿蒙工程 `EntryAbility.onWindowStageCreate` 里、
`super` 之前调用 `openHarmonySplash`。详见 [`native-integration/README.md`](./native-integration/README.md)。

> ⚠ 完成本步（及 main_pages 注册、startIcon 换图）之前，运行 demo **看不到启动页效果**——只会是系统默认门帘。
> 合入落在 HBuilderX 生成的 DevEco 工程目录（`unpackage/dist/dev/app-harmony`）；**打包发布走的是另一个
> `unpackage/dist/build/app-harmony` 全新工程，需把合入再做一遍**，细节见 native-integration/README ★ 节。

```ts
// entry/src/main/ets/entryability/EntryAbility.ets
onWindowStageCreate(windowStage: window.WindowStage): void {
  openHarmonySplash(windowStage, this.context);   // ★ 早于 super；默认整图模式
  super.onWindowStageCreate(windowStage);
  startMainBgFallback(windowStage);
}
```

想用组合式启动页，传配置：

```ts
openHarmonySplash(windowStage, this.context, {
  ...DEFAULT_SPLASH_CONFIG,
  mode: 'composed',
  gradTopColor: '#FF2C8FD6',
  gradBottomColor: '#FF0E4C77',
  titleText: 'Harmony 鸿蒙原生系统',
  logoRawfile: 'splash_logo.png'
});
```

### 3) 首屏就绪时撤遮罩（前端）

```vue
<script setup lang="ts">
import { onReady } from '@dcloudio/uni-app'
// #ifdef APP-HARMONY
import { closeHarmonySplash } from '@/uni_modules/harmony-splash-mask'
// #endif

onReady(() => {
  // #ifdef APP-HARMONY
  closeHarmonySplash(250)   // 首页关键内容上屏后再撤，避免撤早露白
  // #endif
})
</script>
```

多页竞速（未登录→登录页、已登录→首页）：两条路径各自调用 `closeHarmonySplash(...)`，插件内 once 守卫保证只撤一次。

本仓库自带 demo 工程，`npm i && npm run build:app-harmony` 即可生成 www 资源；完整 DevEco 工程用 HBuilderX「运行到 HarmonyOS」生成。

## API

### closeHarmonySplash(delayMs?: number): void

通知原生撤掉启动遮罩（首屏就绪时调用）。

- `delayMs`：可选延时（ms），覆盖首页图片/组件上屏窗口，避免撤早露白。
- 幂等：本进程仅生效一次；超时兜底会覆盖"忘记调用"的场景。
- 非鸿蒙端：本插件仅编译鸿蒙实现，**调用处须以 `#ifdef APP-HARMONY` 包裹**（见快速上手第 3 步）；鸿蒙端若未合入原生建窗，发信号也无害（无遮罩可撤）。

### resetHarmonySplashGuard(): void

重置一次性守卫（特殊复用/调试场景）。

## 配置项（SplashConfig，native-integration/SplashConfig.ets）

| 字段 | 默认值 | 说明 |
|---|---|---|
| `windowName` | `qnl_splash` | 子窗口名，需与遮罩页 `SPLASH_WINDOW_NAME` 一致 |
| `pagePath` | `pages/SplashWindowPage` | loadContent 路径，需与 main_pages 注册一致 |
| `mode` | `image` | `image`=整图无缝（共用门帘 startIcon）；`composed`=渐变+logo+文案 |
| `baseColor` | `#FF2C8FD6` | 基色（ARGB）：子窗底色 + 主窗兜底 + 整图模式图外留边，宜与门帘底色一致 |
| `minShowMs` | `800` | 启动页最短展示时长（ms），信号早到也等满再淡出 |
| `safetyTimeoutMs` | `4000` | JS 信号丢失时兜底自动撤遮罩 |
| `fadeDurationMs` | `160` | 撤遮罩淡出时长（Curve.EaseIn） |
| `gradTopColor` | `#FF2C8FD6` | （composed）渐变顶色（ARGB） |
| `gradBottomColor` | `#FF0E4C77` | （composed）渐变底色（ARGB） |
| `titleText` | `Harmony 鸿蒙原生系统` | （composed）底部标题文案 |
| `titleColor` | `#FFFFFFFF` | （composed）标题颜色（ARGB） |
| `titleFontSize` | `22` | （composed）标题字号（fp） |
| `iconSizeVp` | `128` | （composed）顶部图标边长（vp，固定不随屏幕缩放） |
| `logoRawfile` | `splash_logo.png` | （composed）顶部图标，放宿主 `entry/src/main/resources/rawfile/`；`$rawfile` 运行期解析，缺文件不报错 |

## 注意事项

1. **建窗必须早于 `super.onWindowStageCreate`**，否则门帘已移除、遮罩未就绪，仍会白闪。
2. **整图模式（image）**：启动图即系统门帘 `startIcon`（`$r('app.media.startIcon')`，`$r` 只接受字面量）——换图=替换该 media 资源；宿主须存在 `app.media.startIcon`，否则请把门帘资源命名对齐或改用 composed 模式。
3. **组合模式（composed）**：把 `native-integration/resources/rawfile/splash_logo.png` 拷进宿主 `entry/src/main/resources/rawfile/`；换图标=替换该 png 或改 `logoRawfile`，缺文件仅不显示、不报错。
4. **改 `SplashConfig` 的 windowName/pagePath 时**，需与遮罩页 `SPLASH_WINDOW_NAME`/ main_pages 注册同步（见 native-integration/README.md 一致性约束）。
5. 鸿蒙只有本地打包，原生改动**随 HAP 编译生效，WGT 热更新 / 替换 www 无效**，改后须重新构建安装。
6. **整图模式最无缝**：门帘与遮罩共用同一 `startIcon`、同几何变换 → 逐像素重合；组合模式因系统门帘只能纯色底+图标，与渐变遮罩间可能有轻微色差，把门帘底色 `start_window_background` 对齐 `baseColor` 可减小。
7. **HBuilderX dev 工程（基类 `UniEntryAbilityDev`）脱离 HBuilderX 独立冷启动时**，须在 `super.onWindowStageCreate` 后手动 `openUniApp(appId)`，否则页面永不加载、看似"卡在启动页"（详见 native-integration/README.md ★ 节）。

## 已知边界

- 整图模式的无缝度取决于宿主门帘确为 `app.media.startIcon`；若宿主用了别的资源名，需替换资源或改 composed。
- 本插件治理**白屏/闪动**并美化启动体验，但不缩短总启动耗时；门帘期（进程 + uni runtime 首帧）与 webview 冷启属硬件固有成本。

## FAQ

- **能不能只引 npm/uni_modules、完全不碰原生？** 只能得到"较晚建窗"的效果，门帘移除→建窗之间的白闪竞态会回来，失去核心价值。真正零白屏需第 2 步的原生建窗。这也是本插件附带 `native-integration` 的原因。
- **和系统 splashscreen（manifest app-plus.splashscreen）什么关系？** 系统 `startWindow` 是冷启动第一帧（整图模式即复用它的 startIcon）；本插件在其移除后接力，把同一张启动图（或组合设计）延续到 App 首帧就绪，做到全程无缝。

## 许可证

MIT
