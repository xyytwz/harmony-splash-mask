/**
 * 鸿蒙启动页 —— 原生侧建窗逻辑（native-integration，高保真路径）
 *
 * 宿主接入（详见同目录 README.md）：
 *   EntryAbility.onWindowStageCreate：
 *     openHarmonySplash(windowStage, this.context)   // ★ 必须在 super.onWindowStageCreate 之前
 *     super.onWindowStageCreate(windowStage)
 *     startMainBgFallback(windowStage)
 *   EntryAbility.onWindowStageDestroy：closeHarmonySplashForce()
 *
 * 撤除：首屏就绪时由前端调用插件 closeHarmonySplash()，它把 AppStorage('harmonySplashClose') 置 1，
 * 遮罩页 @StorageProp 监听后（满足最短展示时长）淡出销毁 —— 关闭无需 EntryAbility 桥（同进程 AppStorage 共享）。
 *
 * 参数化：mode（image 整图无缝 / composed 组合式）、baseColor、minShowMs、淡出/兜底、以及 composed 的
 * 渐变色/文案/图标全部由 SplashConfig 写入 AppStorage，遮罩页读取。image 模式的 startIcon 原图尺寸由遮罩页
 * 自身读取（$r 仅在页面上下文可用）。子窗底色与主窗兜底用 baseColor，保证首帧前不露白、交接无色差。
 */
import window from '@ohos.window';
import display from '@ohos.display';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';
import { SplashConfig, DEFAULT_SPLASH_CONFIG, SplashKeys } from './SplashConfig';

const LOG_DOMAIN: number = 0x0001;
const LOG_TAG: string = 'SplashManager';

let currentConfig: SplashConfig = DEFAULT_SPLASH_CONFIG;
let mainBgRetrying: boolean = false;

/** 创建全屏启动页遮罩子窗口。必须早于 super 调用以抢在门帘移除前；fire-and-forget。 */
export function openHarmonySplash(
  windowStage: window.WindowStage,
  context: common.Context,
  config?: SplashConfig
): void {
  currentConfig = (config == null) ? DEFAULT_SPLASH_CONFIG : config!;

  // 通用参数（CLOSE 必须复位为 0）
  AppStorage.setOrCreate(SplashKeys.CLOSE, 0);
  AppStorage.setOrCreate(SplashKeys.MODE, currentConfig.mode);
  AppStorage.setOrCreate(SplashKeys.BASE_COLOR, currentConfig.baseColor);
  AppStorage.setOrCreate(SplashKeys.MIN_SHOW, currentConfig.minShowMs);
  AppStorage.setOrCreate(SplashKeys.FADE, currentConfig.fadeDurationMs);
  AppStorage.setOrCreate(SplashKeys.SAFETY, currentConfig.safetyTimeoutMs);

  if (currentConfig.mode !== 'image') {
    // 组合式：渐变+logo+文案参数（image 模式 startIcon 原图尺寸由遮罩页自身读取，不在此发布）
    AppStorage.setOrCreate(SplashKeys.GRAD_TOP, currentConfig.gradTopColor);
    AppStorage.setOrCreate(SplashKeys.GRAD_BOTTOM, currentConfig.gradBottomColor);
    AppStorage.setOrCreate(SplashKeys.TITLE, currentConfig.titleText);
    AppStorage.setOrCreate(SplashKeys.TITLE_COLOR, currentConfig.titleColor);
    AppStorage.setOrCreate(SplashKeys.TITLE_FONT, currentConfig.titleFontSize);
    AppStorage.setOrCreate(SplashKeys.ICON_SIZE, currentConfig.iconSizeVp);
    AppStorage.setOrCreate(SplashKeys.LOGO, currentConfig.logoRawfile);
  }

  doOpen(windowStage);
}

async function doOpen(windowStage: window.WindowStage): Promise<void> {
  try {
    try {
      const stale: window.Window = window.findWindow(currentConfig.windowName);
      if (stale) {
        await stale.destroyWindow();
      }
    } catch (e) {
      // 窗口不存在属正常，忽略
    }
    // 物理屏尺寸（非动画期偏小的 windowRect）
    const d = display.getDefaultDisplaySync();
    const sub: window.Window = await windowStage.createSubWindow(currentConfig.windowName);
    await sub.resize(d.width, d.height);
    await sub.moveWindowTo(0, 0);
    // 窗口级全屏布局：内容区=整物理屏，与门帘同参照矩形，任意宽高比逐像素/无缝衔接；须在 loadContent 之前
    try {
      await sub.setWindowLayoutFullScreen(true);
    } catch (e) {
      const err = e as BusinessError;
      hilog.warn(LOG_DOMAIN, LOG_TAG, `sub setWindowLayoutFullScreen failed: ${err.code} ${err.message}`);
    }
    await sub.loadContent(currentConfig.pagePath);
    // 子窗底色必须在 loadContent 之后、showWindow 之前设（uiContent 才存在），否则 1300002 静默失败露白
    try {
      await sub.setWindowBackgroundColor(currentConfig.baseColor);
    } catch (e) {
      const err = e as BusinessError;
      hilog.warn(LOG_DOMAIN, LOG_TAG, `sub setWindowBackgroundColor failed: ${err.code} ${err.message}`);
    }
    await sub.showWindow();
    hilog.info(LOG_DOMAIN, LOG_TAG, `splash window opened (mode=${currentConfig.mode})`);
  } catch (e) {
    const err = e as BusinessError;
    hilog.warn(LOG_DOMAIN, LOG_TAG, `openHarmonySplash failed: ${err.code} ${err.message}`);
  }
}

/** 主窗口底色轮询兜底：入场转场期单次设置必失败(1300002)，每 5ms 重试至多 40 次。 */
export function startMainBgFallback(windowStage: window.WindowStage, config?: SplashConfig): void {
  const color: string = ((config == null) ? currentConfig : config!).baseColor;
  if (mainBgRetrying) {
    return;
  }
  mainBgRetrying = true;
  retryMainBg(windowStage, color, 1);
}

function retryMainBg(windowStage: window.WindowStage, color: string, attempt: number): void {
  windowStage.getMainWindow().then((mainWindow: window.Window) => {
    try {
      mainWindow.setWindowBackgroundColor(color);
      mainBgRetrying = false;
      hilog.info(LOG_DOMAIN, LOG_TAG, `main bg set ok (attempt ${attempt})`);
    } catch (err) {
      const error = err as BusinessError;
      if (attempt < 40) {
        setTimeout(() => retryMainBg(windowStage, color, attempt + 1), 5);
      } else {
        mainBgRetrying = false;
        hilog.warn(LOG_DOMAIN, LOG_TAG, `main bg retry exhausted: ${error.code} ${error.message}`);
      }
    }
  }).catch((err: BusinessError) => {
    if (attempt < 40) {
      setTimeout(() => retryMainBg(windowStage, color, attempt + 1), 5);
    } else {
      mainBgRetrying = false;
      hilog.warn(LOG_DOMAIN, LOG_TAG, `getMainWindow retry exhausted: ${err.code} ${err.message}`);
    }
  });
}

/** 原生侧主动撤遮罩（可选；前端一般调插件 closeHarmonySplash）。 */
export function closeHarmonySplash(): void {
  AppStorage.setOrCreate(SplashKeys.CLOSE, 1);
}

/** 随 Stage 销毁的兜底收口：立即销毁残留遮罩窗口（不淡出）。 */
export function closeHarmonySplashForce(): void {
  try {
    const w: window.Window = window.findWindow(currentConfig.windowName);
    if (w) {
      w.destroyWindow().then(() => {
        hilog.info(LOG_DOMAIN, LOG_TAG, 'splash window destroyed on stage destroy');
      }).catch((e: Error) => {
        hilog.warn(LOG_DOMAIN, LOG_TAG, `force destroy failed: ${e.message}`);
      });
    }
  } catch (e) {
    // 窗口不存在（正常已关闭），忽略
  }
}
