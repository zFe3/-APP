package cn.pcxx.student_overview

import android.app.Activity
import android.content.Intent
import android.os.Handler
import android.os.Looper
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.text.PDFTextStripper
import com.tom_roush.pdfbox.text.TextPosition
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingPick: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "pickPdf") {
                    if (pendingPick != null) {
                        result.error("busy", "正在选文件", null)
                        return@setMethodCallHandler
                    }
                    pendingPick = result
                    try {
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/pdf"
                        }
                        startActivityForResult(intent, REQ_PICK_PDF)
                    } catch (t: Throwable) {
                        pendingPick = null
                        result.error("pick_failed", "没能打开文件选择器", null)
                    }
                    return@setMethodCallHandler
                }
                if (call.method != "extractWords") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val path = call.argument<String>("path")
                if (path.isNullOrEmpty()) {
                    result.error("bad_args", "缺少 PDF 路径", null)
                    return@setMethodCallHandler
                }
                Thread {
                    try {
                        val payload = extract(path)
                        mainHandler.post { result.success(payload) }
                    } catch (t: Throwable) {
                        mainHandler.post {
                            result.error(
                                "pdf_failed",
                                "${t.javaClass.simpleName}: ${t.message}",
                                null,
                            )
                        }
                    }
                }.start()
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQ_PICK_PDF) return
        val pending = pendingPick ?: return
        pendingPick = null
        if (resultCode != Activity.RESULT_OK) {
            pending.success(null)
            return
        }
        val uri = data?.data
        if (uri == null) {
            pending.success(null)
            return
        }
        try {
            val out = File(cacheDir, "timetable_import.pdf")
            contentResolver.openInputStream(uri)?.use { input ->
                out.outputStream().use { output -> input.copyTo(output) }
            } ?: throw IllegalStateException("读取 PDF 失败")
            pending.success(out.absolutePath)
        } catch (t: Throwable) {
            pending.error("pick_failed", "读取 PDF 失败", null)
        }
    }

    private fun extract(path: String): Map<String, Any> {
        if (!PDFBoxResourceLoader.isReady()) {
            PDFBoxResourceLoader.init(applicationContext)
        }
        PDDocument.load(File(path)).use { doc ->
            val page = doc.getPage(0)
            val box = page.cropBox
            val glyphs = ArrayList<Glyph>()
            val stripper = object : PDFTextStripper() {
                override fun processTextPosition(text: TextPosition) {
                    val s = text.unicode ?: return
                    if (s.isBlank()) return
                    glyphs.add(
                        Glyph(
                            ch = s,
                            x = text.xDirAdj,
                            y = text.yDirAdj,
                            w = text.widthDirAdj,
                            h = text.heightDir,
                            fs = text.fontSizeInPt,
                        ),
                    )
                }
            }
            stripper.sortByPosition = true
            stripper.startPage = 1
            stripper.endPage = 1
            stripper.getText(doc)
            return mapOf(
                "pageWidth" to box.width.toDouble(),
                "pageHeight" to box.height.toDouble(),
                "tokens" to toTokens(glyphs),
            )
        }
    }

    private data class Glyph(
        val ch: String,
        val x: Float,
        val y: Float,
        val w: Float,
        val h: Float,
        val fs: Float,
    )

    private fun toTokens(glyphs: List<Glyph>): List<Map<String, Any>> {
        if (glyphs.isEmpty()) return emptyList()
        val sorted = glyphs.sortedWith(compareBy<Glyph> { it.y }.thenBy { it.x })
        val lines = ArrayList<MutableList<Glyph>>()
        for (g in sorted) {
            val last = lines.lastOrNull()
            if (last != null) {
                val refY = last.sumOf { it.y.toDouble() } / last.size
                val refFs = last.maxOf { it.fs }
                if (kotlin.math.abs(g.y - refY) <= kotlin.math.max(2.0, refFs * 0.5)) {
                    last.add(g)
                    continue
                }
            }
            lines.add(mutableListOf(g))
        }
        val out = ArrayList<Map<String, Any>>()
        for (line in lines) {
            val ordered = line.sortedBy { it.x }
            var start = 0
            for (i in 1..ordered.size) {
                val prev = ordered[i - 1]
                val split =
                    i == ordered.size ||
                        (ordered[i].x - (prev.x + prev.w)) > kotlin.math.max(2.0, prev.fs * 0.45)
                if (!split) continue
                val part = ordered.subList(start, i)
                out.add(
                    mapOf(
                        "t" to part.joinToString("") { it.ch },
                        "x" to part.minOf { it.x }.toDouble(),
                        "x1" to part.maxOf { it.x + it.w }.toDouble(),
                        "y" to (part.sumOf { it.y.toDouble() } / part.size),
                        "h" to part.maxOf { it.h }.toDouble(),
                        "fs" to part.maxOf { it.fs }.toDouble(),
                    ),
                )
                start = i
            }
        }
        return out
    }

    companion object {
        private const val CHANNEL = "cn.pcxx.student_overview/pdf"
        private const val REQ_PICK_PDF = 4192
    }
}
