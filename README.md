# 通信电子线路 · 眼镜端 AIUI 助教

把《通信电子线路（高频电子线路）》（南京理工大学电光学院）做成**眼镜端 AI 助教**：
对着**一道题**近拍 → 眼镜里的 AIUI 页面把照片发给大模型 → 镜片上先出「读数」、
再出分小问的结论与算式，需要画图时用 canvas 在镜片里画出交流等效电路 / 框图 / 检波器 / 功放馈电线路。

> 口径与回归用例：2025A 期末试卷、《已布置作业参考答案》38 页。

## 这个项目想解决什么

1. **一图一题**：不追求拍整张卷子，拍一道题（或一个需要画图的电路题）就行。
2. **识准优先**：数字和电路图最容易读错，所以「读数行 + 读不清就不答」是硬性的。
3. **镜片小屏**：352 px 高的窗口，被迫把答案压到十几行、且必须能滚动。
4. **图不能靠模型瞎画**：模型只输出 `{skeleton, variant, params, note}`，
   前端按白名单骨架用 Canvas2D 画。模型给坐标/SVG 一律不接受。

## 结构

```
my-agent/                      AIUI 智能体工程（直接 aix install）
├── pages/index/index.ink      主页：取景/拍照/流式作答/答案滚动/镜片出图
├── pages/draw/draw.ink        独立的骨架画图验证页
├── pages/dbg/dbg.ink          拍照参数测量页（临时工具页）
├── assets/persona.txt         人设（考点、出图协议、口径速查、答题格式）
├── assets/kb.json             知识点 / 答题口径表
├── agent.json, app.json, package.json
└── README-使用说明.md
docs/
├── 交接-骨架绘制给其他AI.md    8 个骨架的几何/电位约定，方便别人接手改
├── 参考资料/                   等效电路 PNG、draw_equiv.py、schlib.py、复习大纲
└── 截图/                       真机截图与 13 张骨架 demo
```

## 部署（Rokid Glasses + AIUI）

```bash
# 1. 填 key（仓库里是占位符，必须换成自己的）
#    my-agent/pages/index/index.ink 第 10 行左右：
#      apiKey: 'YOUR_DEEPSEEK_API_KEY',

# 2. 静态检查 + 安装（眼镜开开发者模式，adb 连上）
aix check my-agent
aix install my-agent -s <ip:port>

# 3. 打开页面
aix launch-page my-agent pages/index/index -s <ip:port>
```

> 换包后**页面实例不会自动重建**：`aix install` 报了 updated，`launch-page` 仍可能跑旧代码。
> 先 `adb shell input keyevent 4` 两次退回，再 launch-page。
> 验收时用一个可见标记（例如改按钮文字）先确认新包真的生效，不要凭「安装成功」判断。

## 关键设计（都是真机踩出来的）

| 主题 | 做法 | 为什么 |
|---|---|---|
| 取景 | `getUserMedia({video:{width:{ideal:1920},height:{ideal:1440}}})` → 设备给 **1512×2016（3:4）** | 9:16 太长；3:4 与 480×640 屏同比例 |
| 定框 | 用 `new ImageCapture(track).grabFrame()` 的宽高定框 | `getSettings()` 报的是转前的 2560×1440，实际帧是 1440×2560，按它算会「框横画面竖」 |
| 布局高度 | `wx.getWindowInfo().windowHeight`（本机 **352**，不是屏高 640） | 上方 ~190 px 是系统 HUD，`100vh` 算出来的高度全错 |
| 滚动 | `<scroll-view scroll-y>` + 每行一个 `<view ink:for>` + 显式 px 高度 | `view` + `overflow-y:auto` 松手就消失；scroll-view 不接受 `flex:1` |
| 隐藏元素 | `style="height:{{ showEq ? 250 : 0 }}px; overflow:hidden"` | `wx:if` 不回收布局空间，隐藏的 230 px canvas 仍占位，把后面的文字顶到盒底 → 看着像「空白」 |
| 作答 | **DeepSeek `stream: true`** + `response.body.getReader()` + `TextDecoder` | 首批 reasoning 增量 0.8 s、首个正文 8.4 s；非流式同题要 62–96 s，早就撞客户端 60 s 超时 |
| 输出格式 | 结论段 `(1)(2)(3)` 一行一个结果 → `——算式——` → 算式段同号对应 | 小屏上要能一眼看出「哪行答的是哪问」 |
| 超时/截断 | `timeout 240 s`、`max_tokens 32768`、`reasoning_effort: low`；被截断/超时都留提示并可复用同一张照片重试 | 难题 reasoning 能到 14–16 k token |
| 不硬答 | 关键条件读不清就只输出 `读不全：缺 X，本题无法作答` | 猜比不答更糟 |

## persona 的硬规矩（assets/persona.txt）

- 正文 ≤ 15 行（含「读数」行）；不用 Markdown 表格、不写代码（eq 块除外）、禁 LaTeX、禁 ASCII 画图。
- **先报读数**：`读数：UΩ=2V、F=1kHz、fc=10MHz…` 让人当场核对。
- **一图一题**：不去找第二题，也不因「没拍整页」拒答。
- **电路图先认连接再判类**：二极管同向=平衡 / 反接=环形、抽头接哪只元件、哪只电容接地。
- 单位一律 ASCII（`Ohm`、`uF`、`uH`、`<=`），因为镜片字体（SimSun）缺 `Ω/μ/≪`。
- 出图只吐 JSON：`{"skeleton":"...","variant":"...","params":{...},"note":"..."}`，未收录写 `none`。

## 镜片上能画的 8 个骨架

`ce_tank`（共射单调谐）、`cb_tank`（共基）、`three_point`（考毕兹/克拉泼/西勒/哈特莱）、
`mixer`（二极管平衡/环形/乘法器）、`detector`（包络/同步）、`pa_feed`（串馈/并馈）、
`vco_varactor`（变容二极管 VCO）、`diode_bal`（平衡/环形调幅）。

几何与电位约定见 `docs/交接-骨架绘制给其他AI.md`。

## 实测（真机 / API 双侧）

- 第八题（3 小问 FM）：8 行、5.8 s，`mf=5 / kf=2.5kHz/V / Δfm=5kHz / SD=20V/MHz` 全对。
- 第七题（两电路对比推导）：reasoning 14.5k、77 s，结论「图4(a) 标准 AM、图4(b) DSB」正确。
- 照片旋转 90°（正/顺时针/逆时针）数值全读对 → 不用做自动转正。
- 坏图三连（裁掉小问 / 整体模糊 / 电路图被截掉）都只输出 3 行「读不全…无法作答」。

## 已知限制

- 依赖 DeepSeek 视觉模型（`deepseek-v4-flash-vision-exp`）；换模型要重测 reasoning 预算与超时。
- `detail: low` 读字会出错（实测把 50nH 读成 50uH），不要用来读数值。
- 眼镜端 API key 在 `.aix` 包里是明文的，对外分发前请换成限额 key。
- 出图只覆盖上述 8 个骨架，别的拓扑模型会回 `none` 并提示「该拓扑未收录，请手绘」。

## License

MIT
