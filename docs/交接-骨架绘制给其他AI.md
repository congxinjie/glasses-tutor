# 交接：给 AIUI 眼镜页面再补 5 个「交流等效电路」骨架

> **状态（2026-12 更新）：5 个骨架已由协作方交付并合入 `pages/index/index.ink`，真机 9 张 demo 全部验收通过。**
> 本文件现在是**验收记录 + 后续增补的规范参考**；再要加新骨架（如混频的其他变体、锁相环、传输线变压器）照第 4 节照样写即可。

> 收件方：接手写代码的另一个 AI。请把下面全部读完再动手，尤其是第 5 节「实测坑」。
> 交付物 = 5 个 canvas 绘制函数 + persona 出图协议里多 5 个 skeleton 名 + 真机截图。

## 1. 背景（为什么做这件事）

项目：Rokid 乐奇眼镜上的 AIUI 页面（`.ink`），课程《通信电子线路》。
流程：**拍题目照片 → DeepSeek 视觉模型作答 → 若题目要「画交流等效电路」→ 模型在答案末尾输出一段 JSON（骨架名 + 参数）→ 页面用 canvas 按骨架描线**。

已经做完并真机验证通过的骨架（**不要改坏它们**）：
- `ce_tank` / `cb_tank`：共射（共基）+ 单调谐回路（电容分压 C1/C2、电感抽头 p、负载 RL、Ro、Rc、Rb）
- `three_point`（variant = 考毕兹 / 克拉泼 / 西勒 / 哈特莱）
- `none`：未收录拓扑时明确写「该拓扑未收录，请手绘」，**绝不硬画**
- `frame`：画布坐标标定用的调试骨架

**你的任务：补 5 个新骨架**（第 4 节给了每个的必需元件与参数槽位）：
`mixer`（混频等效）、`detector`（二极管包络检波）、`pa_feed`（丙类功放实际线路：串馈/并馈）、`vco_varactor`（变容二极管压控振荡器）、`diode_bal`（二极管平衡/环形调幅）。

## 2. 环境与文件

```
工程目录        ~/眼镜助手/my-agent
  页面+全部逻辑   pages/index/index.ink     ← 你要改的就是这个文件（单文件 .ink，四段结构）
  人设（含协议）   assets/persona.txt        ← 出图协议在第「五」节，要加 5 个 skeleton 名
  Agent 定义     agent.json                ← 不用改
参考素材（都在 ~/通信电子线路/）
  raw/*.txt            课件第 3~7 章文字（pdftotext 抽的，公式乱、正文准）
  ocr/*.txt            第 1、2 章 OCR（公式基本不可读，只看正文）
  复习大纲.txt          七章核心考点+必背公式（**口径以它为准**）
  等效电路/*.png        matplotlib 画的 5 张参考图（A 共射 / B Y参数 / C 考毕兹 / D 克拉泼 / E 西勒）
  draw_equiv.py + schlib.py   上面那些图的绘图源码，**几何布局可直接照抄成 canvas 坐标**
```

## 3. 代码接口（`pages/index/index.ink`）

- 已有的绘图 helpers（直接调用，别重写）：`ln(ctx,x1,y1,x2,y2)`、`txt(ctx,s,x,y)`、`resV(ctx,x,yt,yb)`、`capV(ctx,x,yt,yb)`、`capH(ctx,y,xl,xr)`、`indV(ctx,x,yt,yb,n)`、`indH(ctx,y,xl,xr,n)`、`gnd(ctx,x,y)`、`bjt(ctx,x,y)`（返回 `{b,c,e}` 三个引线端点）。
- 分派入口：`drawEquiv(spec)` 里 `if (sk === 'xxx') drawXxx(ctx, P);`，最后统一 `ctx.flush()`。
- **画布尺寸 400×230**（`<canvas id="eqcv" width="400" height="230" style="width:400px;height:230px;"/>`，实测 400 宽全部可见、不裁切）。画布背景 `#000000`，线条/文字色 `#40FF5E`，`ctx.lineWidth = 2`，`ctx.font = '11px sans-serif'`。
- **排版铁律**：**canvas 里只写元件名**（Rc、L、C2…）。数值不要画进画布 —— 页面会自动把 `params` 拼成下方那行「参数：C1 7nF｜C2 17.4nF…（请核对）」。画进去必重叠。
- 每个骨架函数签名：`function drawXxx(ctx, P, variant)`，`P` 就是 JSON 的 `params`；用 `P.C1 || '?'` 取值。
- 骨架 JSON 协议（persona 里已有，照着写）：
  ```eq
  {"skeleton":"ce_tank","params":{"C1":"7nF","C2":"17.4nF","L":"50nH","RL":"80Ω","p2":"0.55","n":"C1/(C1+C2)=0.287"},"note":"电容分压+电感抽头双部分接入"}
  ```
  正则：`` /```(?:eq|json)?\s*(\{[\s\S]*?\})\s*```/ `` （两者都能匹配，别改）。

### 3.1 已经合入的补充辅助函数（**不要再重复写一遍**，直接用）

`pages/index/index.ink` 里已有（2026-12 由协作方提供并已真机自检通过）：

| 函数 | 作用 |
|---|---|
| `dot(ctx,x,y)` / `openDot(ctx,x,y)` | 实心 / 空心节点 |
| `resH(ctx,y,xl,xr)` | 横放矩形电阻（`strokeRect`）|
| `diodeLine(ctx,x1,y1,x2,y2)` | **任意角度**二极管（水平/竖直/斜向/环形通用，三角+横杠）|
| `varactorV(ctx,x,yt,yb,dir)` | 竖直变容二极管（三角 + 双极板；`dir>=0` 向下，`<0` 向上；含 yt>yb 保护）|
| `srcSym(ctx,cx,cy,r)` | 交流信号源（圆 + 折线正弦，不依赖字体符号）|
| `multSym(ctx,cx,cy,r)` | 乘法器（圆 + X）|
| `xfmrCore(ctx,xMid,yt,yb)` | 变压器双铁芯线（含 yt>yb 保护）|
| `ptX(p)` / `ptY(p)` | 点坐标取值（数组或 {x,y} 都吃）|

**真机实测确认可用的 Canvas API**（本机 RG-glasses / Ink 0.22）：
`beginPath / moveTo / lineTo / closePath / arc / stroke / fill / fillRect / fillText / strokeRect / flush`，以及属性 `strokeStyle / fillStyle / lineWidth / font`。
⇒ 所以上面的 `strokeRect`、`closePath`、`fill` 都能用，放心写。

**自检手段**：工程里留了一个 `skeleton:"parts"` 的符号自检骨架（画 resH / diode / varactor / src / mult / xfmr / dot / openDot / 斜向二极管 + 一行文字）。
改完辅助函数后把 `CFG.eqDemo` 设成 `'{"skeleton":"parts","params":{},"note":"自检"}'` 装一次截图，**十秒确认这 9 个符号都对**；验完记得把 `eqDemo` 改回 `''`。

## 4. 五个骨架要做成什么样（必需元件 + 参数槽位）

| skeleton | 必需画出的元件 | 参数槽位（params）| 备注 |
|---|---|---|---|
| `mixer` | 两个输入源（u_s 信号、u_L 本振）→ 非线性器件（二极管或乘法器符号）→ 带通滤波器（画 LC 回路）→ 中频输出；标 f_I = f_L − f_s | `us` `uL` `fI` `L` `C` `RL` | 若有平衡/环形形式用 `variant:"二极管平衡"/"环形"/"乘法器"` |
| `detector` | 二极管 + 并联 RC（R、C 各一支） + 输入高频、输出 u_Ω；惰性/底部切削两个条件写进 note | `R` `C` `Rd` `m` `RL` | 同步检波用 `variant:"同步"`（多画一个本振+乘法器）|
| `pa_feed` | 三极管 + 谐振回路 + 馈电：**串馈**=回路串在集电极与 Ucc 之间、电源端并 `Cc`（旁路到地）+ `Lc`；**并馈**=`Lc` 从集电极上接 Ucc、`Cc` 串到回路、回路一端接地。两种都要能画，用 `variant:"串馈"/"并馈"` | `Ucc` `Lc` `Cc` `L` `C` `RL` `Icm` | 串馈使 Ucc/Lc/Cc 处于高频地电位；并馈使回路一端直流地电位（写进 note）|
| `vco_varactor` | 三极管 + 三点式回路 + **2CC1B 变容管对（两只对顶）** + 偏置电压经 `L` 扼流 + `1000pF` 去耦 + 幅值| `Cj` `L` `C1` `C2` `Vbias` `Lchoke` | Cj = C0/(1+u/UB)^n，f0≈1/(2π√(L·C_Σ))；参考 2025A 第六大题 |
| `diode_bal` | 两只二极管 + 中心抽头变压器 T + 负载 RL；标出 u_Ω / u_c 的注入极性（反相 = DSB；同相 = 标准 AM）；note 写 ω_c±Ω / 含不含载波 | `gD` `n` `RL` `Uc` `UΩ` | `variant:"平衡"/"环形"`；开关函数 K(ωct)=½+(2/π)cosωct−… 写进 note |

## 5. 实测坑（血泪，必须遵守）

1. **竖放电感受参数顺序影响**：canvas 的 y 向下增大。`indV(ctx,x,yt,yb,n)` 里已加 `if (yt<yb) swap`；**你自己新写的函数也要有**，否则算出负 step，弧根本不画 → 现象是「元件凭空消失」（我在这上面浪费了两轮安装）。
2. **运行时没有 DOM**：没有 `document`、没有 `wx.createSelectorQuery`、没有 `this.createSelectorQuery`。只有 `wx.createCanvasContext('eqcv')`（拿到 null 就退）。别写隐藏 `<video>`/`<canvas>` 那套。
3. **Canvas 属性名用标准 2D**：`ctx.strokeStyle = …`、`ctx.lineWidth = …`、`ctx.fillStyle = …`。写成 `ctx.setStrokeStyle()` 会 `TypeError: not a function`。提交用 `ctx.flush()`。
4. **`<canvas>` 必须写内联 style**（`style="width:400px;height:230px;"`）**同时**给 `width`/`height` 属性；只用 CSS class 会塌成 0 高，什么都看不到。
5. **条件渲染**：`wx:if="{{ showEq }}"` 可用，但 `setData({showEq:true})` 后要 **等 ~500 ms** 再 `createCanvasContext`（等挂载）。
6. **SVG 不可用**：`<image src="x.svg">` 会被渲成一块纯色绿矩形（tint-color 的 alpha 遮罩），别想用 SVG 走捷径。
7. **中文字体缺字形**：`≪`、`⇒`、下标 `₂`、`Ω` 在 SimSun 有些会变方块。图里和文案一律用 ASCII（`<<`、`->`、`C2`）。

## 6. 工作流（命令，直接抄）

```bash
# 1) 改代码后静态检查
cd ~/眼镜助手/my-agent && aix check .          # 必须 0 diagnostic

# 2) 无线 ADB（端口会变，用 mdns 查）
adb mdns services | grep _adb-tls-connect     # 拿 IP:端口
adb connect <IP:端口>; adb devices -l
S=<serial>

# 3) 装到眼镜并打开
aix install . -s $S
adb -s $S shell input keyevent 4              # ⚠ 先按返回，否则设备还在跑旧页面
aix launch-page . pages/index/index -s $S
adb -s $S exec-out screencap -p > shot.png    # 截图验收（自己看，别瞎猜）
```

**不用真拍照也能验渲染**：把 `CFG.eqDemo` 填成一段骨架 JSON（例如
`'{"skeleton":"pa_feed","variant":"并馈","params":{"Ucc":"12V","Lc":"10μH","Cc":"1000pF","L":"1μH","C":"100pF","RL":"50Ω"},"note":"并馈"}'`），
页面 `onReady` 会自动 `paintEq()` 画出来 —— 装一次验一张。**五个骨架各写一条 demo JSON 逐个截图**，全过了再把 `eqDemo` 改回 `''` 装最终版。

## 7. 验收标准（交付前自检）

- [ ] `aix check .` = 0 diagnostic
- [ ] 5 个骨架在真机上各出一张截图，元件齐全、标签不重叠、不出画布
- [ ] `ce_tank` / `three_point` 两张老图**仍然正常**（回归）
- [ ] 传未知 skeleton → 页面显示「该拓扑未收录，请手绘」（不是空白）
- [ ] `CFG.eqDemo` 已改回 `''`
- [ ] `assets/persona.txt` 的出图协议里已把 5 个新 skeleton 名和参数槽位列出（模型才知道能选）
- [ ] 附带一句：模型实测一次（把新题目文本直接调 DeepSeek，看它是否吐出正确 skeleton）

## 8. 禁止事项

- ❌ **不要改 `CFG.apiKey` 那一行**（文件里是真 key；要整体重写文件就先用占位符 `__DEEPSEEK_KEY__` 再找我注入，或者只用 patch 局部改）。
- ❌ 不要把 key/口令写进任何文档或提交到外部。
- ❌ 不要改 `agent.json` 里的 `agentId`（`develop.rokid.agent.89798709-…`）。
- ❌ 不要发布到商店 / 不要提审（自用即可）。
- ❌ 不要让模型输出坐标/SVG/路径；它只负责「选骨架 + 填参数」。未收录拓扑就 `"none"`。
