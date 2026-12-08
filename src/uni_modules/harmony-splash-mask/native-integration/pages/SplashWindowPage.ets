/**
 * 鸿蒙启动页 —— 原生启动遮罩页（native-integration）
 *
 * 放置到宿主工程 entry/src/main/ets/pages/SplashWindowPage.ets，并在 main_pages.json 注册
 * "pages/SplashWindowPage"。import 路径按上面目录（../uni_splash/SplashConfig）保持不变。
 *
 * 两种模式（由 AppStorage MODE 决定）：
 *  - image（默认，整图无缝）：与系统门帘共用同一 startIcon，在 aboutToAppear 同步读原图像素尺寸，
 *    按 px2vp 居中不缩放（Fill），两层同几何变换 → 任意宽高比逐像素重合、门帘→遮罩零跳动；syncLoad 首帧即全显。
 *    读取失败（或 startIcon 缺失）则退回全屏 Cover。
 *  - composed（组合式）：渐变背景 + 顶部 harmony 图标 + 底部标题文案。背景层 expandSafeArea 铺满整物理屏；
 *    内容层不扩安全区自动避开刘海/导航条，图标固定 vp、layoutWeight 按比例定位，跨宽高比不变形。
 *
 * 撤除：首屏就绪后由前端 closeHarmonySplash() 把 AppStorage('harmonySplashClose') 置 1；本页满足
 * minShowMs 最短展示后淡出销毁子窗口，露出 App 首屏。
 *
 * 【参数化】mode/baseColor/minShow/淡出/兜底 + composed 的渐变/文案/图标全部从 AppStorage 读（SplashManager 写入）。
 * image 模式的 $r('app.media.startIcon') 只接受字面量：改图=替换该 media 资源（不能改名）。
 */
import window from '@ohos.window';
import image from '@ohos.multimedia.image';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { SplashKeys } from '../uni_splash/SplashConfig';

const LOG_DOMAIN: number = 0x0001;
const LOG_TAG: string = 'Splash';
// 与 SplashManager 建窗窗口名逐字一致（默认 qnl_splash）；改 windowName 需同步改这里
const SPLASH_WINDOW_NAME = 'qnl_splash';

@Entry
@Component
struct SplashWindowPage {
  // 整页淡出：撤遮罩先透明再销毁（内容层不淡入：门帘与遮罩首帧即全显，淡入会“中间闪一下”）
  @State rootOpacity: number = 1;
  // image 模式：startIcon 原始像素尺寸（本页 aboutToAppear 读取；0 表示读取失败→退回全屏 Cover）
  @State imgW: number = 0;
  @State imgH: number = 0;

  // ---- 通用：由 SplashManager 写入 AppStorage ----
  @StorageProp(SplashKeys.CLOSE) @Watch('onCloseSignal') closeFlag: number = 0;
  @StorageProp(SplashKeys.MODE) mode: string = 'image';
  @StorageProp(SplashKeys.BASE_COLOR) baseColor: string = '#FF2C8FD6';
  @StorageProp(SplashKeys.MIN_SHOW) minShowMs: number = 800;
  @StorageProp(SplashKeys.FADE) fadeMs: number = 160;
  @StorageProp(SplashKeys.SAFETY) safetyMs: number = 4000;
  // ---- composed 模式 ----
  @StorageProp(SplashKeys.GRAD_TOP) gradTop: string = '#FF2C8FD6';
  @StorageProp(SplashKeys.GRAD_BOTTOM) gradBottom: string = '#FF0E4C77';
  @StorageProp(SplashKeys.TITLE) titleText: string = 'Harmony 鸿蒙原生系统';
  @StorageProp(SplashKeys.TITLE_COLOR) titleColor: string = '#FFFFFFFF';
  @StorageProp(SplashKeys.TITLE_FONT) titleFont: number = 22;
  @StorageProp(SplashKeys.ICON_SIZE) iconSize: number = 128;
  @StorageProp(SplashKeys.LOGO) logoName: string = 'splash_logo.png';

  private shownAt: number = 0;
  private closeRequested: boolean = false;
  private closing: boolean = false;
  private safetyTimer: number = -1;

  aboutToAppear(): void {
    this.shownAt = Date.now();
    this.readSplashImageSize();
    // 兜底：JS 就绪信号丢失时超时自动撤遮罩，绝不困住用户
    this.safetyTimer = setTimeout(() => {
      this.requestClose();
    }, this.safetyMs);
    // 信号可能早于本页创建：此时 @Watch 不在初始化触发，主动补判一次
    if (this.closeFlag > 0) {
      this.requestClose();
    }
  }

  /** image 模式：同步读 startIcon 原始像素尺寸（$r 在 @Entry 页可用；getMediaContentSync 走 Resource 重载）。 */
  readSplashImageSize(): void {
    if (this.mode !== 'image') {
      return;
    }
    try {
      const bytes: Uint8Array = getContext(this).resourceManager.getMediaContentSync($r('app.media.startIcon'));
      const source: image.ImageSource = image.createImageSource(bytes.buffer as ArrayBuffer);
      const info: image.ImageInfo = source.getImageInfoSync();
      this.imgW = info.size.width;
      this.imgH = info.size.height;
      hilog.info(LOG_DOMAIN, LOG_TAG, `splash image size = ${this.imgW}x${this.imgH}`);
    } catch (e) {
      const err = e as Error;
      hilog.warn(LOG_DOMAIN, LOG_TAG, `read splash image size failed: ${err.message}, fallback Cover`);
    }
  }

  onCloseSignal(): void {
    if (this.closeFlag > 0) {
      this.requestClose();
    }
  }

  /** 请求撤遮罩：满足最短展示时长后再真正淡出，避免启动页一闪而过。 */
  requestClose(): void {
    if (this.closeRequested) {
      return;
    }
    this.closeRequested = true;
    const wait: number = this.minShowMs - (Date.now() - this.shownAt);
    if (wait > 0) {
      setTimeout(() => {
        this.performFade();
      }, wait);
    } else {
      this.performFade();
    }
  }

  performFade(): void {
    if (this.closing) {
      return;
    }
    this.closing = true;
    if (this.safetyTimer >= 0) {
      clearTimeout(this.safetyTimer);
      this.safetyTimer = -1;
    }
    this.getUIContext().animateTo({
      duration: this.fadeMs,
      curve: Curve.EaseIn,
      onFinish: () => {
        this.destroySelf();
      }
    }, () => {
      this.rootOpacity = 0;
    });
  }

  destroySelf(): void {
    try {
      const w = window.findWindow(SPLASH_WINDOW_NAME);
      if (w) {
        w.destroyWindow().then(() => {
          hilog.info(LOG_DOMAIN, LOG_TAG, 'splash window destroyed');
        }).catch((e: Error) => {
          hilog.warn(LOG_DOMAIN, LOG_TAG, 'destroyWindow failed: %{public}s', e.message);
        });
      }
    } catch (e) {
      hilog.warn(LOG_DOMAIN, LOG_TAG, 'destroySelf: %{public}s', (e as Error).message);
    }
  }

  // composed 渐变停靠点：封装成方法，避免在 build() 里写非 UI 语句（@Entry build 只允许单一容器根 + UI 表达式）
  composeStops(): [ResourceColor, number][] {
    return [[this.gradTop, 0], [this.gradBottom, 1]];
  }

  build() {
    Stack() {
      if (this.mode === 'image') {
        // 整图无缝：门帘把 startIcon 按原始像素尺寸居中铺整物理屏、不缩放、超出裁切；遮罩用运行时读到的
        // 同一原始像素宽高（px2vp 还原物理 px）+ ImageFit.Fill → 逐像素重合。读到 0 退回全屏 Cover。
        Image($r('app.media.startIcon'))
          .width(this.imgW > 0 ? px2vp(this.imgW) : '100%')
          .height(this.imgH > 0 ? px2vp(this.imgH) : '100%')
          .objectFit(this.imgW > 0 && this.imgH > 0 ? ImageFit.Fill : ImageFit.Cover)
          .syncLoad(true)
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      } else {
        // composed：背景层渐变铺满整物理屏（扩安全区），与门帘同参照矩形
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({ angle: 180, colors: this.composeStops() })
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])

        // 内容层：不扩安全区 → 自动避开刘海/状态栏与导航条；layoutWeight 按比例纵向定位，跨宽高比不变形
        Column() {
          Blank().layoutWeight(3)
          Image($rawfile(this.logoName))
            .width(this.iconSize)
            .height(this.iconSize)
            .objectFit(ImageFit.Contain)
            .syncLoad(true)
          Blank().layoutWeight(4)
          Text(this.titleText)
            .fontSize(this.titleFont)
            .fontColor(this.titleColor)
            .fontWeight(FontWeight.Medium)
            .letterSpacing(1)
            .textAlign(TextAlign.Center)
          Blank().layoutWeight(2)
        }
        .width('100%')
        .height('100%')
        .padding({ left: 24, right: 24 })
      }
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.Center)
    // image 模式：图小于屏时四周露 baseColor（与门帘一致）；composed 模式：渐变已铺满，底色透明
    .backgroundColor(this.mode === 'image' ? this.baseColor : Color.Transparent)
    .opacity(this.rootOpacity)
  }
}
