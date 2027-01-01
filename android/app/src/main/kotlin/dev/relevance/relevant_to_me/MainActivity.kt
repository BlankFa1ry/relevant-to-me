package dev.relevance.relevant_to_me

import android.Manifest
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.speech.tts.TextToSpeech
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.util.zip.ZipInputStream
import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private var pendingResult: MethodChannel.Result? = null
    private var pendingBookResult: MethodChannel.Result? = null

    // ---- TTS（v0.3 系统朗读）----
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var ttsInitFailed = false
    private var pendingSpeak: String? = null

    // ---- 端侧语义引擎（v0.3 ONNX Runtime）----
    private var ortEnv: OrtEnvironment? = null
    private var ortSession: OrtSession? = null
    private var embedError: String? = null
    private val embedExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickTextFile" -> pickTextFile(result)
                    "pickBookFile" -> pickBookFile(result)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TTS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "speak" -> {
                        val text = call.argument<String>("text") ?: ""
                        speak(text, result)
                    }
                    "stop" -> {
                        pendingSpeak = null
                        try {
                            tts?.stop()
                        } catch (_: Throwable) {
                        }
                        result.success(true)
                    }
                    "isSpeaking" -> result.success(tts?.isSpeaking == true)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EMBED_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isReady" -> {
                        // v0.5.1：真正加载 ONNX 会话并做一次最小推理探测，成功才报就绪；失败时把原因带回 Dart 展示
                        probeReadyAsync(result)
                    }
                    "embed" -> {
                        @Suppress("UNCHECKED_CAST")
                        val ids = call.argument<List<Number>>("inputIds")
                        if (ids == null || ids.isEmpty()) {
                            result.error("BAD_ARGS", "inputIds is empty", null)
                        } else {
                            embedAsync(ids.map { it.toLong() }, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        // v0.7.2 N2：分享卡保存到系统相册（原生 MediaStore，不新增依赖、不申请多余权限）
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MEDIA_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveImageToGallery" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName = call.argument<String>("fileName") ?: "relevant-to-me.png"
                        val mime = call.argument<String>("mimeType") ?: "image/png"
                        if (bytes == null || bytes.isEmpty()) {
                            result.error("BAD_ARGS", "图片数据为空", null)
                        } else {
                            saveImageToGallery(bytes, fileName, mime, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // -------------------------------------------------------------------------
    // v0.7.2 N2：保存图片到相册（Android 10+ 用 MediaStore + IS_PENDING，无需权限；
    // Android 9 及以下无存储权限时返回 PERMISSION_REQUIRED 引导，不申请多余权限；
    // 同目录同名已存在时返回 duplicate=true，不重复插入）
    // -------------------------------------------------------------------------
    private fun saveImageToGallery(bytes: ByteArray, rawName: String, mimeType: String, result: MethodChannel.Result) {
        val safeName = rawName.trim()
            .replace(Regex("[\\\\/:*?\"<>|\\s]+"), "_")
            .ifEmpty { "relevant-to-me.png" }
            .let { if (it.contains('.')) it else "$it.png" }
        Thread {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    val resolver = contentResolver
                    val relPath = "${Environment.DIRECTORY_PICTURES}/RelevantToMe/"
                    var existingUri: Uri? = null
                    resolver.query(
                        MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                        arrayOf(MediaStore.Images.Media._ID),
                        "${MediaStore.Images.Media.DISPLAY_NAME}=? AND ${MediaStore.Images.Media.RELATIVE_PATH}=?",
                        arrayOf(safeName, relPath),
                        null
                    )?.use { c ->
                        if (c.moveToFirst()) {
                            val idx = c.getColumnIndex(MediaStore.Images.Media._ID)
                            if (idx >= 0) {
                                existingUri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, c.getLong(idx))
                            }
                        }
                    }
                    if (existingUri != null) {
                        val payload = mapOf(
                            "ok" to true,
                            "duplicate" to true,
                            "fileName" to safeName,
                            "uri" to existingUri.toString()
                        )
                        runOnUiThread { result.success(payload) }
                        return@Thread
                    }
                    val values = ContentValues().apply {
                        put(MediaStore.Images.Media.DISPLAY_NAME, safeName)
                        put(MediaStore.Images.Media.MIME_TYPE, mimeType)
                        put(MediaStore.Images.Media.RELATIVE_PATH, relPath)
                        put(MediaStore.Images.Media.IS_PENDING, 1)
                    }
                    val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                    if (uri == null) {
                        runOnUiThread { result.error("SAVE_FAILED", "系统相册拒绝写入，请检查存储空间后重试", null) }
                        return@Thread
                    }
                    val out = resolver.openOutputStream(uri)
                    if (out == null) {
                        runOnUiThread { result.error("SAVE_FAILED", "无法打开相册输出流", null) }
                        return@Thread
                    }
                    out.use { it.write(bytes) }
                    val done = ContentValues().apply { put(MediaStore.Images.Media.IS_PENDING, 0) }
                    resolver.update(uri, done, null, null)
                    val payload = mapOf(
                        "ok" to true,
                        "duplicate" to false,
                        "fileName" to safeName,
                        "uri" to uri.toString()
                    )
                    runOnUiThread { result.success(payload) }
                } else {
                    if (checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
                        runOnUiThread {
                            result.error(
                                "PERMISSION_REQUIRED",
                                "Android 9 及以下保存到相册需要存储权限：请在系统设置 → 应用 → 与我有关 → 权限中允许存储，或升级到 Android 10 及以上",
                                null
                            )
                        }
                        return@Thread
                    }
                    val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "RelevantToMe")
                    if (!dir.exists() && !dir.mkdirs()) {
                        runOnUiThread { result.error("SAVE_FAILED", "无法创建相册目录", null) }
                        return@Thread
                    }
                    val file = File(dir, safeName)
                    if (file.exists()) {
                        val payload = mapOf(
                            "ok" to true,
                            "duplicate" to true,
                            "fileName" to safeName,
                            "path" to file.absolutePath
                        )
                        runOnUiThread { result.success(payload) }
                        return@Thread
                    }
                    file.outputStream().use { it.write(bytes) }
                    val payload = mapOf(
                        "ok" to true,
                        "duplicate" to false,
                        "fileName" to safeName,
                        "path" to file.absolutePath
                    )
                    runOnUiThread { result.success(payload) }
                }
            } catch (e: SecurityException) {
                runOnUiThread { result.error("PERMISSION_REQUIRED", "没有保存到相册的权限：请到系统设置允许存储权限后重试", null) }
            } catch (e: Exception) {
                runOnUiThread { result.error("SAVE_FAILED", e.message ?: "保存到相册失败", null) }
            }
        }.start()
    }

    // -------------------------------------------------------------------------
    // 备份文件选择（v0.1）
    // -------------------------------------------------------------------------

    /** 调起系统文件选择器（SAF），把选中的 JSON 备份文件按 UTF-8 文本返回给 Dart。 */
    private fun pickTextFile(result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.error("BUSY", "已有一个文件选择正在进行", null)
            return
        }
        pendingResult = result
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
                putExtra(
                    Intent.EXTRA_MIME_TYPES,
                    arrayOf("application/json", "text/plain", "application/octet-stream")
                )
            }
            startActivityForResult(intent, REQUEST_PICK_FILE)
        } catch (e: Exception) {
            pendingResult = null
            result.error("LAUNCH_FAILED", e.message ?: "无法打开文件选择器", null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_PICK_BOOK) {
            handleBookPickResult(resultCode, data)
            return
        }
        if (requestCode != REQUEST_PICK_FILE) return
        val result = pendingResult ?: return
        pendingResult = null
        val uri: Uri? = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
            if (bytes == null) {
                result.error("READ_FAILED", "无法读取所选文件", null)
                return
            }
            if (bytes.size > MAX_BACKUP_BYTES) {
                result.error("TOO_LARGE", "文件超过 ${MAX_BACKUP_BYTES / (1024 * 1024)}MB，无法导入", null)
                return
            }
            result.success(String(bytes, Charsets.UTF_8))
        } catch (e: Exception) {
            result.error("READ_FAILED", e.message ?: "读取文件失败", null)
        }
    }

    // -------------------------------------------------------------------------
    // v0.7.0 U2：书架本地书籍选择（TXT / Markdown / EPUB）
    // 只读用户主动选择的本地文件；EPUB 用 JDK 自带 ZipInputStream 解析，不新增依赖、不联网。
    // -------------------------------------------------------------------------
    private fun pickBookFile(result: MethodChannel.Result) {
        if (pendingBookResult != null) {
            result.error("BUSY", "已有一个文件选择正在进行", null)
            return
        }
        pendingBookResult = result
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
                putExtra(
                    Intent.EXTRA_MIME_TYPES,
                    arrayOf("text/plain", "text/markdown", "application/epub+zip", "application/octet-stream")
                )
            }
            startActivityForResult(intent, REQUEST_PICK_BOOK)
        } catch (e: Exception) {
            pendingBookResult = null
            result.error("LAUNCH_FAILED", e.message ?: "无法打开文件选择器", null)
        }
    }

    private fun handleBookPickResult(resultCode: Int, data: Intent?) {
        val result = pendingBookResult ?: return
        pendingBookResult = null
        val uri: Uri? = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        Thread {
            try {
                var name = "未命名.txt"
                runCatching {
                    contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                        if (c.moveToFirst()) {
                            val idx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                            if (idx >= 0) name = c.getString(idx) ?: name
                        }
                    }
                }
                val bytes = contentResolver.openInputStream(uri)?.use { input ->
                    val out = ByteArrayOutputStream()
                    val buf = ByteArray(8192)
                    var total = 0
                    while (true) {
                        val n = input.read(buf)
                        if (n <= 0) break
                        total += n
                        if (total > MAX_BOOK_BYTES) {
                            runOnUiThread { result.error("TOO_LARGE", "书籍文件超过 32MB，请先精简后再导入", null) }
                            return@use null
                        }
                        out.write(buf, 0, n)
                    }
                    out.toByteArray()
                } ?: run {
                    runOnUiThread { result.error("READ_FAILED", "无法读取所选文件", null) }
                    return@Thread
                }
                val lower = name.lowercase()
                if (lower.endsWith(".epub")) {
                    val parsed = parseEpubNative(bytes)
                    runOnUiThread { result.success(parsed + mapOf("name" to name, "format" to "epub")) }
                } else {
                    val fmt = if (lower.endsWith(".md") || lower.endsWith(".markdown")) "md" else "txt"
                    runOnUiThread { result.success(mapOf("name" to name, "format" to fmt, "bytes" to bytes)) }
                }
            } catch (e: Exception) {
                runOnUiThread { result.error("READ_FAILED", e.message ?: "解析书籍失败", null) }
            }
        }.start()
    }

    /** 用 ZipInputStream 解析 EPUB：container.xml → OPF → spine → XHTML 纯文本章节。 */
    private fun parseEpubNative(bytes: ByteArray): Map<String, Any> {
        val files = HashMap<String, ByteArray>()
        ZipInputStream(ByteArrayInputStream(bytes)).use { zip ->
            while (true) {
                val entry = zip.nextEntry ?: break
                if (entry.isDirectory) continue
                val out = ByteArrayOutputStream()
                val buf = ByteArray(8192)
                while (true) {
                    val n = zip.read(buf)
                    if (n <= 0) break
                    out.write(buf, 0, n)
                }
                files[entry.name] = out.toByteArray()
            }
        }
        if (files.isEmpty()) throw IllegalStateException("EPUB 无法解压或文件已损坏")
        fun readText(path: String): String = files[path]?.let { String(it, Charsets.UTF_8) } ?: ""
        fun clean(html: String): String {
            var s = html.replace(Regex("(?is)<(script|style)[^>]*>.*?</\\1>"), " ")
            s = s.replace(Regex("(?i)<br\\s*/?>"), "\n")
            s = s.replace(Regex("(?i)</(p|div|h[1-6]|li|tr)>"), "\n")
            s = s.replace(Regex("(?s)<[^>]+>"), "")
            s = s.replace("&nbsp;", " ").replace("&amp;", "&").replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&#39;", "'")
            return s.replace(Regex("[ \\t]+\\n"), "\n").replace(Regex("\\n{3,}"), "\n\n").trim()
        }
        val container = readText("META-INF/container.xml")
        var opfPath = Regex("full-path\\s*=\\s*\"([^\"]+)\"").find(container)?.groupValues?.get(1) ?: ""
        if (opfPath.isEmpty()) opfPath = files.keys.firstOrNull { it.lowercase().endsWith(".opf") } ?: ""
        if (opfPath.isEmpty()) throw IllegalStateException("EPUB 缺少 OPF 文件")
        val opf = readText(opfPath)
        val dir = if (opfPath.contains('/')) opfPath.substringBeforeLast('/') else ""
        val title = clean(Regex("(?is)<dc:title[^>]*>(.*?)</dc:title>").find(opf)?.groupValues?.get(1) ?: "")
        val author = clean(Regex("(?is)<dc:creator[^>]*>(.*?)</dc:creator>").find(opf)?.groupValues?.get(1) ?: "")
        val manifest = HashMap<String, String>()
        Regex("(?is)<item\\b[^>]*>").findAll(opf).forEach { m ->
            val tag = m.value
            val id = Regex("\\bid\\s*=\\s*\"([^\"]+)\"").find(tag)?.groupValues?.get(1)
            val href = Regex("\\bhref\\s*=\\s*\"([^\"]+)\"").find(tag)?.groupValues?.get(1)
            if (id != null && href != null) manifest[id] = java.net.URLDecoder.decode(href, "UTF-8")
        }
        val spine = ArrayList<String>()
        Regex("(?is)<itemref\\b[^>]*>").findAll(opf).forEach { m ->
            val idref = Regex("\\bidref\\s*=\\s*\"([^\"]+)\"").find(m.value)?.groupValues?.get(1)
            if (idref != null && manifest.containsKey(idref)) spine.add(manifest[idref]!!)
        }
        val candidates = if (spine.isNotEmpty()) spine else files.keys.filter {
            val l = it.lowercase(); l.endsWith(".xhtml") || l.endsWith(".html") || l.endsWith(".htm")
        }.sorted()
        val chapters = ArrayList<Map<String, String>>()
        for (href in candidates) {
            val full = if (dir.isEmpty() || href.startsWith("/")) href.trimStart('/') else "$dir/$href"
            val raw = readText(full)
            if (raw.isBlank()) continue
            val body = clean(raw)
            if (body.isBlank()) continue
            val heading = Regex("(?is)<h[1-3][^>]*>(.*?)</h[1-3]>").find(raw)?.groupValues?.get(1)?.let { clean(it) }
            chapters.add(mapOf("title" to (heading?.takeIf { it.isNotBlank() } ?: "第 ${chapters.size + 1} 章"), "body" to body))
        }
        if (chapters.isEmpty()) throw IllegalStateException("EPUB 中没有可读章节")
        return mapOf("title" to title.ifEmpty { nameFromDisposition(title, opfPath) }, "author" to author, "chapters" to chapters)
    }

    private fun nameFromDisposition(title: String, opfPath: String): String =
        if (title.isNotBlank()) title else opfPath.substringAfterLast('/').substringBeforeLast('.')

    // -------------------------------------------------------------------------
    // TTS：系统自带语音引擎朗读文章（不依赖第三方 SDK，不联网也能读）
    // -------------------------------------------------------------------------

    private fun speak(text: String, result: MethodChannel.Result) {
        val clean = text.trim()
        if (clean.isEmpty()) {
            result.success(false)
            return
        }
        if (ttsInitFailed) {
            result.error("TTS_UNAVAILABLE", "这台设备没有可用的系统语音引擎（可在系统设置里安装/启用文字转语音）", null)
            return
        }
        if (ttsReady && tts != null) {
            speakNow(clean)
            result.success(true)
            return
        }
        pendingSpeak = clean
        ensureTts()
        result.success(true)
    }

    private fun ensureTts() {
        if (tts != null) return
        try {
            tts = TextToSpeech(applicationContext) { status ->
                if (status == TextToSpeech.SUCCESS) {
                    val engine = tts
                    if (engine != null) {
                        val lang = engine.setLanguage(Locale.CHINA)
                        if (lang == TextToSpeech.LANG_MISSING_DATA || lang == TextToSpeech.LANG_NOT_SUPPORTED) {
                            // 退而求其次：用默认语言
                            engine.setLanguage(Locale.getDefault())
                        }
                        engine.setSpeechRate(1.0f)
                        ttsReady = true
                        val pending = pendingSpeak
                        pendingSpeak = null
                        if (pending != null) speakNow(pending)
                    }
                } else {
                    ttsInitFailed = true
                    pendingSpeak = null
                }
            }
        } catch (_: Throwable) {
            ttsInitFailed = true
        }
    }

    private fun speakNow(text: String) {
        val engine = tts ?: return
        val chunks = chunkText(text)
        for ((i, chunk) in chunks.withIndex()) {
            val mode = if (i == 0) TextToSpeech.QUEUE_FLUSH else TextToSpeech.QUEUE_ADD
            engine.speak(chunk, mode, null, "relevant_to_me_$i")
        }
    }

    /** 按段落/句子切成 ≤ 2200 字的小块，逐块排队朗读（避免个别引擎长文本被截断） */
    private fun chunkText(text: String): List<String> {
        val max = 2200
        if (text.length <= max) return listOf(text)
        val out = ArrayList<String>()
        var start = 0
        while (start < text.length) {
            var end = minOf(start + max, text.length)
            if (end < text.length) {
                val slice = text.substring(start, end)
                val cut = maxOf(slice.lastIndexOf('\n'), slice.lastIndexOf('。'), slice.lastIndexOf('！'), slice.lastIndexOf('？'))
                if (cut > max / 3) end = start + cut + 1
            }
            out.add(text.substring(start, end))
            start = end
        }
        return out
    }

    // -------------------------------------------------------------------------
    // 端侧语义引擎：ONNX Runtime 跑 bge-small-zh-v1.5 量化模型，输出 CLS 向量
    // -------------------------------------------------------------------------

    private fun hasModelAsset(): Boolean {
        return try {
            val list = applicationContext.assets.list("flutter_assets/assets/models") ?: emptyArray()
            list.any { it.endsWith(".onnx") }
        } catch (_: Throwable) {
            false
        }
    }

    private fun probeReadyAsync(result: MethodChannel.Result) {
        embedExecutor.execute {
            val ok = hasModelAsset() && ensureSessionLocked() && runInferenceProbeLocked()
            val err = if (ok) "" else (embedError ?: if (!hasModelAsset()) "安装包内未找到本地语义模型文件" else "本地语义模型加载或推理探测失败")
            runOnUiThread { result.success(mapOf("ready" to ok, "error" to err)) }
        }
    }

    /** 用 3 个 token 跑一次真实推理，确认会话可运行且输出是有限数值。 */
    private fun runInferenceProbeLocked(): Boolean {
        return try {
            val session = ortSession
            val env = ortEnv
            if (session == null || env == null) {
                embedError = "ONNX 会话未创建"
                return false
            }
            val ids = longArrayOf(101L, 671L, 102L)
            val mask = longArrayOf(1L, 1L, 1L)
            val types = longArrayOf(0L, 0L, 0L)
            val shape = longArrayOf(1L, 3L)
            val inputs = HashMap<String, OnnxTensor>()
            for (name in session.inputNames) {
                val data = when {
                    name.contains("input_ids", ignoreCase = true) -> ids
                    name.contains("attention", ignoreCase = true) -> mask
                    name.contains("token_type", ignoreCase = true) -> types
                    else -> null
                }
                if (data != null) inputs[name] = OnnxTensor.createTensor(env, java.nio.LongBuffer.wrap(data), shape)
            }
            if (inputs.isEmpty()) {
                embedError = "模型输入名不匹配"
                return false
            }
            session.run(inputs).use { out ->
                val t = out.get(0) as OnnxTensor
                val vec = extractCls(t.value)
                val ok = vec.isNotEmpty() && vec.all { it.isFinite() }
                if (!ok) embedError = "推理输出异常（空向量或非有限数值）"
                ok
            }
        } catch (e: Throwable) {
            embedError = e.message ?: e.javaClass.simpleName
            false
        }
    }

    private fun ensureSessionLocked(): Boolean {
        if (ortSession != null) return true
        return try {
            val ctx = applicationContext
            val modelFile = File(ctx.filesDir, "bge-small-zh-v1.5-quantized.onnx")
            if (!modelFile.exists() || modelFile.length() < 1_000_000L) {
                ctx.assets.open("flutter_assets/assets/models/bge-small-zh-v1.5-quantized.onnx").use { input ->
                    modelFile.outputStream().use { output -> input.copyTo(output) }
                }
            }
            val env = OrtEnvironment.getEnvironment()
            val opts = OrtSession.SessionOptions()
            opts.setIntraOpNumThreads(2)
            opts.setOptimizationLevel(OrtSession.SessionOptions.OptLevel.ALL_OPT)
            ortSession = env.createSession(modelFile.absolutePath, opts)
            ortEnv = env
            embedError = null
            true
        } catch (e: Throwable) {
            embedError = e.message ?: e.javaClass.simpleName
            false
        }
    }

    private fun embedAsync(ids: List<Long>, result: MethodChannel.Result) {
        embedExecutor.execute {
            try {
                if (!ensureSessionLocked()) {
                    runOnUiThread { result.error("MODEL_LOAD_FAILED", "本地语义模型加载失败：$embedError", null) }
                    return@execute
                }
                val session = ortSession!!
                val env = ortEnv!!
                val len = ids.size
                val shape = longArrayOf(1L, len.toLong())
                val idsArr = ids.toLongArray()
                val maskArr = LongArray(len) { 1L }
                val typeArr = LongArray(len) { 0L }
                val inputs = HashMap<String, OnnxTensor>()
                val names = session.inputNames
                for (name in names) {
                    val data = when {
                        name.contains("input_ids", ignoreCase = true) -> idsArr
                        name.contains("attention", ignoreCase = true) -> maskArr
                        name.contains("token_type", ignoreCase = true) -> typeArr
                        else -> null
                    }
                    if (data != null) {
                        inputs[name] = OnnxTensor.createTensor(env, java.nio.LongBuffer.wrap(data), shape)
                    }
                }
                // 兜底：输入名非标准时，按顺序喂 input_ids / attention_mask
                if (inputs.isEmpty()) {
                    val list = names.toList()
                    if (list.isNotEmpty()) inputs[list[0]] = OnnxTensor.createTensor(env, java.nio.LongBuffer.wrap(idsArr), shape)
                    if (list.size > 1) inputs[list[1]] = OnnxTensor.createTensor(env, java.nio.LongBuffer.wrap(maskArr), shape)
                }
                session.run(inputs).use { out ->
                    val t = out.get(0) as OnnxTensor
                    val raw = t.value
                    // 输出形状 [1, seq, dim] → 取 CLS（第 0 个 token）向量
                    val vec = extractCls(raw)
                    val norm = Math.sqrt(vec.sumOf { it * it })
                    val normalized = if (norm > 1e-8) DoubleArray(vec.size) { vec[it] / norm } else vec
                    runOnUiThread { result.success(normalized) }
                }
                inputs.values.forEach { runCatching { it.close() } }
            } catch (e: Throwable) {
                runOnUiThread { result.error("EMBED_FAILED", e.message ?: "本地语义计算失败", null) }
            }
        }
    }

    private fun extractCls(raw: Any?): DoubleArray {
        when (raw) {
            is Array<*> -> {
                // [1, seq, dim]：第一维是 batch
                val batch = raw[0]
                if (batch is Array<*>) {
                    val firstToken = batch[0]
                    if (firstToken is FloatArray) return DoubleArray(firstToken.size) { firstToken[it].toDouble() }
                    if (firstToken is DoubleArray) return firstToken
                    if (firstToken is Array<*>) {
                        return DoubleArray(firstToken.size) { ((firstToken[it] as Number).toDouble()) }
                    }
                }
            }
        }
        throw IllegalStateException("无法解析模型输出")
    }

    override fun onDestroy() {
        try {
            tts?.stop()
            tts?.shutdown()
        } catch (_: Throwable) {
        }
        tts = null
        try {
            ortSession?.close()
        } catch (_: Throwable) {
        }
        ortSession = null
        try {
            embedExecutor.shutdown()
        } catch (_: Throwable) {
        }
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL = "dev.relevance.relevant_to_me/backup"
        private const val TTS_CHANNEL = "dev.relevance.relevant_to_me/tts"
        private const val EMBED_CHANNEL = "dev.relevance.relevant_to_me/embedding"
        private const val MEDIA_CHANNEL = "dev.relevance.relevant_to_me/media"
        private const val REQUEST_PICK_FILE = 41021
        private const val REQUEST_PICK_BOOK = 41022
        private const val MAX_BOOK_BYTES = 32 * 1024 * 1024
        // v0.6.2 H5：导入上限从 64MB 提高到 256MB（导出同时剥离冗余 HTML 缓存，1000+ 篇文章备份远小于上限）
        private const val MAX_BACKUP_BYTES = 256 * 1024 * 1024
    }
}