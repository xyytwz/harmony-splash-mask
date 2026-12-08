# native-integration 接入指南（高保真子窗口路径）

> 为什么需要它：启动页必须赶在系统门帘移除前用 `WindowStage.createSubWindow` 建窗，而 UTS 插件层拿不到
> `onWindowStageCreate`/`WindowStage`，所以建窗只能在宿主鸿蒙工程的 `EntryAbility` 完成。撤除则由插件
> `closeHarmonySplash()` 写 AppStorage 即可，无需再改原生。
> 鸿蒙只有本地打包：HBuilderX「运行到 HarmonyOS」/`uni build -p app-harmony` 会生成 DevEco 工程，下面改动都落在那个工作区里、随 HAP 编译，
> **WGT 热更新 / 替换 www 无效**。

## ★ 合入哪个工程：dev 与 build 是两个独立目录，各合一次

- 运行调试：`unpackage/dist/dev/app-harmony`（HBuilderX「运行到 HarmonyOS」生成/复用）。
- 打包发布：`unpackage/dist/build/app-harmony`（`uni build -p app-harmony` 生成）——**全新目录，不会带上你在 dev 里的改动**，
  须把本 README 的全部合入（3 个 .ets、main_pages、EntryAbility、startIcon/底色）在 build 工程再做一遍，然后 DevEco assembleHap 签名出包。
- HBuilderX 增量运行会复用 dev 工程、不覆盖你改过的 entry 源文件；但**删除 unpackage、或触发全量重生成后需重新合入**。
  建议：合入完成即在 DevEco 里把该工程纳入版本管理（或保存 patch），重生成后快速恢复。

## 两种启动页模式（`SplashConfig.mode`）

- **`image`（默认，整图无缝）**：遮罩与系统门帘**共用同一张 `startIcon`**（`$r('app.media.startIcon')`），运行时同步读原图像素尺寸、按 `px2vp` 居中不缩放（`ImageFit.Fill`）+ `expandSafeArea` 铺满整物理屏 → 任意宽高比**逐像素重合、门帘移除零跳动**；`syncLoad` 首帧即全显。图小于屏时四周露 `baseColor`。**此模式不需要 rawfile 图标**。
- **`composed`（组合式）**：渐变背景（`gradTopColor`→`gradBottomColor`）+ 顶部 harmony 图标 + 底部标题文案。背景层全屏 + `expandSafeArea` 铺满整物理屏盖住白屏；内容层不扩安全区自动避开刘海/导航条，`layoutWeight` 按比例纵向定位，图标固定 vp 不随屏幕拉伸 → 跨宽高比不变形。

## 目录内的文件与目标位置

| 本插件文件 | 拷到宿主鸿蒙工程 | 用在 |
|---|---|---|
| `SplashConfig.ets` | `entry/src/main/ets/uni_splash/SplashConfig.ets` | 两种模式 |
| `SplashManager.ets` | `entry/src/main/ets/uni_splash/SplashManager.ets` | 两种模式 |
| `pages/SplashWindowPage.ets` | `entry/src/main/ets/pages/SplashWindowPage.ets` | 两种模式 |
| `resources/rawfile/splash_logo.png` | `entry/src/main/resources/rawfile/splash_logo.png` | 仅 composed |
| `EntryAbility.example.ets` | 参考，把 3 处改动合入 `entry/src/main/ets/entryability/EntryAbility.ets` | 两种模式 |
| `tools/make-fullscreen-starticon.ps1` | 本地运行，生成满屏 startIcon.png（见"门帘交接与换图"） | image |

## EntryAbility 改动（3 处）

```ts
// 1) 顶部 import
import {
  openHarmonySplash,
  startMainBgFallback,
  closeHarmonySplashForce,
} from '../uni_splash/SplashManager';

// 2) onWindowStageCreate：super 之前建窗 + super 之后主窗底色兜底
onWindowStageCreate(windowStage: window.WindowStage): void {
  openHarmonySplash(windowStage, this.context);   // ★ 早于 super；默认 image 整图无缝
  super.onWindowStageCreate(windowStage);
  startMainBgFallback(windowStage);
  // ... 其余原有逻辑保持不变
}

// 3) onWindowStageDestroy：兜底收口
onWindowStageDestroy(): void {
  super.onWindowStageDestroy();
  // ... 其余原有逻辑
  closeHarmonySplashForce();
}
```

> 想用组合式或自定义：`openHarmonySplash(windowStage, this.context, { ...DEFAULT_SPLASH_CONFIG, mode:'composed', gradTopColor:'#FFxxxxxx', gradBottomColor:'#FFxxxxxx', titleText:'你的文案', iconSizeVp:140, logoRawfile:'your_logo.png', minShowMs:1000 })`。

## ★ Dev 基类必须手动 openUniApp（独立冷启动页面不渲染的头号根因）

HBuilderX「运行到 HarmonyOS」生成的 dev 工程，其 EntryAbility 继承 **`UniEntryAbilityDev`**；
读运行时源码可知它的 `onWindowStageCreate` **只调 `init()`，不调 `openUniApp()`**——页面加载正常由
hmr 模块在 HBuilderX 连接时触发。于是两种情形会踩坑：

- 注释了 `hmr.init(...)`（如占位 appid 下 hmr 调 getAppBaseInfo 会崩）；
- 或根本不连 HBuilderX，从桌面图标独立冷启动验证。

症状链：页面永不渲染 → 首页 `onReady` 不触发 → `closeHarmonySplash` 没人调 → 遮罩只能靠内置兜底超时关闭
→ 关掉后露出的还是**系统门帘**（image 模式下与遮罩共用同一张 startIcon，肉眼无法区分）→ 看似"一直卡在启动页"。

修复（super 之后补一句即可，appId 须与 `resfile/apps/<appId>/www` 目录名一致，dev 工程常为 `"HBuilder"`）：

```ts
import { UniEntryAbilityDev, openUniApp } from '@dcloudio/uni-app-runtime';
// ...
super.onWindowStageCreate(windowStage);
openUniApp(UNI_APPID);   // ★ Dev 基类不自动开应用，脱离 HBuilderX/hmr 时必须手动拉起
```

非 Dev 的 `UniEntryAbility` 基类内部已 init+openUniApp，无需此步。

## main_pages.json 注册遮罩页

`entry/src/main/resources/base/profile/main_pages.json` 的 `src` 数组加入（不存在才加）：

```json
{
  "src": [
    "pages/Index",
    "pages/SplashWindowPage"
  ]
}
```

## 门帘交接与换图

- **image 模式**：启动图 = 系统门帘 `startIcon`，两者同图同几何变换 → 天然逐像素无缝，**换图=替换 `entry/src/main/resources/base/media/startIcon.*`**（`$r` 只接受字面量，不能改名）。若宿主门帘资源并非 `app.media.startIcon`，需把启动图放成该资源名，或改用 composed 模式。
- **★ AppScope 同名资源会覆盖 entry**：`$r('app.media.startIcon')` 与门帘 `$media:startIcon` 实际可能解析到 **`AppScope/resources/base/media/startIcon.png`**（uni-app 生成工程默认是 72×72 绿 U 图标），盖过 entry 那份 → 表现为"换了图没生效/蓝底小图标"。换图必须**两处一起替换**：`entry/src/main/resources/base/media/startIcon.png` 和 `AppScope/resources/base/media/startIcon.png`。桌面图标走 `app.json5` 的 `$media:layered_image`，与 startIcon 无关，可放心替换。
- **门帘底色对齐**：`AppScope/resources/base/element/color.json` 的 `start_window_background` 改成与 `SplashConfig.baseColor` 同色（默认 `#FF2C8FD6`），消除门帘→遮罩边缘色差。
- **★ 替换资源后必须 Build → Clean Project 再构建**：DevEco 增量编译不会重编外部替换的 media 资源（entry/build 中间产物停留在旧拷贝），改完不 Clean 等于没改。
- **满屏化设计图**：设计稿比例与屏幕不一致时（如需上下延伸），用 `tools/make-fullscreen-starticon.ps1` 生成——按宽铺满垂直居中，顶/底延伸区用"图片上/下边缘逐列颜色平铺 + 纵向暗渐变"实现无缝衔接（薄带拉伸、镜像、COVER 都会留缝或裁字，勿手工拼）。输出尺寸取设备物理分辨率（hilog 或 `hdc shell hilog -x | findstr splash` 可见）。
- **composed 模式**：顶部图标走 `$rawfile(logoRawfile)`，把 `resources/rawfile/splash_logo.png` 拷进宿主 `entry/src/main/resources/rawfile/`；`$rawfile` 运行期解析，缺文件仅不显示、不会编译失败。因系统门帘只能纯色底+图标，与渐变遮罩间可能有轻微色差——把门帘底色 `start_window_background`（`color.json`）对齐 `baseColor` 可减小。

## 一致性约束（改这些时务必同步）

- `SplashConfig.windowName` ↔ `SplashWindowPage.ets` 的 `SPLASH_WINDOW_NAME`（默认均 `qnl_splash`）。
- `SplashConfig.pagePath` ↔ `main_pages.json` 注册项 ↔ `loadContent`（默认均 `pages/SplashWindowPage`）。
- `SplashConfig.logoRawfile` ↔ 宿主 `resources/rawfile/` 下的实际文件名（composed 默认 `splash_logo.png`）。
- AppStorage 关闭键 `harmonySplashClose` 由 `SplashKeys.CLOSE` 与插件 `utssdk/app-harmony/index.uts` 共享，勿改。

## 验证与边界

- hilog 过滤 `SplashManager` / `Splash`：看 `splash window opened (mode=...)`、`splash image size = WxH` 与 `main bg set ok (attempt N)`。
- **"卡在启动页"定位法**（遮罩与门帘同图时肉眼难分）：
  1. `hdc shell "hilog -x" | findstr /i "SplashManager"`——若 `destroyed` 距 `opened` ≈ safetyTimeoutMs（兜底超时）而非 onReady 驱动的提前关闭，说明 JS 侧 `closeHarmonySplash` 从未被调（页面没渲染）；
  2. 兜底关闭后再截屏仍是整图 → 露出的是系统门帘 → 根因在应用没开起来（Dev 基类漏 openUniApp，见上文 ★ 节），而不是遮罩没关。
- 冷启连拍看门帘→启动页→首页三段白屏占比（遮罩期应 ~0% 白屏）。
- 治理的是**白屏/闪动**并美化启动体验，非缩短总启动耗时；门帘期与 webview 冷启属硬件固有成本。
