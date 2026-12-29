<script def>
{
  "navigationBarTitleText": "通信电子线路助教"
}
</script>

<script setup>
// ============ 配置 ============
const CFG = {
  apiKey: 'YOUR_DEEPSEEK_API_KEY',
  model: 'deepseek-v4-flash-vision-exp',
  maxTokens: 32768,
  reasoningEffort: 'low',
  stream: true,
  twoStage: false,
  gateway: '',
  gatewayToken: '',
  eqDemo: '',
  eqDemoList: [],
};

const API = 'https://api.deepseek.com/chat/completions';

const KNOWN_SKELETONS = [
  'mixer', 'detector', 'pa_feed', 'vco_varactor', 'diode_bal',
  'ce_tank', 'cb_tank', 'three_point', 'parts', 'frame',
];

let _persona = null;

async function loadPersona() {
  if (!_persona) _persona = await (await fetch('/assets/persona.txt')).text();
  return _persona;
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// ==================== 交流等效电路：canvas 渲染 ====================
const FG = '#40FF5E';
const PI = Math.PI;

function ln(ctx, x1, y1, x2, y2) {
  ctx.beginPath();
  ctx.moveTo(x1, y1);
  ctx.lineTo(x2, y2);
  ctx.stroke();
}

function txt(ctx, s, x, y) {
  ctx.fillText(s, x, y);
}

function resV(ctx, x, yt, yb) {
  if (yt > yb) { const t = yt; yt = yb; yb = t; }
  const h = 24, ym = (yt + yb) / 2;
  ln(ctx, x, yt, x, ym - h / 2);
  ln(ctx, x, ym + h / 2, x, yb);
  const n = 5, step = h / n;
  ctx.beginPath();
  ctx.moveTo(x, ym - h / 2);
  for (let i = 0; i < n; i++) {
    ctx.lineTo(x + (i % 2 === 0 ? 5 : -5), ym - h / 2 + step * (i + 0.5));
    ctx.lineTo(x, ym - h / 2 + step * (i + 1));
  }
  ctx.stroke();
}

function capV(ctx, x, yt, yb) {
  if (yt > yb) { const t = yt; yt = yb; yb = t; }
  const ym = (yt + yb) / 2;
  ln(ctx, x, yt, x, ym - 4);
  ln(ctx, x, ym + 4, x, yb);
  ln(ctx, x - 10, ym - 4, x + 10, ym - 4);
  ln(ctx, x - 10, ym + 4, x + 10, ym + 4);
}

function capH(ctx, y, xl, xr) {
  if (xl > xr) { const t = xl; xl = xr; xr = t; }
  const xm = (xl + xr) / 2;
  ln(ctx, xl, y, xm - 4, y);
  ln(ctx, xm + 4, y, xr, y);
  ln(ctx, xm - 4, y - 10, xm - 4, y + 10);
  ln(ctx, xm + 4, y - 10, xm + 4, y + 10);
}

function indV(ctx, x, yt, yb, n) {
  n = n || 3;
  if (yt < yb) { const t = yt; yt = yb; yb = t; }   // 统一成 yt>yb（y 向下增大）
  const step = (yt - yb) / n, r = step / 2;
  for (let i = 0; i < n; i++) {
    ctx.beginPath();
    ctx.arc(x, yt - step * i - r, r, -PI / 2, PI / 2);
    ctx.stroke();
  }
}

function indH(ctx, y, xl, xr, n) {
  n = n || 3;
  if (xl > xr) { const t = xl; xl = xr; xr = t; }
  const step = (xr - xl) / n, r = step / 2;
  for (let i = 0; i < n; i++) {
    ctx.beginPath();
    ctx.arc(xl + step * i + r, y, r, PI, 2 * PI);
    ctx.stroke();
  }
}

function gnd(ctx, x, y) {
  ln(ctx, x, y, x, y + 7);
  ln(ctx, x - 12, y + 7, x + 12, y + 7);
  ln(ctx, x - 8, y + 12, x + 8, y + 12);
  ln(ctx, x - 4, y + 17, x + 4, y + 17);
}

function bjt(ctx, x, y) {
  ctx.beginPath();
  ctx.arc(x, y, 14, 0, 2 * PI);
  ctx.stroke();
  ln(ctx, x - 28, y, x - 8, y);
  ln(ctx, x - 8, y - 8, x - 8, y + 8);
  ln(ctx, x - 8, y - 4, x + 6, y - 11);
  ln(ctx, x - 8, y + 4, x + 6, y + 11);
  ln(ctx, x + 6, y - 11, x + 17, y - 11);
  ln(ctx, x + 6, y + 11, x + 17, y + 11);
  return { b: [x - 28, y], c: [x + 17, y - 11], e: [x + 17, y + 11] };
}

// ---------- 补充：纯 2D 绘图辅助 ----------
function ptX(p) { return Array.isArray(p) ? p[0] : p.x; }
function ptY(p) { return Array.isArray(p) ? p[1] : p.y; }

function dot(ctx, x, y) {
  ctx.beginPath();
  ctx.arc(x, y, 2.5, 0, Math.PI * 2);
  ctx.fill();
}

function openDot(ctx, x, y) {
  ctx.beginPath();
  ctx.arc(x, y, 3, 0, Math.PI * 2);
  ctx.fillStyle = '#000000';
  ctx.fill();
  ctx.fillStyle = FG;
  ctx.stroke();
}

function resH(ctx, y, xl, xr) {
  if (xl > xr) { var t = xl; xl = xr; xr = t; }
  var w = 24, xm = (xl + xr) / 2;
  ln(ctx, xl, y, xm - w / 2, y);
  ln(ctx, xm + w / 2, y, xr, y);
  var n = 5, step = w / n;
  ctx.beginPath();
  ctx.moveTo(xm - w / 2, y);
  for (var i = 0; i < n; i++) {
    ctx.lineTo(xm - w / 2 + step * (i + 0.5), y + (i % 2 === 0 ? -5 : 5));
    ctx.lineTo(xm - w / 2 + step * (i + 1), y);
  }
  ctx.stroke();
}

// 任意角度二极管：阳极 (x1,y1) -> 阴极 (x2,y2)，t 为沿线段比例（默认 0.5）
function diodeLine(ctx, x1, y1, x2, y2, t) {
  t = (t === undefined) ? 0.5 : t;
  var dx = x2 - x1, dy = y2 - y1;
  var len = Math.sqrt(dx * dx + dy * dy);
  if (len < 1) return;
  var ux = dx / len, uy = dy / len;
  var px = -uy, py = ux;
  var mx = x1 + dx * t, my = y1 + dy * t;
  var hl = 6, hw = 5.5;
  var bx = mx - ux * hl, by = my - uy * hl;
  var tx = mx + ux * hl, ty = my + uy * hl;
  ln(ctx, x1, y1, bx, by);
  ln(ctx, tx, ty, x2, y2);
  ctx.beginPath();
  ctx.moveTo(bx + px * hw, by + py * hw);
  ctx.lineTo(bx - px * hw, by - py * hw);
  ctx.lineTo(tx, ty);
  ctx.closePath();
  ctx.stroke();
  ln(ctx, tx + px * hw, ty + py * hw, tx - px * hw, ty - py * hw);
}

// 竖直变容二极管：带 yt>yb 保护；dir>=0 向下指，dir<0 向上指
function varactorV(ctx, x, yt, yb, dir) {
  if (yt > yb) { var t = yt; yt = yb; yb = t; }
  var my = (yt + yb) / 2;
  var hl = 6, hw = 6, gap = 3.5;
  var d = (dir >= 0) ? 1 : -1;
  var baseY = my - d * hl;
  var tipY = my + d * hl;
  var plate2Y = tipY + d * gap;
  if (d > 0) {
    ln(ctx, x, yt, x, baseY);
    ln(ctx, x, plate2Y, x, yb);
  } else {
    ln(ctx, x, yt, x, plate2Y);
    ln(ctx, x, baseY, x, yb);
  }
  ctx.beginPath();
  ctx.moveTo(x - hw, baseY);
  ctx.lineTo(x + hw, baseY);
  ctx.lineTo(x, tipY);
  ctx.closePath();
  ctx.stroke();
  ln(ctx, x - hw, tipY, x + hw, tipY);
  ln(ctx, x - hw, plate2Y, x + hw, plate2Y);
}

// 交流信号源圆圈（折线正弦，不依赖字体符号）
function srcSym(ctx, cx, cy, r) {
  ctx.beginPath();
  ctx.arc(cx, cy, r, 0, Math.PI * 2);
  ctx.stroke();
  var w = r * 0.55, h = r * 0.35;
  ctx.beginPath();
  ctx.moveTo(cx - w, cy);
  ctx.lineTo(cx - w * 0.5, cy - h);
  ctx.lineTo(cx, cy);
  ctx.lineTo(cx + w * 0.5, cy + h);
  ctx.lineTo(cx + w, cy);
  ctx.stroke();
}

// 乘法器符号
function multSym(ctx, cx, cy, r) {
  ctx.beginPath();
  ctx.arc(cx, cy, r, 0, Math.PI * 2);
  ctx.stroke();
  var d = r * 0.62;
  ln(ctx, cx - d, cy - d, cx + d, cy + d);
  ln(ctx, cx + d, cy - d, cx - d, cy + d);
}

// 变压器双铁芯线（带 yt>yb 保护）
function xfmrCore(ctx, xMid, yt, yb) {
  if (yt > yb) { var t = yt; yt = yb; yb = t; }
  ln(ctx, xMid - 2, yt, xMid - 2, yb);
  ln(ctx, xMid + 2, yt, xMid + 2, yb);
}

// ---------- 骨架 1：共射 / 共基 + 单调谐回路 ----------
function drawCeTank(ctx, P, sk) {
  const GY = 200, TOP = 50;
  const isCB = (sk === 'cb_tank');
  ln(ctx, 12, GY, 392, GY);
  gnd(ctx, 190, GY);

  const t = bjt(ctx, 100, 110);
  txt(ctx, 'VT', 88, 92);

  if (isCB) {
    // 共基：基极交流接地，信号由发射极输入
    ln(ctx, t.b[0], t.b[1], 52, 110);
    ln(ctx, 52, 110, 52, GY);
    dot(ctx, 52, GY);
    txt(ctx, 'b', 56, 152);

    ln(ctx, 76, 152, 100, 152);
    ln(ctx, 100, 152, 94, 147);
    ln(ctx, 100, 152, 94, 157);
    ln(ctx, 100, 152, 117, 152);
    txt(ctx, 'u_i', 72, 142);

    ln(ctx, t.e[0], t.e[1], 117, 152);
    dot(ctx, 117, 152);
    resV(ctx, 117, 152, GY);
    dot(ctx, 117, GY);
    txt(ctx, 'Re', 90, 182);
  } else {
    // 共射：基极输入，发射极交流接地
    ln(ctx, 12, 110, 40, 110);
    ln(ctx, 40, 110, 34, 105);
    ln(ctx, 40, 110, 34, 115);
    txt(ctx, 'u_i', 12, 100);
    ln(ctx, 40, 110, t.b[0], t.b[1]);

    dot(ctx, 52, 110);
    resV(ctx, 52, 110, GY);
    dot(ctx, 52, GY);
    txt(ctx, 'Rb', 20, 162);

    ln(ctx, t.e[0], t.e[1], 134, 121);
    ln(ctx, 134, 121, 134, GY);
    dot(ctx, 134, GY);
    txt(ctx, 'e', 138, 170);
  }

  // 集电极母线（到 C2 节点 232 停止，不短路 C1）
  ln(ctx, t.c[0], t.c[1], 134, 86);
  ln(ctx, 134, 86, 134, TOP);
  ln(ctx, 134, TOP, 232, TOP);

  resV(ctx, 148, TOP, GY);
  dot(ctx, 148, TOP); dot(ctx, 148, GY);
  txt(ctx, 'Rc', 136, 40);

  resV(ctx, 190, TOP, GY);
  dot(ctx, 190, TOP); dot(ctx, 190, GY);
  txt(ctx, 'Ro', 178, 40);

  capV(ctx, 232, TOP, GY);
  dot(ctx, 232, TOP); dot(ctx, 232, GY);
  txt(ctx, 'C2', 220, 40);

  capH(ctx, TOP, 232, 296);
  txt(ctx, 'C1', 256, 68);
  dot(ctx, 296, TOP);

  // 抽头电感上下两段（不短路 p 到地）
  indV(ctx, 296, TOP, 122, 3);
  indV(ctx, 296, 122, GY, 3);
  dot(ctx, 296, 122); dot(ctx, 296, GY);
  txt(ctx, 'L', 312, 92);

  ln(ctx, 296, 122, 344, 122);
  resV(ctx, 344, 122, GY);
  dot(ctx, 344, GY);
  txt(ctx, 'RL', 356, 170);
  txt(ctx, 'p', 302, 138);

  if (P.n) txt(ctx, 'n=' + P.n, 16, 222);
  if (isCB) txt(ctx, '共基(b接地)', 300, 222);
}

// ---------- 骨架 2：三点式 ----------
function drawThreePoint(ctx, P, variant) {
  const GY = 200, v = variant || '考毕兹';
  const hartley = v.indexOf('哈') >= 0;
  const seiler = v.indexOf('西') >= 0;
  const clapp = v.indexOf('克') >= 0;
  ln(ctx, 12, GY, 392, GY);
  gnd(ctx, 150, GY);

  const t = bjt(ctx, 105, 112);
  const bx = 50, by = 112;
  ln(ctx, bx, by, t.b[0], t.b[1]);
  dot(ctx, bx, by);
  txt(ctx, 'b', 30, 126);

  ln(ctx, t.e[0], t.e[1], 140, 123);
  ln(ctx, 140, 123, 140, GY);
  dot(ctx, 140, GY);
  txt(ctx, 'e', 144, 172);

  ln(ctx, t.c[0], t.c[1], 140, 101);
  ln(ctx, 140, 101, 140, 74);
  ln(ctx, 140, 74, 250, 74);
  dot(ctx, 250, 74);
  txt(ctx, 'c', 256, 72);

  // b -> 地
  ln(ctx, bx, by, bx, 124);
  if (hartley) { indV(ctx, bx, 124, GY, 3); txt(ctx, 'L2', 16, 170); }
  else { capV(ctx, bx, 124, GY); txt(ctx, 'C2', 16, 170); }
  dot(ctx, bx, GY);

  // c -> 地
  if (hartley) { indV(ctx, 250, 74, GY, 3); txt(ctx, 'L1', 270, 156); }
  else { capV(ctx, 250, 74, GY); txt(ctx, 'C1', 266, 156); }
  dot(ctx, 250, GY);

  // 反馈支路（按元件分段连接，避免短路）
  ln(ctx, bx, by, bx, 36);
  ln(ctx, 250, 36, 250, 74);

  if (hartley) {
    ln(ctx, bx, 36, 110, 36);
    capH(ctx, 36, 110, 190);
    ln(ctx, 190, 36, 250, 36);
    txt(ctx, 'C', 146, 22);
  } else if (clapp || seiler) {
    ln(ctx, bx, 36, 92, 36);
    indH(ctx, 36, 92, 148, 2);
    txt(ctx, 'L', 114, 24);
    ln(ctx, 148, 36, 152, 36);
    capH(ctx, 36, 152, 208);
    txt(ctx, 'C3', 174, 24);
    ln(ctx, 208, 36, 250, 36);
    if (seiler) {
      dot(ctx, bx, 36); dot(ctx, 250, 36);
      ln(ctx, bx, 36, bx, 14);
      ln(ctx, bx, 14, 110, 14);
      capH(ctx, 14, 110, 190);
      ln(ctx, 190, 14, 250, 14);
      ln(ctx, 250, 14, 250, 36);
      txt(ctx, 'C4', 198, 12);
    }
  } else {
    ln(ctx, bx, 36, 100, 36);
    indH(ctx, 36, 100, 200, 3);
    ln(ctx, 200, 36, 250, 36);
    txt(ctx, 'L', 146, 22);
  }
}

// 内部复用：右侧 LC 带通回路 + RL 输出段（balanced=true 时 L 中心抽头接地）
function _drawMixerBPF(ctx, xIn, balanced) {
  var yT = 58, yB = 178, yM = 118;
  var xL = 236, xC = 284, xR = 330, xOut = 366;
  ln(ctx, xIn, yT, xOut, yT);
  ln(ctx, balanced ? xIn : xL, yB, xOut, yB);

  if (balanced) {
    // 中心抽头电感 L，抽头回地提供本振 u_L 回路并取差值
    ln(ctx, xL, yT, xL, 68);
    indV(ctx, xL, 68, yM - 4, 3);
    ln(ctx, xL, yM - 4, xL, yM + 4);
    indV(ctx, xL, yM + 4, 168, 3);
    ln(ctx, xL, 168, xL, yB);
    dot(ctx, xL, yM);
    ln(ctx, xL, yM, xL - 18, yM);
    gnd(ctx, xL - 18, yM);
    txt(ctx, 'L', xL - 16, 92);
  } else {
    ln(ctx, xL, yT, xL, 76);
    indV(ctx, xL, 76, 160, 4);
    ln(ctx, xL, 160, xL, yB);
    txt(ctx, 'L', xL - 16, 122);
    gnd(ctx, xC, yB);
  }
  dot(ctx, xL, yT); dot(ctx, xL, yB);

  // C
  capV(ctx, xC, yT, yB);
  dot(ctx, xC, yT); dot(ctx, xC, yB);
  txt(ctx, 'C', xC + 14, 122);

  // RL
  resV(ctx, xR, yT, yB);
  dot(ctx, xR, yT); dot(ctx, xR, yB);
  txt(ctx, 'RL', xR + 10, 122);

  // Out
  openDot(ctx, xOut, yT);
  openDot(ctx, xOut, yB);
  txt(ctx, 'BPF', 270, 48);
  txt(ctx, 'u_I', 372, 122);
}

// 1) 混频等效：支持默认单二极管 / "乘法器" / "二极管平衡" / "环形"
function drawMixer(ctx, P, variant) {
  P = P || {};
  var v = String(variant || P.variant || '');
  txt(ctx, 'fI = fL - fs', 298, 16);

  if (v.indexOf('乘') >= 0) {
    txt(ctx, '混频-乘法器', 8, 16);
    srcSym(ctx, 42, 95, 11);
    txt(ctx, 'u_s', 10, 99);
    ln(ctx, 42, 106, 42, 145);
    gnd(ctx, 42, 145);
    ln(ctx, 53, 95, 124, 95);

    multSym(ctx, 140, 95, 16);
    txt(ctx, 'X', 136, 72);

    srcSym(ctx, 140, 165, 11);
    txt(ctx, 'u_L', 156, 169);
    ln(ctx, 140, 111, 140, 154);
    ln(ctx, 140, 176, 140, 198);
    gnd(ctx, 140, 198);

    ln(ctx, 156, 95, 198, 95);
    ln(ctx, 198, 95, 198, 58);
    _drawMixerBPF(ctx, 198, false);
    return;
  }

  if (v.indexOf('平衡') >= 0 || v.indexOf('环') >= 0) {
    var isRing = (v.indexOf('环') >= 0);
    txt(ctx, isRing ? '混频-环形' : '混频-二极管平衡', 8, 16);
    srcSym(ctx, 24, 118, 10);
    txt(ctx, 'u_s', 6, 94);
    ln(ctx, 24, 108, 24, 72); ln(ctx, 24, 72, 56, 72);
    ln(ctx, 24, 128, 24, 164); ln(ctx, 24, 164, 56, 164);

    ln(ctx, 56, 72, 56, 82); indV(ctx, 56, 82, 154, 5); ln(ctx, 56, 154, 56, 164);
    xfmrCore(ctx, 69, 76, 160);
    ln(ctx, 80, 72, 80, 82); indV(ctx, 80, 82, 154, 5); ln(ctx, 80, 154, 80, 164);
    txt(ctx, 'T', 65, 62);

    // 中心抽头注入 u_L
    dot(ctx, 80, 118);
    ln(ctx, 80, 118, 96, 118);
    ln(ctx, 96, 118, 96, 194);
    ln(ctx, 96, 194, 114, 194);
    srcSym(ctx, 124, 194, 10);
    txt(ctx, 'u_L', 114, 218);
    ln(ctx, 134, 194, 156, 194);
    gnd(ctx, 156, 194);

    if (isRing) {
      // 顺向成环：A->B->D->C->A，对角二极管错位防重叠
      ln(ctx, 80, 72, 110, 72);
      ln(ctx, 80, 164, 110, 164);
      diodeLine(ctx, 110, 72, 192, 72, 0.5);
      diodeLine(ctx, 110, 164, 192, 164, 0.5);
      diodeLine(ctx, 192, 164, 110, 72, 0.72);
      diodeLine(ctx, 192, 72, 110, 164, 0.28);
      dot(ctx, 110, 72); dot(ctx, 192, 72);
      dot(ctx, 110, 164); dot(ctx, 192, 164);
      txt(ctx, 'D1-D4', 136, 56);
      ln(ctx, 192, 72, 202, 72); ln(ctx, 202, 72, 202, 58);
      ln(ctx, 192, 164, 202, 164); ln(ctx, 202, 164, 202, 178);
      _drawMixerBPF(ctx, 202, true);
    } else {
      ln(ctx, 80, 72, 108, 72);
      diodeLine(ctx, 108, 72, 186, 72, 0.5);
      txt(ctx, 'D1', 142, 60);
      ln(ctx, 80, 164, 108, 164);
      diodeLine(ctx, 108, 164, 186, 164, 0.5);
      txt(ctx, 'D2', 142, 152);
      ln(ctx, 186, 72, 202, 72); ln(ctx, 202, 72, 202, 58);
      ln(ctx, 186, 164, 202, 164); ln(ctx, 202, 164, 202, 178);
      _drawMixerBPF(ctx, 202, true);
    }
    return;
  }

  // 默认：单二极管混频
  txt(ctx, '混频等效', 8, 16);
  srcSym(ctx, 48, 86, 11);
  txt(ctx, 'u_s', 14, 90);
  ln(ctx, 48, 58, 48, 75);
  ln(ctx, 48, 97, 48, 127);
  srcSym(ctx, 48, 138, 11);
  txt(ctx, 'u_L', 14, 142);
  ln(ctx, 48, 149, 48, 178);
  gnd(ctx, 48, 178);

  ln(ctx, 48, 58, 102, 58);
  diodeLine(ctx, 102, 58, 176, 58, 0.5);
  txt(ctx, 'D', 136, 46);
  _drawMixerBPF(ctx, 176, false);
}

// 2) 二极管包络检波 / 同步检波 (variant: "同步")
function drawDetector(ctx, P, variant) {
  P = P || {};
  var v = String(variant || P.variant || '');

  if (v.indexOf('同步') >= 0) {
    txt(ctx, '同步检波', 8, 16);
    srcSym(ctx, 40, 95, 11);
    txt(ctx, 'u_i', 10, 99);
    ln(ctx, 40, 106, 40, 145);
    gnd(ctx, 40, 145);
    ln(ctx, 51, 95, 110, 95);

    multSym(ctx, 126, 95, 16);
    txt(ctx, 'X', 122, 72);

    srcSym(ctx, 126, 166, 11);
    txt(ctx, 'u_L', 142, 170);
    ln(ctx, 126, 111, 126, 155);
    ln(ctx, 126, 177, 126, 198);
    gnd(ctx, 126, 198);

    ln(ctx, 142, 95, 168, 95);
    resH(ctx, 95, 168, 224);
    txt(ctx, 'R', 192, 82);
    ln(ctx, 224, 95, 355, 95);
    ln(ctx, 252, 180, 355, 180);

    capV(ctx, 252, 95, 180);
    dot(ctx, 252, 95); dot(ctx, 252, 180);
    txt(ctx, 'C', 266, 140);
    gnd(ctx, 252, 180);

    resV(ctx, 312, 95, 180);
    dot(ctx, 312, 95); dot(ctx, 312, 180);
    txt(ctx, 'RL', 323, 140);

    openDot(ctx, 355, 95);
    openDot(ctx, 355, 180);
    txt(ctx, 'LPF', 238, 66);
    txt(ctx, 'u_o', 364, 140);
    return;
  }

  // 默认：二极管包络检波
  txt(ctx, '二极管包络检波', 8, 16);
  srcSym(ctx, 48, 122, 12);
  txt(ctx, 'u_i', 12, 120);
  txt(ctx, '(AM)', 8, 134);
  ln(ctx, 48, 68, 48, 110);
  ln(ctx, 48, 134, 48, 178);

  ln(ctx, 48, 68, 98, 68);
  diodeLine(ctx, 98, 68, 162, 68, 0.5);
  txt(ctx, 'D', 126, 54);
  ln(ctx, 162, 68, 254, 68);
  ln(ctx, 48, 178, 355, 178);

  capV(ctx, 200, 68, 178);
  dot(ctx, 200, 68); dot(ctx, 200, 178);
  txt(ctx, 'C', 214, 126);
  gnd(ctx, 200, 178);

  resV(ctx, 254, 68, 178);
  dot(ctx, 254, 68); dot(ctx, 254, 178);
  txt(ctx, 'R', 265, 126);

  if (P.RL) {
    ln(ctx, 254, 68, 272, 68);
    capH(ctx, 68, 272, 306);
    txt(ctx, 'Cc', 282, 54);
    ln(ctx, 306, 68, 355, 68);
    resV(ctx, 320, 68, 178);
    dot(ctx, 320, 68); dot(ctx, 320, 178);
    txt(ctx, 'RL', 330, 126);
  } else {
    ln(ctx, 254, 68, 355, 68);
  }

  openDot(ctx, 355, 68);
  openDot(ctx, 355, 178);
  txt(ctx, '+', 350, 84);
  txt(ctx, 'u_o', 362, 126);
  txt(ctx, '-', 351, 170);
}

// 3) 丙类功放实际馈电线路 (variant: "串馈" / "并馈")
function drawPaFeed(ctx, P, variant) {
  P = P || {};
  var v = String(variant || P.variant || '');
  var isShunt = (v.indexOf('并') >= 0);

  var q = bjt(ctx, 82, 142);
  var bx = ptX(q.b), by = ptY(q.b);
  var cx = ptX(q.c), cy = ptY(q.c);
  var ex = ptX(q.e), ey = ptY(q.e);

  ln(ctx, 32, by, bx, by);
  openDot(ctx, 32, by);
  txt(ctx, 'u_i', 10, by + 4);
  txt(ctx, 'VT', 50, 124);
  ln(ctx, ex, ey, ex, 196);
  gnd(ctx, ex, 196);

  if (!isShunt) {
    // 串馈：回路串在集电极与 Ucc 之间，冷端经 Cc 旁路到地 + 经 Lc 接 Ucc
    txt(ctx, '丙类功放-串馈', 8, 16);
    ln(ctx, cx, cy, cx, 46);
    ln(ctx, cx, 46, 252, 46);

    ln(ctx, 148, 46, 148, 60);
    indV(ctx, 148, 60, 112, 4);
    ln(ctx, 148, 112, 148, 126);
    dot(ctx, 148, 46); dot(ctx, 148, 126);
    txt(ctx, 'L', 130, 90);

    capV(ctx, 198, 46, 126);
    dot(ctx, 198, 46); dot(ctx, 198, 126);
    txt(ctx, 'C', 212, 90);

    resV(ctx, 252, 46, 126);
    dot(ctx, 252, 46); dot(ctx, 252, 126);
    txt(ctx, 'RL', 262, 90);

    ln(ctx, 148, 126, 308, 126);
    capV(ctx, 294, 126, 196);
    dot(ctx, 294, 126);
    gnd(ctx, 294, 196);
    txt(ctx, 'Cc', 308, 166);

    indH(ctx, 126, 308, 356, 3);
    txt(ctx, 'Lc', 324, 112);
    ln(ctx, 356, 126, 368, 126);
    openDot(ctx, 368, 126);
    txt(ctx, '+Ucc', 352, 146);
  } else {
    // 并馈：Lc 从集电极上接 Ucc，Cc 串到回路，回路一端接地
    txt(ctx, '丙类功放-并馈', 8, 16);
    var ny = 102;
    ln(ctx, cx, cy, cx, ny);
    dot(ctx, cx, ny);

    ln(ctx, cx, ny, cx, 88);
    indV(ctx, cx, 44, 88, 4);
    ln(ctx, cx, 44, cx, 32);
    openDot(ctx, cx, 32);
    txt(ctx, '+Ucc', cx + 8, 30);
    txt(ctx, 'Lc', cx + 12, 70);

    ln(ctx, cx, ny, cx + 14, ny);
    capH(ctx, ny, cx + 14, 180);
    txt(ctx, 'Cc', 142, 88);
    ln(ctx, 180, ny, 196, ny);
    ln(ctx, 196, ny, 196, 68);
    ln(ctx, 196, 68, 342, 68);

    ln(ctx, 226, 68, 226, 88);
    indV(ctx, 226, 88, 172, 4);
    ln(ctx, 226, 172, 226, 196);
    dot(ctx, 226, 68); dot(ctx, 226, 196);
    txt(ctx, 'L', 208, 134);

    capV(ctx, 282, 68, 196);
    dot(ctx, 282, 68); dot(ctx, 282, 196);
    txt(ctx, 'C', 296, 134);

    resV(ctx, 342, 68, 196);
    dot(ctx, 342, 68); dot(ctx, 342, 196);
    txt(ctx, 'RL', 354, 134);

    ln(ctx, 226, 196, 342, 196);
    gnd(ctx, 282, 196);
  }
}

// 4) 变容二极管压控振荡器 (2CC1B 对顶 + 三点式 + 偏置扼流/去耦)
function drawVcoVaractor(ctx, P, variant) {
  P = P || {};
  txt(ctx, '变容管VCO', 8, 16);
  txt(ctx, '2CC1B', 248, 28);

  var q = bjt(ctx, 82, 116);
  var bx = ptX(q.b), by = ptY(q.b);
  var cx = ptX(q.c), cy = ptY(q.c);
  var ex = ptX(q.e), ey = ptY(q.e);
  txt(ctx, 'VT', 50, 104);

  ln(ctx, 42, by, bx, by);
  ln(ctx, 42, by, 42, 198);
  ln(ctx, 42, 198, 346, 198);
  gnd(ctx, 42, 198);

  ln(ctx, cx, cy, cx, 44);
  ln(ctx, cx, 44, 270, 44);

  var tapY = (ey > 132 && ey < 168) ? ey : 136;
  capV(ctx, 144, 44, tapY);
  capV(ctx, 144, tapY, 198);
  dot(ctx, 144, 44); dot(ctx, 144, tapY); dot(ctx, 144, 198);
  ln(ctx, ex, ey, ex, tapY);
  ln(ctx, ex, tapY, 144, tapY);
  txt(ctx, 'C1', 158, 90);
  txt(ctx, 'C2', 158, 174);

  ln(ctx, 204, 44, 204, 70);
  indV(ctx, 204, 70, 170, 5);
  ln(ctx, 204, 170, 204, 198);
  dot(ctx, 204, 44); dot(ctx, 204, 198);
  txt(ctx, 'L', 186, 124);
  gnd(ctx, 204, 198);

  varactorV(ctx, 270, 44, 120, 1);
  varactorV(ctx, 270, 120, 198, -1);
  dot(ctx, 270, 44); dot(ctx, 270, 120); dot(ctx, 270, 198);
  txt(ctx, 'VD1', 234, 84);
  txt(ctx, 'VD2', 234, 162);

  ln(ctx, 270, 120, 282, 120);
  indH(ctx, 120, 282, 336, 3);
  txt(ctx, 'Lchoke', 288, 104);
  ln(ctx, 336, 120, 372, 120);
  dot(ctx, 346, 120);
  openDot(ctx, 372, 120);
  txt(ctx, 'Vbias', 352, 104);

  capV(ctx, 346, 120, 198);
  dot(ctx, 346, 198);
  txt(ctx, 'Cd', 360, 164);
}

// 5) 二极管平衡 / 环形调幅 (variant: "平衡" / "环形"，含 "AM" 标叠加直流 E)
function drawDiodeBal(ctx, P, variant) {
  P = P || {};
  var v = String(variant || P.variant || '');
  var isRing = (v.indexOf('环') >= 0);
  var isAM = (v.indexOf('AM') >= 0 || v.indexOf('直流') >= 0);

  txt(ctx, isRing ? '二极管环形调幅' : '二极管平衡调幅', 8, 16);
  txt(ctx, isAM ? 'AM(叠加直流E)' : 'DSB(无载波)', 294, 16);

  // 输入调制信号 u_Om + 变压器 T1（中心抽头次级恒为反相 +/-）
  srcSym(ctx, 26, 112, 10);
  txt(ctx, isAM ? 'u_Om+E' : 'u_Om', 4, 86);
  ln(ctx, 26, 102, 26, 62); ln(ctx, 26, 62, 62, 62);
  ln(ctx, 26, 122, 26, 162); ln(ctx, 26, 162, 62, 162);

  ln(ctx, 62, 62, 62, 72); indV(ctx, 62, 72, 152, 5); ln(ctx, 62, 152, 62, 162);
  xfmrCore(ctx, 76, 68, 156);
  ln(ctx, 88, 62, 88, 72); indV(ctx, 88, 72, 152, 5); ln(ctx, 88, 152, 88, 162);
  txt(ctx, 'T1', 70, 52);
  txt(ctx, '+', 98, 56);
  txt(ctx, '-', 98, 176);

  // 输出变压器 T2 + 负载 RL
  ln(ctx, 250, 62, 250, 72); indV(ctx, 250, 72, 152, 5); ln(ctx, 250, 152, 250, 162);
  xfmrCore(ctx, 264, 68, 156);
  ln(ctx, 276, 62, 276, 72); indV(ctx, 276, 72, 152, 5); ln(ctx, 276, 152, 276, 162);
  txt(ctx, 'T2', 258, 52);

  ln(ctx, 276, 62, 362, 62);
  ln(ctx, 276, 162, 362, 162);
  resV(ctx, 332, 62, 162);
  dot(ctx, 332, 62); dot(ctx, 332, 162);
  txt(ctx, 'RL', 342, 116);
  openDot(ctx, 362, 62);
  openDot(ctx, 362, 162);
  txt(ctx, 'u_o', 368, 116);

  // 中间二极管组与中心抽头载波 u_c
  dot(ctx, 88, 112);
  dot(ctx, 250, 112);
  if (isRing) {
    // 顺向成环：A->B(D1), B->D(D4), D->C(D2), C->A(D3)，对角错位不重叠
    ln(ctx, 88, 62, 122, 62); ln(ctx, 216, 62, 250, 62);
    ln(ctx, 88, 162, 122, 162); ln(ctx, 216, 162, 250, 162);
    diodeLine(ctx, 122, 62, 216, 62, 0.5);
    diodeLine(ctx, 122, 162, 216, 162, 0.5);
    diodeLine(ctx, 216, 162, 122, 62, 0.72);
    diodeLine(ctx, 216, 62, 122, 162, 0.28);
    dot(ctx, 122, 62); dot(ctx, 216, 62);
    dot(ctx, 122, 162); dot(ctx, 216, 162);
    txt(ctx, 'D1', 162, 48);
    txt(ctx, 'D2', 162, 178);
    txt(ctx, 'D3', 124, 108);
    txt(ctx, 'D4', 196, 108);

    // 载波源绕至底部避免穿越交叉桥
    ln(ctx, 88, 112, 104, 112);
    ln(ctx, 104, 112, 104, 200);
    ln(ctx, 104, 200, 159, 200);
    srcSym(ctx, 169, 200, 10);
    ln(ctx, 179, 200, 234, 200);
    ln(ctx, 234, 200, 234, 112);
    ln(ctx, 234, 112, 250, 112);
    txt(ctx, 'u_c', 184, 218);
  } else {
    ln(ctx, 88, 62, 125, 62);
    diodeLine(ctx, 125, 62, 210, 62, 0.5);
    ln(ctx, 210, 62, 250, 62);
    txt(ctx, 'D1', 162, 50);

    ln(ctx, 88, 162, 125, 162);
    diodeLine(ctx, 125, 162, 210, 162, 0.5);
    ln(ctx, 210, 162, 250, 162);
    txt(ctx, 'D2', 162, 180);

    ln(ctx, 88, 112, 158, 112);
    srcSym(ctx, 169, 112, 11);
    ln(ctx, 180, 112, 250, 112);
    txt(ctx, 'u_c', 160, 136);
  }
}

function drawEquiv(spec) {
  let o = spec;
  if (typeof spec === 'string') {
    try { o = JSON.parse(spec); } catch (e) { return 'eq JSON 解析失败'; }
  }
  const ctx = wx.createCanvasContext('eqcv');
  if (!ctx) return 'no ctx';
  ctx.fillStyle = '#000000';
  ctx.fillRect(0, 0, 400, 230);
  ctx.strokeStyle = FG;
  ctx.fillStyle = FG;
  ctx.lineWidth = 2;
  ctx.font = '11px sans-serif';
  const sk = (o && o.skeleton) || 'none';
  const P = (o && o.params) || {};
  var v = (o && (o.variant || (o.params && o.params.variant))) || '';
  if (sk === 'mixer') drawMixer(ctx, P, v);
  else if (sk === 'detector') drawDetector(ctx, P, v);
  else if (sk === 'pa_feed') drawPaFeed(ctx, P, v);
  else if (sk === 'vco_varactor') drawVcoVaractor(ctx, P, v);
  else if (sk === 'diode_bal') drawDiodeBal(ctx, P, v);
  else if (sk === 'parts') {
    resH(ctx, 34, 16, 86); txt(ctx, 'resH', 16, 20);
    diodeLine(ctx, 104, 34, 164, 34); txt(ctx, 'diode', 104, 20);
    varactorV(ctx, 200, 6, 60, 1);
    varactorV(ctx, 236, 6, 60, -1);
    txt(ctx, 'varactor', 190, 70);
    srcSym(ctx, 40, 108, 16); txt(ctx, 'src', 26, 132);
    multSym(ctx, 100, 108, 16); txt(ctx, 'mult', 86, 132);
    xfmrCore(ctx, 160, 86, 132); txt(ctx, 'xfmr', 148, 148);
    dot(ctx, 205, 108); openDot(ctx, 235, 108); txt(ctx, 'dot/openDot', 200, 132);
    diodeLine(ctx, 270, 88, 310, 128); txt(ctx, 'diag', 280, 146);
    ln(ctx, 20, 170, 380, 170);
    txt(ctx, 'parts self-test: 若此处乱/缺符号 => 运行时缺 API', 20, 190);
  } else if (sk === 'frame') {
    ctx.strokeRect(4, 4, 372, 202);
    const xs = [100, 200, 300, 376];
    for (let i = 0; i < xs.length; i++) {
      ln(ctx, xs[i], 4, xs[i], 30);
      txt(ctx, 'x' + xs[i], xs[i] + 2, 42);
    }
    ln(ctx, 4, 100, 376, 100);
    ln(ctx, 4, 200, 376, 200);
    txt(ctx, 'y100', 8, 96);
    txt(ctx, 'y200', 8, 196);
  } else if (sk === 'ce_tank' || sk === 'cb_tank') drawCeTank(ctx, P, sk);
  else if (sk === 'three_point') drawThreePoint(ctx, P, v);
  else ctx.fillText('该拓扑未收录，请手绘', 60, 115);
  if (ctx.flush) ctx.flush();
  return 'ok';
}

// 统一提取 eq 块（优先匹配含 skeleton 的代码块，其次通用块，最后兜底行末裸 JSON）
function extractEq(raw) {
  let text = raw || '（无返回）';
  const reAll = /```(?:eq|json)?\s*(\{[\s\S]*?\})\s*```/g;
  const blocks = [];
  let mm;
  while ((mm = reAll.exec(text)) !== null) blocks.push(mm[1]);
  let cleanText = text.replace(/```(?:eq|json)?\s*\{[\s\S]*?\}\s*```/g, '').trim();
  if (!blocks.length) {
    const bare = text.match(/(\{"skeleton"\s*:[^\n]*\})\s*$/);
    if (!bare) return { cleanText: cleanText || text, spec: null, parseErr: false };
    blocks.push(bare[1]);
    cleanText = text.replace(bare[0], '').trim();
  }
  const pick = blocks.filter(function (b) { return b.indexOf('"skeleton"') >= 0; })[0] || blocks[0];
  if (!cleanText) cleanText = '（无返回）';
  try { return { cleanText: cleanText, spec: JSON.parse(pick), parseErr: false }; }
  catch (e) { return { cleanText: cleanText, spec: null, parseErr: true }; }
}

// ==================== 拍照（含曝光预热，真机实测必需） ====================
async function brightness(blob) {
  try {
    const bmp = await createImageBitmap(blob);
    let cv;
    if (typeof OffscreenCanvas !== 'undefined') { cv = new OffscreenCanvas(32, 24); }
    else { cv = document.createElement('canvas'); cv.width = 32; cv.height = 24; }
    const g = cv.getContext('2d');
    g.drawImage(bmp, 0, 0, 32, 24);
    const d = g.getImageData(0, 0, 32, 24).data;
    let s = 0;
    for (let i = 0; i < d.length; i += 4) s += 0.299 * d[i] + 0.587 * d[i + 1] + 0.114 * d[i + 2];
    const mean = s / (d.length / 4);
    const w = bmp.width, h = bmp.height;
    try { bmp.close && bmp.close(); } catch (e) {}
    return { mean: mean, w: w, h: h };
  } catch (e) { return { mean: -1, w: 0, h: 0 }; }
}

// 从 JPEG 字节里直接读宽高（createImageBitmap 在本机返回 0，改用 SOF 段解析）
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

async function takePhoto(extStream) {
  const own = !extStream;
  const stream = extStream || await navigator.mediaDevices.getUserMedia({ video: true });
  const [track] = stream.getVideoTracks();
  const cap = new ImageCapture(track);
  let v = null;
  try {
    try {
      v = document.createElement('video');
      v.muted = true; v.playsInline = true; v.srcObject = stream;
      v.style.cssText = 'position:fixed;left:-9999px;width:2px;height:2px;opacity:0.01';
      document.body.appendChild(v);
      await v.play();
    } catch (e) {}
    await sleep(extStream ? 300 : 1300);
    let best = null;
    for (let i = 0; i < 2; i++) {
      const blob = await cap.takePhoto({ quality: 'high', mode: 'default', enableSystemPreview: false });
      const buf = await blob.arrayBuffer();
      const br = await brightness(blob);
      const mean = br.mean;
      const dim = jpegSize(buf);
      if (!best || mean > best.mean) best = { buf, mean, blob, w: dim.w, h: dim.h };
      if (mean < 0 || mean > 22) break;
      await sleep(700);
    }
    return { b64: wx.arrayBufferToBase64(best.buf), size: best.buf.byteLength, mean: best.mean, blob: best.blob, w: best.w, h: best.h };
  } finally {
    if (v && v.parentNode) { try { v.parentNode.removeChild(v); } catch (e) {} }
    if (own) { for (const t of stream.getTracks()) t.stop(); }
  }
}

// ==================== 调模型 ====================
async function chat(messages) {
  const res = await fetch(API, {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: 'Bearer ' + CFG.apiKey },
    body: JSON.stringify(Object.assign({ model: CFG.model, messages: messages, max_tokens: CFG.maxTokens, stream: false }, CFG.reasoningEffort ? { reasoning_effort: CFG.reasoningEffort } : {})),
    timeout: 240000,
  });
  if (!res.ok) throw new Error('HTTP ' + res.status);
  const data = await res.json();
  const choice = data.choices && data.choices[0];
  return {
    text: (choice && choice.message && choice.message.content) || '',
    finishReason: (choice && choice.finish_reason) || '',
  };
}

// 流式(SSE)调模型：每收到增量就回调，返回累积文本与 finish_reason
async function chatStream(messages, onDelta) {
  const res = await fetch(API, {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: 'Bearer ' + CFG.apiKey },
    body: JSON.stringify(Object.assign({ model: CFG.model, messages: messages, max_tokens: CFG.maxTokens, stream: true }, CFG.reasoningEffort ? { reasoning_effort: CFG.reasoningEffort } : {})),
    timeout: 240000,
  });
  if (!res.ok) throw new Error('HTTP ' + res.status);
  const dec = new TextDecoder('utf-8');
  const reader = res.body.getReader();
  let text = '', reason = '', finish = '', buf = '';
  while (true) {
    const r = await reader.read();
    if (r.done) break;
    buf += dec.decode(r.value, { stream: true });
    let nl = buf.indexOf('\n');
    while (nl >= 0) {
      const line = buf.slice(0, nl).trim();
      buf = buf.slice(nl + 1);
      if (line.indexOf('data:') === 0) {
        const payload = line.slice(5).trim();
        if (payload && payload !== '[DONE]') {
          try {
            const j = JSON.parse(payload);
            const ch = (j.choices && j.choices[0]) || {};
            const d = ch.delta || {};
            if (d.reasoning_content) reason += d.reasoning_content;
            if (d.content) text += d.content;
            if (ch.finish_reason) finish = ch.finish_reason;
          } catch (e) {}
        }
      }
      nl = buf.indexOf('\n');
    }
    if (onDelta) onDelta(text, reason);
  }
  return { text: text, finishReason: finish, reasoning: reason };
}

// 流式中途：把还没闭合的 ``` 块切掉，免得镜片上滚出半截 JSON
const FENCE = String.fromCharCode(96, 96, 96);
function stripUnclosed(text) {
  const n = text.split(FENCE).length - 1;
  if (n % 2 === 1) {
    const i = text.lastIndexOf(FENCE);
    return text.slice(0, i);
  }
  return text;
}

export default {
  data: {
    focused: false,
    busy: false,
    status: '按确认键 / 点按钮 开取景',
    answer: '',
    answerLines: [],
    scrollTop: 0,
    scrollInto: '',
    ansH: 300,
    elapsed: '',
    showEq: false,
    eqNote: '',
    demoIdx: 0,
    phase: 'idle',
    previewSrc: '',
    shotSrc: '',
    stW: 0,
    stH: 0,
    gL: 0,
    gT: 0,
    gW: 0,
    gH: 0,
  },

  onHide() {
    this.releasePreview();
  },

  onUnload() {
    this.releasePreview();
  },

  onReady() {
    if (CFG.eqDemoList && CFG.eqDemoList.length) {
      const that = this;
      setTimeout(function () { that.paintEq(CFG.eqDemoList[0]); }, 800);
      return;
    }
    if (CFG.eqDemo) {
      const that = this;
      setTimeout(function () { that.paintEq(CFG.eqDemo); }, 800);
    }
  },

  getWh() {
    if (!this._wh) {
      let h = 352;
      try { const w = wx.getWindowInfo(); h = (w && w.windowHeight) || h; } catch (e) {}
      this._wh = h;
    }
    return this._wh;
  },
  calcAnsH() {
    let h = this.getWh() - 16 - 20 - 52;
    if (this.data.shotSrc) h -= (this.data.stH + 8);
    return Math.max(80, Math.round(h));
  },
  syncAnsH() { this.setData({ ansH: this.calcAnsH() }); },
  showAnswer(text) {
    const s = String(text === undefined || text === null ? '' : text);
    const arr = s.split('\n').map(function (line, i) { return { i: i, t: line }; });
    // 换内容后必须把滚动位置拉回顶部（否则继承上次的滚动偏移，屏幕会显示空白）
    this.setData({ answer: s, answerLines: arr, ansH: this.calcAnsH(), scrollTop: 0, scrollInto: '' });
    const self = this;
    setTimeout(function () { self.setData({ scrollInto: 'ansTop' }); }, 60);
  },
  paintEq(spec) {
    if (this._eqTimer) { clearTimeout(this._eqTimer); this._eqTimer = null; }
    let o = spec;
    if (typeof spec === 'string') {
      try { o = JSON.parse(spec); } catch (e) {
        this.setData({ showEq: false, eqNote: '', status: '出图: eq JSON 解析失败' });
        return;
      }
    }
    if (!o || typeof o !== 'object') {
      this.setData({ showEq: false, eqNote: '', status: '出图: 空 spec' });
      return;
    }
    const sk = o.skeleton || 'none';
    const isKnown = KNOWN_SKELETONS.indexOf(sk) >= 0;
    let noteLine = '';
    if (!isKnown) {
      noteLine = o.note ? o.note : '该拓扑未收录，请手绘';
    } else {
      let ps = '';
      if (o.params) {
        const ks = [];
        for (const k in o.params) { if (k !== 'variant' && o.params[k]) ks.push(k + ' ' + o.params[k]); }
        ps = ks.join('｜');
      }
      const head = o.note ? o.note + '｜' : '';
      noteLine = head + '参数：' + (ps || '无') + '（请核对）';
    }
    this.setData({ showEq: true, eqNote: noteLine, ansH: this.calcAnsH() });
    const that = this;
    let tries = 0;
    const tryDraw = function () {
      const r = drawEquiv(o);
      if (r === 'no ctx' && tries < 3) {
        tries++;
        that._eqTimer = setTimeout(tryDraw, 200);
      } else if (r !== 'ok') {
        that.setData({ status: '出图: ' + r });
      }
    };
    this._eqTimer = setTimeout(tryDraw, 500);
  },

  onKeyUp(event) {
    if (CFG.eqDemoList && CFG.eqDemoList.length) {
      if (event.code === 'Enter' || event.code === 'GlobalHook') {
        const i = (this.data.demoIdx + 1) % CFG.eqDemoList.length;
        this.setData({ demoIdx: i });
        this.paintEq(CFG.eqDemoList[i]);
      }
      return;
    }
    if (this._pv) {
      if (event.code === 'Enter' || event.code === 'GlobalHook') this.capture();
      return;
    }
    if (!this.data.focused && (event.code === 'Enter' || event.code === 'GlobalHook')) {
      this.setData({ focused: true });
      return;
    }
    if (this.data.focused && event.code === 'Enter') {
      this.setData({ focused: false });
      this.shoot();
    }
  },

  async openPreview() {
    if (this.data.busy || this._pv) return;
    try {
      this.setData({ status: '正在打开摄像头…', answer: '', answerLines: [], showEq: false, eqNote: '', shotSrc: '' });
      const stream = await navigator.mediaDevices.getUserMedia({ video: { width: { ideal: 1920 }, height: { ideal: 1440 } } });
      const url = URL.createObjectURL(stream);
      this._pv = { stream: stream, url: url };
      this._retryShot = null;
      const track = stream.getVideoTracks()[0];
      let w = 0, h = 0, fw = 0, fh = 0;
      try {
        const st = track.getSettings();
        w = st.width || 0; h = st.height || 0;
      } catch (e) {}
      try {
        const fr = await new ImageCapture(track).grabFrame();
        fw = fr.width || fr.codedWidth || 0;
        fh = fr.height || fr.codedHeight || 0;
        if (fr.close) { try { fr.close(); } catch (e) {} }
      } catch (e) {}
      // 实际画面朝向：grabFrame 取不到时，按本机实测把 settings 对调（settings 报横的，画面与成片是竖的）
      const sw = fw || h || 1440;
      const sh = fh || w || 2560;
      const k = Math.min(400 / sw, (this.getWh() - 16 - 20 - 52) / sh);
      const dw = Math.round(sw * k), dh = Math.round(sh * k);
      this.setData({
        previewSrc: url, phase: 'preview', shotSrc: '',
        stW: dw, stH: dh,
        gW: dw - 2, gH: dh - 2, gL: 1, gT: 1,
        status: '整幅都会拍进去 (' + sw + 'x' + sh + ') → 按确认键拍照',
        ansH: Math.max(0, (this.getWh() - 16 - 20 - 52) - dh - 4)
      });
    } catch (e) {
      this.setData({ status: '开相机失败:' + (e && e.message ? e.message : e) });
    }
  },

  releasePreview(keepStage) {
    const pv = this._pv;
    this._pv = null;
    if (pv) {
      try { pv.stream.getTracks().forEach(function (t) { t.stop(); }); } catch (e) {}
      try { if (pv.url) URL.revokeObjectURL(pv.url); } catch (e) {}
    }
    const d = { previewSrc: '', phase: 'idle', gW: 0, gH: 0, ansH: this.calcAnsH() };
    if (!keepStage) { d.stW = 0; d.stH = 0; }
    if (this.data.previewSrc || !keepStage) this.setData(d);
  },

  async shoot() {
    if (this.data.busy) return;
    if (!this._pv) { this.openPreview(); return; }
    this.capture();
  },

  async capture() {
    if (this.data.busy) return;
    if (this._eqTimer) { clearTimeout(this._eqTimer); this._eqTimer = null; }
    this.setData({ busy: true, answer: '', answerLines: [], scrollTop: 0, status: '正在拍照…', elapsed: '', showEq: false, eqNote: '' });
    const t0 = Date.now();
    try {
      const pv = this._pv;
      let shot;
      if (this._retryShot) {
        shot = this._retryShot;
        this._retryShot = null;
        this.setData({ status: '正在用上次那张照片重试…' });
      } else {
        shot = await takePhoto(pv ? pv.stream : null);
        this.releasePreview(true);
        this._lastShot = shot;
        try {
          const k = Math.min(400 / shot.w, 48 / shot.h, 1);
          this.setData({
            shotSrc: URL.createObjectURL(shot.blob),
            stW: Math.round(shot.w * k), stH: Math.round(shot.h * k),
          });
          this.syncAnsH();
        } catch (e) {}
      }
      const b64 = shot.b64;
      const diag = Math.round(shot.size / 1024) + 'KB ' + shot.w + 'x' + shot.h + ' 亮度' + (shot.mean < 0 ? '?' : Math.round(shot.mean));
      this.setData({ status: '正在思考… ' + diag });

      let rawText = '';
      let finishReason = '';
      if (CFG.gateway) {
        const res = await fetch(CFG.gateway.replace(/\/$/, '') + '/solve', {
          method: 'POST',
          headers: { 'content-type': 'application/json', 'X-Token': CFG.gatewayToken },
          body: JSON.stringify({ image: b64, text: '' }),
          timeout: 240000,
        });
        const j = await res.json();
        rawText = j.answer || j.error || '（无返回）';
      } else {
        const system = await loadPersona();
        this.setData({ status: '正在作答…' });
        const msgs = [
          { role: 'system', content: system },
          { role: 'user', content: [
            { type: 'text', text: '这是眼前的一道《通信电子线路》题目，按人设作答。' },
            { type: 'image_url', image_url: { url: 'data:image/jpeg;base64,' + b64 } }] },
        ];
        if (CFG.stream) {
          let last = 0;
          const self = this;
          const r = await chatStream(msgs, function (tt, rz) {
            const now = Date.now();
            if (now - last < 600) return;
            last = now;
            if (!tt) self.setData({ status: '思考中… 已想 ' + rz.length + ' 字', elapsed: ((now - t0) / 1000).toFixed(1) + 's' });
            else {
              self.setData({ status: '正在写答案… ' + tt.length + ' 字', elapsed: ((now - t0) / 1000).toFixed(1) + 's' });
              self.showAnswer(stripUnclosed(tt));
            }
          });
          rawText = r.text || '（无返回）';
          finishReason = r.finishReason || '';
          this._dbgR = (r.reasoning || '').length; this._dbgC = (r.text || '').length;
        } else {
          const r = await chat(msgs);
          rawText = r.text || '（无返回）';
          finishReason = r.finishReason || '';
        }
      }

      const eq = extractEq(rawText);
      this.showAnswer(finishReason === 'length' && eq.cleanText === '（无返回）' ? '被截断没出结果，再按一次重试' : eq.cleanText);
      let doneMsg = '完成（再按一次可重拍）';
      if (eq.spec) {
        this.paintEq(eq.spec);
      } else if (eq.parseErr) {
        doneMsg = '出图失败: eq JSON 解析错误';
      } else if (finishReason === 'length') {
        doneMsg = '算太久被截断，再按一次重试';
      } else if (/等效电路|交流通路|串馈|并馈|考毕兹|克拉泼|西勒|哈特莱|平衡调幅|环形调幅|包络检波|变容/.test(eq.cleanText)) {
        doneMsg = '完成（未附出图块，可重拍）';
      }
      this._retryShot = null;
      this.setData({ status: doneMsg + ' 拍' + shot.w + 'x' + shot.h + ' ' + Math.round(shot.size / 1024) + 'KB', elapsed: ((Date.now() - t0) / 1000).toFixed(1) + 's' });
    } catch (e) {
      const msg = (e && e.message ? e.message : String(e));
      const isTo = /timeout|timed out/i.test(msg);
      if (isTo && this._lastShot) this._retryShot = this._lastShot;
      this.setData({ status: isTo ? '超时（难题要 60~120s，已把等待放到 240s）：照片已保留，再按一次直接重试  ' : '出错：' + msg });
      this.showAnswer(isTo ? '这次等太久没拿到结果；再按一次按钮，用同一张照片重试（不用重拍）' : '可再按一次重试');
    } finally {
      this.setData({ busy: false });
    }
  },
};
</script>

<page>
  <view class="wrap">
    <text class="status">{{ status }} {{ elapsed }}</text>
    <button class="{{ focused ? 'focused' : '' }}" bindtap="shoot">{{ busy ? '…' : (previewSrc ? '拍照' : '拍题') }}</button>
    <view class="stage" style="width:{{ stW }}px;height:{{ stH }}px;">
      <video class="fill" src="{{ previewSrc }}" autoplay muted style="width:{{ stW }}px;height:{{ stH }}px;"></video>
      <image class="fill" src="{{ shotSrc }}" mode="aspectFit" style="width:{{ stW }}px;height:{{ stH }}px;"></image>
      <view class="guide" style="left:{{ gL }}px;top:{{ gT }}px;width:{{ gW }}px;height:{{ gH }}px;"></view>
    </view>
    <scroll-view class="ans" scroll-y="true" scroll-top="{{ scrollTop }}" scroll-into-view="{{ scrollInto }}" style="height:{{ ansH }}px;">
      <view id="ansTop" class="ansbody" style="min-height:{{ ansH }}px;width:100%;">
        <view class="rowq" style="height:{{ showEq ? 250 : 0 }}px;overflow:hidden;">
          <canvas id="eqcv" width="400" height="230" style="width:400px;height:230px;"></canvas>
          <text class="eqnote">{{ eqNote }}</text>
        </view>
        <view class="row" ink:for="{{ answerLines }}" ink:key="i">
          <text class="text">{{ item.t }}</text>
        </view>
      </view>
    </scroll-view>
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
.status {
  flex-shrink: 0;
  color: #8DA0FF;
  font-size: 14px;
  line-height: 18px;
}
button {
  flex-shrink: 0;
  margin: 8px 0;
  color: #40FF5E;
  border: 1px solid #40ff5d42;
  border-radius: 12px;
  padding: 4px;
  width: 96px;
  text-align: center;
  font-size: 18px;
}
button.focused {
  border: 2px solid #40FF5E;
}
.ans {
  flex-shrink: 0;
  overflow: hidden;
  background-color: #000000;
}
.ansbody {
  display: flex;
  flex-direction: column;
  justify-content: flex-start;
  flex: 1 0 auto;
}
.row {
  flex-shrink: 0;
  min-height: 24px;
}
.text {
  color: #B9FFC6;
  font-size: 18px;
  line-height: 24px;
  white-space: pre-wrap;
}
.rowq {
  flex-shrink: 0;
}
.stage {
  flex-shrink: 0;
  position: relative;
  margin: 4px auto;
  background-color: #000000;
}
.fill {
  position: absolute;
  left: 0;
  top: 0;
}
.guide {
  position: absolute;
  border: 2px solid #40FF5E;
  box-sizing: border-box;
}
.eqnote {
  color: #8DA0FF;
  font-size: 12px;
  line-height: 16px;
}
</style>
