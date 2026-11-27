package com.algabri.pos

import android.graphics.BitmapFactory
import com.google.zxing.BinaryBitmap
import com.google.zxing.MultiFormatReader
import com.google.zxing.NotFoundException
import com.google.zxing.RGBLuminanceSource
import com.google.zxing.common.HybridBinarizer
import com.journeyapps.barcodescanner.ScanOptions

internal object OfflineBarcodeReader {
    fun scanOptions(prompt: String): ScanOptions = ScanOptions()
        .setPrompt(prompt)
        .setOrientationLocked(false)
        .setBeepEnabled(false)
        .setBarcodeImageEnabled(false)
        .setDesiredBarcodeFormats(
            ScanOptions.EAN_8, ScanOptions.EAN_13, ScanOptions.UPC_A, ScanOptions.UPC_E,
            ScanOptions.ITF, ScanOptions.CODE_39, ScanOptions.CODE_128, ScanOptions.QR_CODE
        )

    fun decodeImage(bytes: ByteArray): String? {
        require(bytes.size <= 3 * 1024 * 1024)
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
        require(bounds.outWidth in 1..2048 && bounds.outHeight in 1..2048)
        val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return null
        return try {
            val pixels = IntArray(bitmap.width * bitmap.height)
            bitmap.getPixels(pixels, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
            val source = RGBLuminanceSource(bitmap.width, bitmap.height, pixels)
            clean(MultiFormatReader().decode(BinaryBitmap(HybridBinarizer(source))).text)
        } catch (_: NotFoundException) {
            null
        } finally {
            bitmap.recycle()
        }
    }

    fun clean(value: String?): String? = value?.trim()?.takeIf {
        it.length in 1..128 && it.none { char -> char.code < 32 || char.code == 127 }
    }
}
