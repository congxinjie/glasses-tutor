<script def>
{
  "navigationBarTitleText": "拍照参数测量"
}
</script>

<script setup>
function sleep(ms) { return new Promise(function (r) { setTimeout(r, ms); }); }

function jpegSize(buf) {
  try {
    const u = new Uint8Array(buf);
    if (u.length < 4 || u[0] !== 0xFF || u[1] !== 0xD8) return { w: 0, h: 0 };
    let i = 2;
    while (i < u.length - 9) {
      if (u[i] !== 0xFF) { i++; continue; }
      const m = u[i + 1];
      if (m >= 0xC0 && m <= 0xCF && m !== 0xC4 && m !== 0xC8 && m !== 0xCC) {
        return { w: (u[i + 7] << 8) | u[i + 8], h: (u[i + 5] << 8) | u[i + 6] };
      }
      const len = (u[i + 2] << 8) | u[i + 3];
      i += (len >= 2) ? (2 + len) : 2;
    }
  } catch (e) {}
  return { w: 0, h: 0 };
}

export default {
  data: { log: '按确认键 开始测量', busy: false },

  async shootSeries(label, hi, combos) {
    const lines = [];
    const stream = hi
      ? await navigator.mediaDevices.getUserMedia({ video: { width: { ideal: 2560 }, height: { ideal: 1440 } } })
      : await navigator.mediaDevices.getUserMedia({ video: true });
    let sw = 0, sh = 0;
    try {
      const st = stream.getVideoTracks()[0].getSettings();
      sw = st.width || 0; sh = st.height || 0;
    } catch (e) {}
    const track = stream.getVideoTracks()[0];
    const cap = new ImageCapture(track);
    try {
      for (const c of combos) {
        try {
          const blob = await cap.takePhoto({ quality: c[1], mode: c[0], enableSystemPreview: false });
          const buf = await blob.arrayBuffer();
          const d = jpegSize(buf);
          lines.push(c[0] + '/' + c[1] + '=' + d.w + 'x' + d.h + ' ' + Math.round(buf.byteLength / 1024) + 'KB');
        } catch (e) {
          lines.push(c[0] + '/' + c[1] + '=ERR ' + (e && e.message ? e.message : e));
        }
        await sleep(900);
      }
    } finally {
      for (const t of stream.getTracks()) t.stop();
    }
    return label + '(流' + sw + 'x' + sh + ')' + String.fromCharCode(10) + lines.join(String.fromCharCode(10));
  },

  async run() {
    if (this.data.busy) return;
    this.setData({ busy: true, log: '测量中… 约30秒' });
    try {
      const combos = [
        ['telephoto', 'high'], ['telephoto', 'low'], ['default', 'high'], ['wide', 'high'],
      ];
      const a = await this.shootSeries('A', false, combos);
      this.setData({ log: a });
      await sleep(800);
      const b = await this.shootSeries('B', true, [['telephoto', 'high'], ['default', 'high']]);
      this.setData({ log: a + String.fromCharCode(10) + b });
    } catch (e) {
      this.setData({ log: '出错: ' + (e && e.message ? e.message : e) });
    } finally {
      this.setData({ busy: false });
    }
  },

  onKeyUp(event) {
    if (event.code === 'Enter' || event.code === 'GlobalHook') this.run();
  },
};
</script>

<page>
  <view class="wrap">
    <text class="t">{{ log }}</text>
  </view>
</page>

<style>
.wrap {
  display: flex;
  flex-direction: column;
  height: 100vh;
  padding: 8px 12px;
  box-sizing: border-box;
  background-color: #000000;
}
.t {
  color: #40FF5E;
  font-size: 15px;
  line-height: 20px;
  white-space: pre-wrap;
}
</style>
