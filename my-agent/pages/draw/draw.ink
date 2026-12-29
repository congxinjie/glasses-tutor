<script def>
{
  "navigationBarTitleText": "出图能力测试"
}
</script>

<script setup>
// 实测结论：PNG ✅ / canvas ✅（内联宽高 + 标准属性名）/ SVG ❌（渲成纯色块）
function drawResistor() {
  const ctx = wx.createCanvasContext('cv');
  if (!ctx) return false;
  ctx.fillStyle = '#000000';
  ctx.fillRect(0, 0, 320, 120);
  ctx.strokeStyle = '#40FF5E';
  ctx.lineWidth = 2;
  ctx.beginPath();
  ctx.moveTo(10, 60); ctx.lineTo(52, 60);
  for (let i = 0; i < 6; i++) {
    ctx.lineTo(52 + 13 * (i + 0.5), 60 + (i % 2 ? -11 : 11));
    ctx.lineTo(52 + 13 * (i + 1), 60);
  }
  ctx.lineTo(196, 60);
  ctx.moveTo(196, 46); ctx.lineTo(196, 74);
  ctx.moveTo(204, 52); ctx.lineTo(204, 68);
  ctx.lineTo(240, 60);
  ctx.stroke();
  ctx.fillStyle = '#40FF5E';
  ctx.font = '14px sans-serif';
  ctx.fillText('canvas 2D 画元件', 10, 30);
  ctx.inlineText = '';
  ctx.flush();
  return true;
}

export default {
  data: { tip: 'canvas + image 对比演示' },

  onReady() {
    setTimeout(() => {
      let ok = false;
      try { ok = drawResistor(); } catch (e) { this.setData({ tip: 'canvas出错: ' + e }); return; }
      this.setData({ tip: ok ? 'canvas OK（上） + 预置PNG（下）' : '无 ctx' });
    }, 500);
  },

  onKeyUp(e) {
    if (e && (e.code === 'Enter' || e.code === 'GlobalHook')) {
      try { drawResistor(); this.setData({ tip: '已重画' }); } catch (err) { this.setData({ tip: 'canvas出错: ' + err }); }
    }
  },
};
</script>

<page>
  <view class="wrap">
    <text class="h">{{ tip }}</text>
    <canvas id="cv" width="320" height="120" style="width:320px;height:120px;"></canvas>
    <image class="img" src="/assets/eq-circuit.png" mode="widthFix"></image>
  </view>
</page>

<style>
.wrap {
  display: flex;
  flex-direction: column;
  height: 100vh;
  padding: 6px 10px;
  box-sizing: border-box;
}
.h { color: #8DA0FF; font-size: 12px; line-height: 15px; }
.img { width: 100%; margin-top: 4px; }
</style>
