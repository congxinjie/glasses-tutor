# 微处理器助教 · AIUI 眼镜端（怎么用）

拍一张题 → 直连 DeepSeek 视觉模型 → 镜片上显示答案。**只要眼镜（经手机）能联网就能用，不依赖电脑**。

## 目录

```
~/眼镜助手/my-agent/
├── app.json                页面表 + permissions（CAMERA, INTERNET）
├── app.js
├── assets/
│   ├── persona.txt         人设：口径卡 + 20 条红线 + 三类专项 + 输出格式（7 KB）
│   └── kb.json             知识库：221 知识点 + 87 例题（249 KB，压缩后 86 KB）
└── pages/index/index.ink   页面本体：拍照 + 压缩 + 检索 + 调 API + 显示
~/眼镜助手/weizhuti.aix      已打好的安装包（96 KB）
```

`.ink` 是单文件四段结构：`<script def>` 页面配置 / `<script setup>` 逻辑（`data` + `setData`）/ `<page>` 模板 / `<style>` 样式。

## 三步跑起来

```bash
cd ~/眼镜助手/my-agent

# 1. 填 key（改 pages/index/index.ink 顶部的 CFG.apiKey）
#    ⚠ 建议到 DeepSeek 控制台单独建一个限额 key，不要用主 key

# 2. 电脑上先看效果（浏览器里模拟镜片，没有真摄像头）
aix preview .            # 打印 http://127.0.0.1:<port>/ ，浏览器打开
aix check .              # 静态检查，现在是 0 诊断

# 3. 装到眼镜（要先连上 ADB）
aix device               # 看设备状态
aix device set-dev       # 开开发者模式
aix install .            # 把智能体装进眼镜
aix launch-page .        # 调试本地页面（改完 .ink 不用重装）
```

其它命令：`aix pack . -o out.aix` 打包、`aix list out.aix` 看包内文件、`aix preview --html-out x.html` 导出预览 HTML。

## 页面里能改的开关（`pages/index/index.ink` 顶部 CFG）

| 字段 | 说明 |
|---|---|
| `apiKey` | DeepSeek key（**必须填**）|
| `model` | 默认 `deepseek-v4-flash-vision-exp`（有视觉）|
| `maxTokens` | 默认 2000 —— 该模型**先吐 reasoning token**，给小了会只思考不出答案 |
| `twoStage` | `true` = 先用一次便宜调用提关键词 → 本地 BM25 检索知识库 → 再作答（慢 ~2s，原题命中更准）|
| `gateway` | 填 `http://192.168.1.100:8790` 就改走自己电脑上的 Hermes（需同局域网，可拿到我的工具/记忆）|

## 关键 API（已核对官方文档）

| 用途 | 写法 |
|---|---|
| 拍照 | `navigator.mediaDevices.getUserMedia({video:true})` → `new ImageCapture(track)` → `takePhoto({quality:'high', mode:'telephoto', enableSystemPreview:true})` → `Blob` |
| 转 base64 | `await blob.arrayBuffer()` → `wx.arrayBufferToBase64(buf)` |
| 请求 | `fetch(url, {method, headers, body, timeout})`，也可 `wx.request`（回调风格 + `RequestTask.abort()`）|
| 读包内资源 | `fetch('/assets/persona.txt')`（GET/HEAD 可读包根路径）|

`mode` 三档：`telephoto` 2016×1512 横向（**读文字就选这个**）/ `wide` 2016×2688 扫码 / `default` 3024×4032 全画幅。

## 要注意的

1. **域名登记**：AIUI 要求请求域名在开发者后台登记，发布前必须加 `api.deepseek.com`；**自己调试阶段一般不拦**（实测待你确认）。
2. **待实测**：`wx.arrayBufferToBase64` 在真机上对 Blob 的转换、以及 2016×1512 照片 base64 后的上传耗时（走手机蓝牙代理，可能要几秒）。
3. **key 在包里**：`.aix` 能被解包，**别发布、别分享包**。
4. 眼镜上按 **Enter / GlobalHook** 触发拍题；再按一次即重拍。
5. 换人设/题库只改 `assets/persona.txt` 与 `assets/kb.json`，重打包即可。
