# harmony-splash-mask

> uni-app 鸿蒙（HarmonyOS NEXT）**启动页**插件的示例工程 + 插件源码。本仓库是可直接构建的 uni-app demo，插件位于 `src/uni_modules/harmony-splash-mask/`，远程仓库同样以 uni demo 结构构建。

## 这是什么

配置一张启动图或一套渐变+logo+文案，插件用原生 ArkUI 全屏子窗口渲染**启动页**，无缝衔接「系统门帘 → 原生启动页 → App 首屏」，顺带彻底治理 uni-app 打鸿蒙 App 冷启动的多段白屏、闪动。两种模式：**整图 `image`（默认）** 与系统门帘共用同一 `startIcon`、按原图像素居中不缩放，逐像素重合零跳动；**组合 `composed`** 为渐变背景 + 顶部 harmony 图标 + 底部标题文案，背景层 `expandSafeArea` 铺满整物理屏、内容层自动避开刘海/导航条、图标固定 vp 不拉伸，跨任意宽高比不变形。首屏就绪后信号驱动淡出销毁，支持 `minShowMs` 最短展示与超时兜底；模式/配色/文案/图标尺寸与资源全部参数化。

完整文档见插件目录 [`src/uni_modules/harmony-splash-mask/readme.md`](./src/uni_modules/harmony-splash-mask/readme.md)，原生接入见 [`native-integration/README.md`](./src/uni_modules/harmony-splash-mask/native-integration/README.md)。

## 目录结构

```
harmony-splash-mask/                 # 本仓库根 = uni-app demo 工程
├── package.json                     # demo 依赖与 dev/build 脚本（h5 / app-harmony）
├── vite.config.ts · tsconfig.json · index.html
├── src/
│   ├── main.ts · App.vue · env.d.ts · manifest.json · pages.json
│   ├── pages/index/index.vue        # 示例页：首屏就绪后 closeHarmonySplash
│   └── uni_modules/harmony-splash-mask/   # 插件本体
│       ├── package.json             # dcloudext.type=uts，app.harmony（minVersion 12）
│       ├── readme.md · changelog.md
│       ├── utssdk/
│       │   ├── interface.uts
│       │   └── app-harmony/{index.uts, config.json}   # closeHarmonySplash（AppStorage 信号）
│       └── native-integration/      # 高保真子窗口路径（建窗须早于 super）
│           ├── SplashConfig.ets · SplashManager.ets · pages/SplashWindowPage.ets
│           ├── EntryAbility.example.ets
│           ├── tools/make-fullscreen-starticon.ps1   # 满屏 startIcon 无缝生成
│           └── README.md
```

## 本地运行 demo

```bash
npm install
npm run build:app-harmony     # 仅产出 www 资源；完整 DevEco 工程由 HBuilderX「运行到 HarmonyOS」生成
# 或快速看 UI 逻辑：npm run dev:h5
```

体验完整冷启动链路：用 HBuilderX 打开本工程「运行到 HarmonyOS」生成 DevEco 工程后，把 `native-integration/` 的
三个 `.ets`（composed 模式再连 `splash_logo.png` 进 rawfile）拷入、按 `EntryAbility.example.ets` 改 `onWindowStageCreate`
（super 之前 `openHarmonySplash`）、注册 `main_pages.json`，再在 DevEco 里 assembleHap 装机。

## 在你的项目中使用

1. 拷 `src/uni_modules/harmony-splash-mask` 到你的工程 `src/uni_modules/`。
2. 按 `native-integration/README.md` 合入原生建窗（一次性）。
3. 首屏就绪处调用 `closeHarmonySplash(delayMs?)`（`#ifdef APP-HARMONY`）。

## 发布 / 上架

- 打发布包：`powershell -NoProfile -ExecutionPolicy Bypass -File scripts\pack-release.ps1`——产出 `release\harmony-splash-mask-v<版本>.zip`
  （干净副本：排除 node_modules/dist/unpackage/内部目录，zip 内正斜杠路径，并做敏感信息扫描，命中即失败）。
- 推 GitHub：本目录作为独立仓库推送（`https://github.com/xyytwz/harmony-splash-mask`）。
- DCloud 插件市场：<https://ext.dcloud.net.cn> 新建 **UTS 插件**，关联该仓库；插件清单为
  `src/uni_modules/harmony-splash-mask/package.json`（`dcloudext.type=uts`，`app.harmony`）。
- 提交前自检：确认 `native-integration` 与 `utssdk` 中 AppStorage 键位 `harmonySplashClose` 一致、
  `windowName`/`pagePath` 与遮罩页 `SPLASH_WINDOW_NAME`/ main_pages 注册对齐、composed 的 `logoRawfile` 与 rawfile 实际文件名一致。

## 许可证

MIT
