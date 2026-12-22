package id.sekolah.absenrfid.absenrfid_mobile

import android.nfc.NfcAdapter
import android.nfc.Tag
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Jembatan NFC native untuk aplikasi Absen RFID.
 *
 * Membaca UID mentah kartu (Tag.id) dalam urutan byte apa adanya, lalu
 * mengirimkannya sebagai hex ke Dart. Konversi ke desimal big-endian dilakukan
 * di Dart (NfcTag.decimal) sehingga hasilnya sama dengan firmware RC522:
 *   uid = (uid << 8) | uidByte[i]  ->  contoh 853392AA = 2234749610
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "id.sekolah.absenrfid/nfc"
    }

    private var pendingResult: MethodChannel.Result? = null
    private var readerEnabled = false
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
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
        val payload = mapOf("uidHex" to hex, "byteLength" to id.size)
        mainHandler.post {
            val r = pendingResult ?: return@post
            pendingResult = null
            disableReader()
            r.success(payload)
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
