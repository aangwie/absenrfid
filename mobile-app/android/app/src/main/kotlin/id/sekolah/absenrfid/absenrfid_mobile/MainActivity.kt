package id.sekolah.absenrfid.absenrfid_mobile

import android.content.Intent
import android.net.Uri
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Jembatan native untuk aplikasi Absen RFID.
 *
 * Channel NFC membaca UID mentah kartu (Tag.id) dari SEMUA teknologi kartu
 * (NFC-A/B/F/V/Barcode) dalam urutan byte apa adanya, lalu mengirimkannya
 * sebagai hex ke Dart. Kunci utama RFID dihitung di Dart dengan urutan byte
 * dibalik (reverse / little-endian): 8H10D (4 byte -> 10 digit) dan 6H8D
 * (3 byte -> 8 digit). Varian big-endian lama (RC522) tetap dihitung untuk
 * kompatibilitas data lama.
 *
 * Channel APP menyediakan info versi/ABI dan pemasangan APK pembaruan yang
 * diunduh aplikasi dari GitHub Release.
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val NFC_CHANNEL = "id.sekolah.absenrfid/nfc"
        private const val APP_CHANNEL = "id.sekolah.absenrfid/app"
        private const val APK_MIME = "application/vnd.android.package-archive"
    }

    private var pendingResult: MethodChannel.Result? = null
    private var readerEnabled = false
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NFC_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(nfcStatus())
                    "startScan" -> startScan(result)
                    "stopScan" -> {
                        cancelPending()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, APP_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppInfo" -> result.success(appInfo())
                    "canInstallPackages" -> result.success(canInstallPackages())
                    "installApk" -> installApk(call.argument<String>("path"), result)
                    "openInstallSettings" -> {
                        openInstallSettings()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun nfcAdapter(): NfcAdapter? = NfcAdapter.getDefaultAdapter(this)

    private fun nfcStatus(): String {
        val adapter = nfcAdapter() ?: return "unsupported"
        return if (adapter.isEnabled) "ok" else "disabled"
    }

    private fun startScan(result: MethodChannel.Result) {
        val adapter = nfcAdapter()
        if (adapter == null) {
            result.error("UNSUPPORTED", "Perangkat tidak memiliki fitur NFC.", null)
            return
        }
        if (!adapter.isEnabled) {
            result.error("NFC_OFF", "NFC sedang nonaktif.", null)
            return
        }
        pendingResult?.error("CANCELLED", "Scan sebelumnya dibatalkan.", null)
        pendingResult = result
        enableReader(adapter)
    }

    private fun enableReader(adapter: NfcAdapter) {
        if (readerEnabled) return
        val flags = NfcAdapter.FLAG_READER_NFC_A or
            NfcAdapter.FLAG_READER_NFC_B or
            NfcAdapter.FLAG_READER_NFC_F or
            NfcAdapter.FLAG_READER_NFC_V or
            NfcAdapter.FLAG_READER_NFC_BARCODE or
            NfcAdapter.FLAG_READER_SKIP_NDEF_CHECK or
            NfcAdapter.FLAG_READER_NO_PLATFORM_SOUNDS
        adapter.enableReaderMode(this, { tag -> onTagDiscovered(tag) }, flags, null)
        readerEnabled = true
    }

    private fun disableReader(adapter: NfcAdapter? = nfcAdapter()) {
        if (!readerEnabled) return
        try {
            adapter?.disableReaderMode(this)
        } catch (_: Exception) {
            // Abaikan: activity mungkin sudah tidak aktif.
        }
        readerEnabled = false
    }

    private fun cancelPending() {
        runOnUiThread {
            disableReader()
            val r = pendingResult
            pendingResult = null
            r?.error("CANCELLED", "Scan dibatalkan.", null)
        }
    }

    private fun onTagDiscovered(tag: Tag) {
        val id = tag.id ?: return
        if (id.isEmpty()) return
        val hex = id.joinToString("") { "%02X".format(it) }
        val reversedHex = id.reversed().joinToString("") { "%02X".format(it) }
        val payload = mapOf(
            "uidHex" to hex,
            "reversedHex" to reversedHex,
            "byteLength" to id.size,
            "techList" to tag.techList.toList(),
        )
        mainHandler.post {
            val r = pendingResult ?: return@post
            pendingResult = null
            disableReader()
            r.success(payload)
        }
    }

    private fun appInfo(): Map<String, Any> {
        val packageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageInfo(packageName, android.content.pm.PackageManager.PackageInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageInfo(packageName, 0)
        }
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            packageInfo.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            packageInfo.versionCode.toLong()
        }
        val abi = Build.SUPPORTED_ABIS.firstOrNull() ?: Build.CPU_ABI ?: ""
        return mapOf(
            "versionName" to (packageInfo.versionName ?: "0"),
            "versionCode" to versionCode,
            "abi" to abi,
            "cacheDir" to applicationContext.cacheDir.absolutePath,
        )
    }

    private fun canInstallPackages(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openInstallSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName"),
            )
        } else {
            Intent(Settings.ACTION_SECURITY_SETTINGS)
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(intent)
        } catch (_: Exception) {
            try {
                startActivity(
                    Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
            } catch (_: Exception) {
                // Tidak ada aplikasi Pengaturan yang bisa dibuka.
            }
        }
    }

    private fun installApk(path: String?, result: MethodChannel.Result) {
        if (path.isNullOrBlank()) {
            result.error("FILE_NOT_FOUND", "Lokasi berkas APK tidak valid.", null)
            return
        }
        val file = File(path)
        if (!file.exists() || file.length() == 0L) {
            result.error("FILE_NOT_FOUND", "Berkas APK tidak ditemukan. Unduh ulang pembaruan.", null)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !canInstallPackages()) {
            openInstallSettings()
            result.error(
                "INSTALL_PERMISSION",
                "Izinkan Absen RFID memasang aplikasi dari sumber ini, lalu ulangi.",
                null,
            )
            return
        }

        try {
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file,
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, APK_MIME)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("INSTALL_FAILED", e.message ?: "Gagal membuka pemasang APK.", null)
        }
    }

    override fun onResume() {
        super.onResume()
        val adapter = nfcAdapter()
        if (pendingResult != null && adapter != null && adapter.isEnabled) {
            enableReader(adapter)
        }
    }

    override fun onPause() {
        super.onPause()
        disableReader()
    }

    override fun onDestroy() {
        disableReader()
        pendingResult?.error("CANCELLED", "Aplikasi ditutup.", null)
        pendingResult = null
        super.onDestroy()
    }
}
