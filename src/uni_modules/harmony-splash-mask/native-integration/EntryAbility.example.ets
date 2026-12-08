/**
 * 宿主 EntryAbility 接入示例（harmony-splash-mask）—— 高保真路径必需
 *
 * ⚠ 与 wxmerchant 的纯 UTS 自动接管不同：冷启动遮罩必须抢在系统门帘移除【之前】用
 *   WindowStage 建子窗口，而 UTS 插件层拿不到 onWindowStageCreate / WindowStage，
 *   所以"建窗"这一步只能在宿主鸿蒙工程的 EntryAbility 里做（鸿蒙只有本地打包，改的是
 *   uni build -p app-harmony 生成的 DevEco 工程 entry/src/main/ets/entryability/EntryAbility.ets）。
 *
 * 撤除则不需要动 EntryAbility：前端调插件 closeHarmonySplash() 直接写 AppStorage，遮罩页监听即可。
 *
 * 原生工程内引用插件编译产物用模块名（插件 id 全小写）：@uni_modules/harmony-splash-mask；
 * 但 SplashManager 建议按 native-integration/README.md 拷进 entry 源码树，用相对路径引用，最省心。
 *
 * ★★ 基类二选一，务必看清：
 *   A. UniEntryAbility（正式基类）：onWindowStageCreate 内部 init + openUniApp，页面自动加载。本示例按此写。
 *   B. UniEntryAbilityDev（HBuilderX「运行到 HarmonyOS」生成的 dev 工程用这个）：
 *      onWindowStageCreate 内部【只有 init，没有 openUniApp】——页面加载正常由 hmr/HBuilderX 连接触发。
 *      若注释了 hmr.init 或需要脱离 HBuilderX 独立冷启动，必须在 super 之后手动补：
 *        import { UniEntryAbilityDev, openUniApp } from '@dcloudio/uni-app-runtime';
 *        ...
 *        super.onWindowStageCreate(windowStage);
 *        openUniApp(UNI_APPID);   // appId 须与 resfile/apps/<appId>/www 目录名一致（dev 工程常为 "HBuilder"）
 *      否则症状：页面永不渲染、onReady 不触发、遮罩只能靠兜底超时关闭、门帘(startIcon)一直盖着——看似"卡在启动页"。
 */
import { UniEntryAbility } from '@dcloudio/uni-app-runtime';
import window from '@ohos.window';
// 若把 SplashManager 拷到 entry/src/main/ets/uni_splash/，用相对路径：
import { openHarmonySplash, startMainBgFallback, closeHarmonySplashForce } from '../uni_splash/SplashManager';

export default class EntryAbility extends UniEntryAbility {
  // ... 构造函数、onCreate 保持不变 ...

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // ★ 必须在 super 之前发起，抢在门帘移除前显示遮罩，缩小门帘→遮罩竞态
    openHarmonySplash(windowStage, this.context);
    super.onWindowStageCreate(windowStage);
    // 主窗口底色轮询兜底（内部 5ms×40 重试跨过入场转场期）
    startMainBgFallback(windowStage);
  }

  onWindowStageDestroy(): void {
    super.onWindowStageDestroy();
    // 兜底收口：极端情况下随 Stage 销毁一起清掉遮罩子窗口
    closeHarmonySplashForce();
  }
}
