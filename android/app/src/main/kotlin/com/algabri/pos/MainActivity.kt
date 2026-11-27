package com.algabri.pos

import android.app.Activity
import android.content.Intent
import com.journeyapps.barcodescanner.ScanIntentResult
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.security.GeneralSecurityException
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private data class DocumentRequest(val result: MethodChannel.Result, val bytes: ByteArray?)

    private var pendingScan: MethodChannel.Result? = null
    private val scanRequestCode = 914
    private var pending: DocumentRequest? = null
    private val disk = Executors.newSingleThreadExecutor()
    private val documentRequestCode = 913
    private val limit = 24 * 1024 * 1024

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.algabri.pos/barcode")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scan" -> {
                        if (pendingScan != null) {
                            result.error("BUSY", "A barcode scan is already active.", null)
                            return@setMethodCallHandler
                        }
                        pendingScan = result
                        try {
                            val options = OfflineBarcodeReader.scanOptions(call.arguments as? String ?: "")
                            startActivityForResult(options.createScanIntent(this), scanRequestCode)
                        } catch (_: Exception) {
                            pendingScan = null
                            result.error("CAMERA", "Unable to open the barcode camera.", null)
                        }
                    }
                    "decode" -> disk.execute {
                        try {
                            val decoded = OfflineBarcodeReader.decodeImage(call.arguments as ByteArray)
                            runOnUiThread { result.success(decoded) }
                        } catch (_: Exception) {
                            runOnUiThread { result.error("IMAGE", "Unable to read the barcode image.", null) }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.algabri.pos/key-derivation")
            .setMethodCallHandler { call, result ->
                if (call.method != "pbkdf2") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val secret = call.argument<String>("secret")
                val salt = call.argument<String>("salt")
                val iterations = call.argument<Int>("iterations")
                if (secret == null || secret.length > 256 || salt == null ||
                    salt.length !in 1..256 || iterations != 600000) {
                    result.error("INPUT", "Key derivation input is out of range.", null)
                    return@setMethodCallHandler
                }
                disk.execute {
                    val password = secret.toCharArray()
                    val spec = PBEKeySpec(password, salt.toByteArray(Charsets.UTF_8), iterations, 256)
                    val key = try {
                        SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
                    } catch (_: GeneralSecurityException) {
                        null
                    } finally {
                        spec.clearPassword()
                        password.fill(0.toChar())
                    }
                    runOnUiThread { result.success(key) }
                }
            }
        val credentials by lazy { BackupCredentialStore(applicationContext) }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.algabri.pos/backup-credential")
            .setMethodCallHandler { call, result ->
                disk.execute {
                    try {
                        val output = when (call.method) {
                            "enabled" -> credentials.enabled()
                            "set" -> { credentials.set(call.arguments as String); null }
                            "read" -> credentials.read()
                            "clear" -> { credentials.clear(); null }
                            else -> {
                                runOnUiThread { result.notImplemented() }
                                return@execute
                            }
                        }
                        runOnUiThread { result.success(output) }
                    } catch (_: Exception) {
                        runOnUiThread { result.error("KEYSTORE", "Backup credential unavailable.", null) }
                    }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.algabri.pos/documents")
            .setMethodCallHandler { call, result ->
                if (call.method != "save" && call.method != "open") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (pending != null) {
                    result.error("BUSY", "A file selection is active.", null)
                    return@setMethodCallHandler
                }
                val bytes = if (call.method == "save") call.argument<ByteArray>("data") else null
                if (call.method == "save" && (bytes == null || bytes.size > limit)) {
                    result.error("SIZE", "File is too large to save.", null)
                    return@setMethodCallHandler
                }
                val intent = Intent(if (bytes == null) Intent.ACTION_OPEN_DOCUMENT else Intent.ACTION_CREATE_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE)
                    .setType(call.argument<String>("mime") ?: "application/octet-stream")
                    .putExtra(Intent.EXTRA_LOCAL_ONLY, true)
                if (bytes != null) intent.putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                pending = DocumentRequest(result, bytes)
                try {
                    startActivityForResult(intent, documentRequestCode)
                } catch (_: Exception) {
                    pending = null
                    result.error("PICKER", "Android could not open the document picker.", null)
                }
            }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == scanRequestCode) {
            val result = pendingScan
            pendingScan = null
            val scan = if (resultCode == Activity.RESULT_OK && data != null) {
                ScanIntentResult.parseActivityResult(resultCode, data).contents
            } else null
            result?.success(OfflineBarcodeReader.clean(scan))
            return
        }
        if (requestCode != documentRequestCode) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val request = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri?.scheme != "content") {
            request.result.success(if (request.bytes == null) null else false)
            return
        }
        disk.execute {
            try {
                val response = if (request.bytes == null) {
                    contentResolver.openInputStream(uri)?.use { stream ->
                        val target = ByteArrayOutputStream()
                        val buffer = ByteArray(32768)
                        while (true) {
                            val read = stream.read(buffer)
                            if (read < 0) break
                            require(target.size() + read <= limit)
                            target.write(buffer, 0, read)
                        }
                        target.toByteArray()
                    } ?: error("File is unavailable")
                } else {
                    contentResolver.openOutputStream(uri, "wt")?.use { stream ->
                        stream.write(request.bytes)
                    } ?: error("Destination is unavailable")
                    true
                }
                runOnUiThread { request.result.success(response) }
            } catch (_: Exception) {
                runOnUiThread { request.result.error("IO", "Android could not read or write the selected file.", null) }
            }
        }
    }

    override fun onDestroy() {
        disk.shutdown()
        super.onDestroy()
    }
}
