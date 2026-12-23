// 用法（在任意目录）：
//   node "D:\GtHbProj\everyone-can-use-english\转写后端对比测试.mjs" cpu cpu small.en
//   node "D:\GtHbProj\everyone-can-use-english\转写后端对比测试.mjs" dml dml small.en
// 参数：<encoder后端> <decoder后端> <模型> [音频路径]
// 默认音频为 enjoy\samples\jfk.wav（确定有人声，适合做基准）
import * as Echo from "file:///D:/GtHbProj/everyone-can-use-english/enjoy/node_modules/echogarden/dist/api/API.js";

const enc = process.argv[2] || "dml";
const dec = process.argv[3] || enc;
const model = process.argv[4] || "small.en";
const audio = process.argv[5] || "D:/GtHbProj/everyone-can-use-english/enjoy/samples/jfk.wav";

Echo.setGlobalOption("ffmpegPath", "D:/GtHbProj/tools/ffmpeg/bin/ffmpeg.exe");
Echo.setGlobalOption(
  "packageBaseURL",
  "https://hf-mirror.com/echogarden/echogarden-packages/resolve/main/"
);

// 看 onnxruntime 到底报出哪些执行后端
try {
  const ort = await import(
    "file:///D:/GtHbProj/everyone-can-use-english/enjoy/node_modules/onnxruntime-node/dist/index.js"
  );
  const o = ort.default || ort;
  console.log("onnxruntime-node version:", o.env?.versions?.onnx);
  console.log("可用 provider 探测:", typeof o.listSupportedBackends === "function" ? o.listSupportedBackends() : "(无 listSupportedBackends)");
} catch (e) {
  console.log("探测 ort 失败:", e.message);
}

console.log(`\n=== 测试 enc=${enc} dec=${dec} model=${model} ===`);
const t0 = Date.now();
try {
  const result = await Echo.recognize(audio, {
    engine: "whisper",
    language: "en",
    whisper: {
      model,
      encoderProvider: enc,
      decoderProvider: dec,
      temperature: 0.1,
    },
  });
  const ms = Date.now() - t0;
  console.log(`耗时 ${(ms / 1000).toFixed(1)} 秒`);
  console.log("转录文本:", String(result.transcript).trim().slice(0, 300));
  console.log("识别成功");
} catch (e) {
  console.log(`耗时 ${((Date.now() - t0) / 1000).toFixed(1)} 秒`);
  console.log("失败:", e.message);
  console.log(String(e.stack).split("\n").slice(0, 6).join("\n"));
  process.exitCode = 1;
}
