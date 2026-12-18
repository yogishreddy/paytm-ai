package com.example.paytm_shield

import android.app.Activity
import android.content.Intent
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "shield/image")
            .setMethodCallHandler { call, result ->
                if (call.method !in listOf("qr", "text")) {
                    result.notImplemented()
                } else if (pending != null) {
                    result.error("busy", "Picker in use", null)
                } else {
                    pending = result
                    try {
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            type = "image/*"
                            addCategory(Intent.CATEGORY_OPENABLE)
                        }
                        startActivityForResult(intent, if (call.method == "qr") 812 else 813)
                    } catch (e: Exception) {
                        pending = null
                        result.error("picker", "Picker unavailable", null)
                    }
                }
            }
    }

    @Deprecated("Flutter activity result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode !in 812..813) return
        val result = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            val image = InputImage.fromFilePath(this, uri)
            if (requestCode == 812) {
                val scanner = BarcodeScanning.getClient()
                scanner.process(image).addOnCompleteListener { task ->
                    scanner.close()
                    result.success(if (task.isSuccessful) task.result.singleOrNull()?.rawValue ?: "" else "")
                }
            } else {
                val reader = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                reader.process(image).addOnCompleteListener { task ->
                    reader.close()
                    result.success(if (task.isSuccessful) task.result.text else "")
                }
            }
        } catch (e: Exception) {
            result.error("image", "Cannot read image", null)
        }
    }
}
