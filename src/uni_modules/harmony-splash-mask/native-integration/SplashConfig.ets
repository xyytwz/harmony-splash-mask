/**
 * 鸿蒙启动页 —— 原生侧配置与 AppStorage 键位（native-integration）
 *
 * 用法：把本文件与 SplashManager.ets 拷到宿主工程 entry/src/main/ets/uni_splash/，
 * SplashWindowPage.ets 拷到 entry/src/main/ets/pages/，（组合模式）splash_logo.png 拷到
 * entry/src/main/resources/rawfile/，并在 main_pages.json 注册遮罩页。
 *
 * 键位必须与 SplashWindowPage.ets 的 @StorageProp、以及插件 UTS closeHarmonySplash 逐字一致。
 * 关闭键 CLOSE 尤其不能改（前端 UTS 也写它）。
 */

/** 启动页模式：image=整图无缝（默认，与系统门帘共用同一 startIcon、逐像素衔接）；composed=渐变+logo+文案组合式 */
export type SplashMode = 'image' | 'composed';

export interface SplashConfig {
  /** 子窗口名（销毁时按名查找），需与遮罩页 SPLASH_WINDOW_NAME 一致 */
  windowName: string;
  /** 遮罩页相对路径（loadContent 用），需与 main_pages.json 注册项一致 */
  pagePath: string;

  /** 启动页模式，默认 'image'（整图无缝） */
  mode: SplashMode;
  /** 基色（ARGB）：子窗底色 + 主窗兜底 + 图片模式边缘/组合模式渐变顶色回退，宜与门帘底色一致 */
  baseColor: string;
  /** 最短展示时长（ms）：即便首帧信号早到，也至少展示这么久再淡出，避免启动页一闪而过 */
  minShowMs: number;
  /** JS 就绪信号丢失时的兜底自动撤遮罩时长（ms） */
  safetyTimeoutMs: number;
  /** 撤遮罩淡出时长（ms） */
  fadeDurationMs: number;

  // ---- 以下仅 composed（组合模式）使用 ----
  /** 渐变顶色（ARGB） */
  gradTopColor: string;
  /** 渐变底色（ARGB） */
  gradBottomColor: string;
  /** 底部标题文案 */
  titleText: string;
  /** 标题颜色（ARGB） */
  titleColor: string;
  /** 标题字号（fp） */
  titleFontSize: number;
  /** 顶部图标尺寸（vp，固定不随屏幕缩放） */
  iconSizeVp: number;
  /** 顶部图标 rawfile 文件名（放 entry/src/main/resources/rawfile/ 下；$rawfile 运行期解析，缺文件不报错） */
  logoRawfile: string;
}

export const DEFAULT_SPLASH_CONFIG: SplashConfig = {
  windowName: 'qnl_splash',
  pagePath: 'pages/SplashWindowPage',
  mode: 'image',
  baseColor: '#FF2C8FD6',
  minShowMs: 800,
  safetyTimeoutMs: 4000,
  fadeDurationMs: 160,
  gradTopColor: '#FF2C8FD6',
  gradBottomColor: '#FF0E4C77',
  titleText: 'Harmony 鸿蒙原生系统',
  titleColor: '#FFFFFFFF',
  titleFontSize: 22,
  iconSizeVp: 128,
  logoRawfile: 'splash_logo.png'
};

/** AppStorage 键位（运行期由 SplashManager 写入、SplashWindowPage 读取） */
export class SplashKeys {
  /** 关闭信号：0=未撤，>0=撤；插件 UTS closeHarmonySplash 也写此键，勿改 */
  static readonly CLOSE: string = 'harmonySplashClose';
  /** 模式：'image' | 'composed' */
  static readonly MODE: string = 'harmonySplashMode';
  /** 基色（ARGB 字符串） */
  static readonly BASE_COLOR: string = 'harmonySplashBaseColor';
  /** 最短展示时长 ms */
  static readonly MIN_SHOW: string = 'harmonySplashMinShowMs';
  /** 淡出时长 ms */
  static readonly FADE: string = 'harmonySplashFadeMs';
  /** 兜底超时 ms */
  static readonly SAFETY: string = 'harmonySplashSafetyMs';
  /** startIcon 原始像素宽（image 模式全屏不缩放用；0=读取失败退回全屏 Cover） */
  static readonly IMG_W: string = 'harmonySplashImgW';
  /** startIcon 原始像素高 */
  static readonly IMG_H: string = 'harmonySplashImgH';
  // ---- composed 模式 ----
  static readonly GRAD_TOP: string = 'harmonySplashGradTop';
  static readonly GRAD_BOTTOM: string = 'harmonySplashGradBottom';
  static readonly TITLE: string = 'harmonySplashTitle';
  static readonly TITLE_COLOR: string = 'harmonySplashTitleColor';
  static readonly TITLE_FONT: string = 'harmonySplashTitleFontSize';
  static readonly ICON_SIZE: string = 'harmonySplashIconSizeVp';
  static readonly LOGO: string = 'harmonySplashLogoRawfile';
}
