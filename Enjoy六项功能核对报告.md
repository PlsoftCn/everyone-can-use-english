# Enjoy 六项功能核对报告

**核对对象**：`D:\GtHbProj\everyone-can-use-english`（`enjoy` 桌面版，HEAD `3d799132`，version 0.7.9，2026-06-29）
**核对方式**：逐项在源码里定位入口 → 追调用链 → 判断「本地能不能跑通 / 卡在哪个网络出口」
**核对日期**：2026-12-17

---

## 一句话结论

视频里列的这些功能，**代码里全都有对应页面**，但它们分两类：一类只依赖本机（听/转写/字幕/跟读），一类每次点击都要向官方服务器换一个令牌（发音评估、语音朗读、AI 对话）。你现在是"本机模式"（无 accessToken），所以后者一点就失败——不是装坏了，是出口被掐了。唯一对不上的是"100 天对话"，这个仓库里没有任何相关代码。

---

## 核对总表

| 视频里的叫法 | 仓库里的实现 | 本机现状 | 卡点 | 能不能救 |
|---|---|---|---|---|
| 100 天对话 | 查无此项 | — | — | 见下文第三节 |
| AI 对话 | `/chats`、`/conversations`（侧栏 "AI Assistant"） | 点了必失败 | `gpt_engine` 指向官方云 `enjoyai`，无 token | 能，配 ollama（全离线）或自填 OpenAI key |
| 听写字幕 | `/audios` 音频页，Whisper 本地转写 + 逐句时间轴字幕 | 可用（已跑通） | 无 | 已经是本地跑的，今天刚切到 DML 提速 |
| 电子书精读 | `/documents`，支持 epub / md / html / txt | 能导入能读；**翻译和朗读失败** | 翻译走 `gpt_engine`、朗读走 `tts_config`，两者都是官方云 | 能，同 AI 对话 + 换 TTS 引擎 |
| 发音评估 | `/pronunciation_assessments` | 点了必失败 | 需向官方云要 Azure 临时令牌 | 半能，代码里已有 Azure SDK 实现但没接线，自备 key 可救 |
| 语音朗读 | `use-speech`，供对话/文档/AI 消息朗读 | 点了必失败 | `tts_config.engine = enjoyai` | 能，改 `openai` 引擎 + 自填 baseUrl 指向本地 TTS |

---

## 一、逐项的代码证据

### 1. AI 对话（`/chats` + `/conversations`）

- 侧栏两个入口：`src/renderer/components/layouts/sidebar.tsx:116`（`/chats`）、`:174`（`/conversations`，标签就是"AI Assistant"）。
- 引擎可选三档：`components/gpt-providers.tsx`——`enjoyai`（官方云）、`openai`（需 key，含 `baseUrl` 可改）、`ollama`（`http://localhost:11434`，可完全离线）。
- 你现在 `user_settings.gpt_engine = {"name":"enjoyai", ...}`，而 `enjoyai` 的请求会带上官方 accessToken —— 本机模式注入的假账号没有 token，所以请求必定 401/超时。

### 2. 听写字幕（`/audios`）

- 音频页 `pages/audio.tsx`，转写走 `main/echogarden.ts` 的 `recognize`，引擎 `whisper`，模型与 provider 存在 `user_settings.echogarden`。
- 转写结果按句切分成 segments，播放器逐句高亮 + 单句循环 + 录音跟读 —— 你库里那条 `01 Shanghaizk 2006 年` 就是这么跑的。
- **注意**：这个版本**没有"遮词盲听"式的听写模式**（全仓搜 `dictation` 为 0 命中）。视频里那种"单词先盖住、打对才显示"的听写，属于新版商业版 Enjoy（app.enjoy.bot）的能力，不在这个仓库里。

### 3. 电子书精读（`/documents`）

- 支持格式硬编码在 `src/constants/index.ts`：`export const DocumentFormats = ["epub", "md", "markdown", "html", "txt"];` —— **不支持 PDF**。
- 渲染器三套：`document-epub-renderer.tsx` / `document-html-renderer.tsx` / `document-text-renderer.tsx`。
- 精读时点词查词典是本地的（`lib/dictionaries/cam_dict.refined.sqlite`，63.9 MB）；但两件"增值"动作要云：
  - 逐句翻译 → `gpt_engine`（`document-config-form.tsx` 的 `autoTranslate`）
  - 逐句朗读 → `tts`（默认 `engine: "enjoyai", model: "openai/tts-1"`，见 `documents/document-add-button.tsx:57`）
- 结论：**能读、能点词、能记笔记；翻译和朗读现在是死的**。

### 4. 发音评估（`/pronunciation_assessments`）

- 页面 `pages/pronunciation-assessments/{index,new}.tsx`，核心逻辑在 `hooks/use-pronunciation-assessments.tsx`。
- 关键三行（第 36-43 行）：调 `webApi.generateSpeechToken({ purpose: "pronunciation_assessment" })` 拿到 `{id, token, region}`，再用 `microsoft-cognitiveservices-speech-sdk` 请求 Azure 评分。
- 也就是说：**评分本身在微软云上跑，Enjoy 只是代你换一张 30 秒有效的临时票**。没有官方账号 = 拿不到票 = 必失败。
- 官方文档（1000h.org）也写了这是收费功能，按次扣余额。
- 彩蛋：`src/main/azure-speech-sdk.ts` 里有**完整可用的 `pronunciationAssessment()` 实现**（音素级、IPA），但整个仓库**没有任何地方调用它**——是个留好的口子，接线就能用自己的 Azure key 跑。

### 5. 语音朗读（TTS）

- `hooks/use-speech.tsx` 两条分支：
  - `azureTTS`：需 `webApi.generateSpeechToken` → 官方云（现在必死）
  - `openaiTTS`：走 `OpenAI` SDK，`baseURL` 可自填（`components/conversations/tts-providers.tsx` 里 `openai` 的 `configurable: ["model","language","voice","baseUrl"]`）
- 所以朗读是**六项里最容易救活的**：只要有一个 OpenAI 兼容的 `/v1/audio/speech` 接口，填进去就能用，不需要官方账号。

---

## 二、"100 天对话"这条为什么查不到

证据：全仓（排除 node_modules）搜 `100 天` / `100天` / `100-day` / `100Day` / `challenge` / `打卡`，**0 命中**；侧栏 11 个入口里也没有这一项。

三种可能，按可能性排序：

1. **视频讲的是官方课程内容，不是 App 功能。** 课程页（`pages/courses/index.tsx:26`）的内容全部来自 `webApi`，本地模式下拿不到任何课程，所以你界面上是空白——视频作者账号里能看到"100 天"这种课程/计划，你这里看不到。
2. **视频是新版商业版 Enjoy**（`api.getenjoyapp.com` / `app.enjoy.bot`）。它把听/跟读/听写/发音评估/Craft 重做了一遍，标注"基于 AGPL-3.0 开源"，但**前端是新写的，不是这个仓库**。
3. 视频作者自己改造/汉化过侧栏文案。

要坐实是哪一种，最快的办法：把视频里那一屏**截图**发我（或告诉我视频标题/作者），我按界面对应到具体版本。仅凭口述的六个词，只能判断到这一层。

---

## 三、想让它们真跑起来，按性价比排序

### 第一步（30 分钟，免费，收益最大）：AI 对话 + 电子书翻译

装 Ollama → 拉一个能跑的小模型（`qwen2.5:7b` 这类，32 GB 内存够）→ 设置里把 AI 引擎从 `enjoyai` 换成 `ollama`。
一次性解决：AI 对话、文档逐句翻译、AI 讲解句子。全程不联网、不花钱。

### 第二步（20 分钟，免费）：语音朗读

在本机起一个 OpenAI 兼容的 TTS 服务（`openai-edge-tts` 这类，本质是调 Edge 的在线语音，接口伪装成 OpenAI 格式），设置里 TTS 引擎选 `openai`，`baseUrl` 填 `http://127.0.0.1:端口/v1`，模型 `tts-1`，音色 `alloy`。
解决：文档朗读、AI 消息朗读、对话语音。

### 第三步（1 小时 + 要花钱，可选）：发音评估

两条路：

- **自己申请 Azure 语音 key**（免费层 F0 有每月若干小时额度，具体额度以 Azure 页面为准），然后把 `main/azure-speech-sdk.ts` 接上：把 `webApi.generateSpeechToken` 换成 `SpeechConfig.fromSubscription(key, region)`，加一个 ipc 通道，设置页加两个输入框。工作量约 1 小时，之后评分完全走你自己的 key，不经过 Enjoy 官方。
- **不折腾**：这一项本来就是"参考性质"（官方文档也承认它只评单词发音对错、评不了语调），真要用可以拿别的工具单独测。

---

## 四、证据清单（可自行复核）

| 结论 | 文件:行 |
|---|---|
| 侧栏 11 个入口，无"100 天" | `src/renderer/components/layouts/sidebar.tsx:107-211` |
| AI 引擎三档 + ollama 本地地址 | `src/renderer/components/gpt-providers.tsx:4,36,59` |
| 发音评估需云端令牌 | `src/renderer/hooks/use-pronunciation-assessments.tsx:36` |
| Azure 评分实现已存在但未接线 | `src/main/azure-speech-sdk.ts:13`（全仓无调用点） |
| TTS azure 分支需令牌 / openai 分支可改 baseUrl | `src/renderer/hooks/use-speech.tsx:91`、`components/conversations/tts-providers.tsx:736` |
| 文档支持格式（无 PDF） | `src/constants/index.ts`（`DocumentFormats`） |
| 文档默认 TTS 走官方云 | `src/renderer/components/documents/document-add-button.tsx:57` |
| 课程内容全部来自 webApi | `src/renderer/pages/courses/index.tsx:26` |
| 无听写（遮词）模式 | 全仓搜 `dictation`，0 命中 |