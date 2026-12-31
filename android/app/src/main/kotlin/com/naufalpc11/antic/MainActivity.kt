package com.naufalpc11.antic

import android.app.Activity
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.OpenableColumns
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.naufalpc11.antic/audio"
        private const val REQUEST_PICK_AUDIO = 4101
        private const val SOUNDS_DIR = "notification_sounds"
    }

    private var pendingPickResult: MethodChannel.Result? = null
    private var mediaPlayer: MediaPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickCustomAudio" -> {
                        if (pendingPickResult != null) {
                            result.error("BUSY", "Audio picker sedang terbuka.", null)
                            return@setMethodCallHandler
                        }
                        pendingPickResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "audio/*"
                            addFlags(
                                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
                            )
                        }
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, REQUEST_PICK_AUDIO)
                        } catch (e: Exception) {
                            pendingPickResult = null
                            result.error("PICKER_ERROR", e.message, null)
                        }
                    }

                    "grantSoundPermission" -> {
                        val uriString = call.argument<String>("uri")
                        if (uriString.isNullOrBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        try {
                            grantReadToSystemUi(Uri.parse(uriString))
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }

                    "previewSound" -> {
                        val sourceType = call.argument<String>("sourceType") ?: "default"
                        val uriString = call.argument<String>("uri")
                        try {
                            playPreview(sourceType, uriString)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("PREVIEW_ERROR", e.message, null)
                        }
                    }

                    "stopPreview" -> {
                        stopPreview()
                        result.success(true)
                    }

                    "openNotificationSettings" -> {
                        try {
                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                }
                            } else {
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.fromParts("package", packageName, null)
                                }
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }

                    "isIgnoringBatteryOptimizations" -> {
                        try {
                            val pm = getSystemService(POWER_SERVICE) as PowerManager
                            result.success(pm.isIgnoringBatteryOptimizations(packageName))
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    "openBatterySettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            try {
                                val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.fromParts("package", packageName, null)
                                }
                                startActivity(fallback)
                                result.success(true)
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode != REQUEST_PICK_AUDIO) return

        val callback = pendingPickResult ?: return
        pendingPickResult = null

        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            callback.success(null)
            return
        }

        val sourceUri = data.data!!
        try {
            val displayName = resolveDisplayName(sourceUri) ?: "Suara Kustom"
            val copiedFile = copyAudioToInternalStorage(sourceUri, displayName)
            val contentUri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                copiedFile
            )
            grantReadToSystemUi(contentUri)
            callback.success(
                mapOf(
                    "uri" to contentUri.toString(),
                    "name" to displayName,
                    "localPath" to copiedFile.absolutePath
                )
            )
        } catch (e: Exception) {
            callback.error("COPY_ERROR", "Gagal menyalin file audio: ${e.message}", null)
        }
    }

    private fun resolveDisplayName(uri: Uri): String? {
        return try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                        if (idx >= 0) cursor.getString(idx) else null
                    } else {
                        null
                    }
                }
        } catch (_: Exception) {
            null
        }
    }

    private fun copyAudioToInternalStorage(sourceUri: Uri, displayName: String): File {
        val dir = File(filesDir, SOUNDS_DIR)
        if (!dir.exists()) {
            dir.mkdirs()
        }

        val rawExt = displayName.substringAfterLast('.', "").lowercase()
        val ext = when (rawExt) {
            "mp3", "wav", "ogg", "m4a", "aac", "flac", "opus" -> rawExt
            else -> "mp3"
        }
        val baseName = displayName
            .substringBeforeLast('.')
            .replace(Regex("[^a-zA-Z0-9_-]"), "_")
            .take(32)
            .ifEmpty { "custom" }

        val targetFile = File(dir, "${baseName}_${System.currentTimeMillis()}.$ext")
        contentResolver.openInputStream(sourceUri).use { input ->
            requireNotNull(input) { "Stream audio tidak dapat dibuka." }
            FileOutputStream(targetFile).use { output ->
                input.copyTo(output)
            }
        }

        // Remove older custom audio files so storage stays tidy.
        dir.listFiles()?.forEach { existing ->
            if (existing.absolutePath != targetFile.absolutePath) {
                existing.delete()
            }
        }

        return targetFile
    }

    private fun grantReadToSystemUi(uri: Uri) {
        val targets = listOf("com.android.systemui", "android")
        for (pkg in targets) {
            try {
                grantUriPermission(pkg, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } catch (_: Exception) {
                // Some OEM ROMs restrict granting to specific packages; ignore safely.
            }
        }
    }

    private fun playPreview(sourceType: String, uriString: String?) {
        stopPreview()

        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        val player = MediaPlayer()
        player.setAudioAttributes(attrs)
        player.setOnCompletionListener { mp ->
            if (mediaPlayer === mp) {
                mediaPlayer = null
            }
            mp.release()
        }
        player.setOnErrorListener { mp, _, _ ->
            if (mediaPlayer === mp) {
                mediaPlayer = null
            }
            mp.release()
            true
        }

        if (sourceType == "custom" && !uriString.isNullOrBlank()) {
            player.setDataSource(applicationContext, Uri.parse(uriString))
        } else {
            val rawUri = Uri.parse("android.resource://$packageName/${R.raw.default_reminder}")
            player.setDataSource(applicationContext, rawUri)
        }

        player.prepare()
        player.start()
        mediaPlayer = player
    }

    private fun stopPreview() {
        mediaPlayer?.let { mp ->
            try {
                if (mp.isPlaying) {
                    mp.stop()
                }
            } catch (_: Exception) {
            }
            mp.release()
        }
        mediaPlayer = null
    }

    override fun onDestroy() {
        stopPreview()
        super.onDestroy()
    }
}
