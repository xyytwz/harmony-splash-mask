<template>
  <view class="wrap">
    <text class="title">鸿蒙冷启动白屏治理 Demo</text>
    <text class="desc">本 demo 演示 harmony-splash-mask 插件：冷启动时用原生子窗口遮罩盖住 webview 白屏空档，首屏就绪后由 closeHarmonySplash() 淡出撤销。建窗需在 EntryAbility 的 super 之前发起（见插件 native-integration），本页只负责"首屏就绪→发关闭信号"。</text>

    <view class="box">
      <text class="box-title">当前平台</text>
      <text class="box-content">{{ platformLabel }}</text>
    </view>

    <button class="btn" type="primary" @click="manualClose">手动发送撤遮罩信号（closeHarmonySplash）</button>

    <view class="box" v-if="log !== ''">
      <text class="box-title">最近动作</text>
      <text class="box-content">{{ log }}</text>
    </view>

    <view class="tips">
      <text class="tips-title">接入要点（详见插件 readme.md）</text>
      <text class="tips-item">1. 建遮罩：在 app-harmony 工程的 EntryAbility.onWindowStageCreate 里、super 之前调用 native-integration/SplashManager.ets 的 openHarmonySplash（时机敏感，UTS 拿不到 WindowStage，故必须在原生侧）。</text>
      <text class="tips-item">2. 关遮罩：本 demo 的 onReady 已自动延迟调用 closeHarmonySplash；真实项目在登录页 onReady 或首页数据就绪后再调，避免撤早露白。</text>
      <text class="tips-item">3. 兜底：即使忘记调用，遮罩页内置超时（默认 4s）也会自动撤除，绝不困住用户。</text>
      <text class="tips-item">4. 本插件仅编译鸿蒙实现，调用处以 #ifdef APP-HARMONY 隔离（如下方 doClose）；鸿蒙端若未合入建窗，发信号也无害。</text>
    </view>
  </view>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { onReady } from '@dcloudio/uni-app'
// #ifdef APP-HARMONY
import { closeHarmonySplash } from '@/uni_modules/harmony-splash-mask'
// #endif

const platformLabel = ref('')
const log = ref('')

// 跨端安全调用 closeHarmonySplash（非鸿蒙 no-op）
function doClose(delayMs: number) {
  // #ifdef APP-HARMONY
  closeHarmonySplash(delayMs)
  log.value = `已发送撤遮罩信号（delay=${delayMs}ms）`
  // #endif
  // #ifndef APP-HARMONY
  log.value = '当前非鸿蒙端，closeHarmonySplash 为 no-op'
  // #endif
}

// 首屏就绪：本页 onReady 后延迟 300ms 撤遮罩，模拟真实"首帧上屏再撤"
onReady(() => {
  platformLabel.value = uni.getSystemInfoSync().uniPlatform || ''
  doClose(300)
})

function manualClose() {
  doClose(0)
}
</script>

<style>
.wrap {
  padding: 32rpx;
}
.title {
  display: block;
  font-size: 36rpx;
  font-weight: bold;
  margin-bottom: 16rpx;
}
.desc {
  display: block;
  font-size: 26rpx;
  color: #666;
  line-height: 1.6;
  margin-bottom: 24rpx;
}
.box {
  background: #fff;
  border-radius: 12rpx;
  padding: 20rpx;
  margin-bottom: 20rpx;
}
.box-title {
  display: block;
  font-size: 26rpx;
  color: #999;
  margin-bottom: 8rpx;
}
.box-content {
  display: block;
  font-size: 28rpx;
  color: #222;
}
.btn {
  margin-bottom: 16rpx;
}
.tips {
  margin-top: 24rpx;
}
.tips-title {
  display: block;
  font-size: 28rpx;
  font-weight: bold;
  margin-bottom: 12rpx;
}
.tips-item {
  display: block;
  font-size: 24rpx;
  color: #888;
  line-height: 1.6;
  margin-bottom: 8rpx;
}
</style>
