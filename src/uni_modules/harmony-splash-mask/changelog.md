## 1.0.0（2026-12-08）

首次发布。

- **鸿蒙启动页（HarmonyOS NEXT）**：配置一张启动图或一套渐变+logo+文案，插件用原生 ArkUI 全屏子窗口渲染启动页，无缝衔接「系统门帘 → 原生启动页 → App 首屏」，彻底治理 uni-app 打鸿蒙 App 冷启动多段白屏/闪动。
- **整图模式（`mode:'image'`，默认）**：与系统门帘共用同一 `startIcon`，运行时同步读原图像素尺寸、按 `px2vp` 居中不缩放，逐像素重合、零跳动；`syncLoad` 首帧即全显。
- **组合模式（`mode:'composed'`）**：渐变背景 + 顶部图标 + 底部文案；背景层 `expandSafeArea` 铺满整物理屏，内容层自动避开刘海/导航条，图标固定 vp，跨任意宽高比不变形。
- **信号驱动撤除 + 兜底**：首屏就绪后前端调 `closeHarmonySplash(delayMs?)`（UTS 暴露，幂等，调用处以 `#ifdef APP-HARMONY` 隔离）淡出销毁；支持 `minShowMs` 最短展示时长，JS 信号丢失时超时自动撤，绝不困住用户。
- **全参数化**：模式/基色/渐变色/文案/图标尺寸与资源/淡出与兜底时长由 `SplashConfig` 配置，换图换主题无需改代码。
- **native-integration 接入包**：SplashManager/SplashConfig/SplashWindowPage + EntryAbility 接入示例（建窗须早于 `super`），文档含实机踩坑指引——Dev 基类（`UniEntryAbilityDev`）独立冷启动须手动 `openUniApp`、AppScope 同名 startIcon 覆盖 entry（换图两处同替）、替换资源后须 Clean 重建、门帘底色对齐 `baseColor`。
- **附赠工具**：`tools/make-fullscreen-starticon.ps1` 一键把设计图无缝满屏化（边缘逐列颜色平铺 + 纵向暗渐变）。
