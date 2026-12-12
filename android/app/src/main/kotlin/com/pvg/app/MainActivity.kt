package com.pvg.app

import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pvg/whatsapp")
            .setMethodCallHandler { call, result ->
                if (call.method != "shareFile") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    val path = call.argument<String>("path")!!
                    val phone = call.argument<String>("phone")!!
                    val text = call.argument<String>("text")
                    result.success(shareToWhatsApp(File(path), phone, text))
                } catch (e: Exception) {
                    result.error("share_failed", e.message, null)
                }
            }
    }

    /** Opens the customer's WhatsApp chat with [file] attached. Returns false
     *  when neither WhatsApp nor WhatsApp Business is installed. */
    private fun shareToWhatsApp(file: File, phone: String, text: String?): Boolean {
        val uri = FileProvider.getUriForFile(this, "$packageName.pvg_files", file)
        for (pkg in listOf("com.whatsapp", "com.whatsapp.w4b")) {
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "application/pdf"
                setPackage(pkg)
                putExtra(Intent.EXTRA_STREAM, uri)
                if (!text.isNullOrEmpty()) putExtra(Intent.EXTRA_TEXT, text)
                // Targets the chat with this number (digits incl. country code).
                putExtra("jid", "$phone@s.whatsapp.net")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            if (intent.resolveActivity(packageManager) != null) {
                startActivity(intent)
                return true
            }
        }
        return false
    }
}
