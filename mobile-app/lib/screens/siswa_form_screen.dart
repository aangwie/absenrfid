import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/nfc_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class SiswaFormScreen extends StatefulWidget {
  final Siswa? siswa;
  final bool autoScan;

  const SiswaFormScreen({super.key, this.siswa, this.autoScan = false});

  @override
  State<SiswaFormScreen> createState() => _SiswaFormScreenState();
}

class _SiswaFormScreenState extends State<SiswaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollCtrl = ScrollController();
  final _nfc = NfcService();
  final _picker = ImagePicker();

  late final AppState _state;
  late final TextEditingController _rfidCtrl;
  late final TextEditingController _nisnCtrl;
  late final TextEditingController _namaCtrl;
  late final TextEditingController _tempatCtrl;
  late final TextEditingController _tanggalCtrl;
  late final TextEditingController _tahunCtrl;
  late final TextEditingController _hpCtrl;

  List<Kelas> _kelasList = [];
  bool _loadingKelas = true;
  String? _kelasError;
  int? _kelasId;
  String _gender = 'L';
  DateTime? _tanggalLahir;

  String? _fotoPath;
  bool _hapusFoto = false;
  String? _existingFotoUrl;

  bool _saving = false;
  String? _error;
  Map<String, String> _serverErrors = {};

  bool _scanning = false;
  String _nfcStatus = 'unknown';
  String? _rfidWarning;
  String? _rfidInfo;
  Timer? _rfidDebounce;

  bool get _isEdit => widget.siswa != null;
  String get _originalRfid => widget.siswa?.rfidTag ?? '';

  @override
  void initState() {
    super.initState();
    _state = AppScope.read(context);
    final s = widget.siswa;
    _rfidCtrl = TextEditingController(text: s?.rfidTag ?? '');
    _nisnCtrl = TextEditingController(text: s?.nisn ?? '');
    _namaCtrl = TextEditingController(text: s?.nama ?? '');
    _tempatCtrl = TextEditingController(text: s?.tempatLahir ?? '');
    _tahunCtrl = TextEditingController(text: s?.tahunMasuk?.toString() ?? '');
    _hpCtrl = TextEditingController(text: s?.noHpOrtu ?? '');
    _tanggalLahir = (s?.tanggalLahir == null || s!.tanggalLahir!.isEmpty)
        ? null
        : DateTime.tryParse(s.tanggalLahir!);
    _tanggalCtrl = TextEditingController(
      text: _tanggalLahir == null ? '' : formatTanggalApi(_tanggalLahir!),
    );
    _kelasId = s?.kelasId;
    _gender = (s?.gender == 'P') ? 'P' : 'L';
    _existingFotoUrl = s?.fotoUrl;
    _rfidCtrl.addListener(_onRfidChanged);

    _loadKelas();
    _refreshNfcStatus();

    if (widget.autoScan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mulaiScan();
      });
    }
  }

  @override
  void dispose() {
    _rfidDebounce?.cancel();
    _rfidCtrl.removeListener(_onRfidChanged);
    if (_scanning) {
      _nfc.stop();
    }
    _scrollCtrl.dispose();
    _rfidCtrl.dispose();
    _nisnCtrl.dispose();
    _namaCtrl.dispose();
    _tempatCtrl.dispose();
    _tanggalCtrl.dispose();
    _tahunCtrl.dispose();
    _hpCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshNfcStatus() async {
    final status = await _nfc.status();
    if (!mounted) return;
    setState(() => _nfcStatus = status);
  }

  Future<void> _loadKelas() async {
    setState(() {
      _loadingKelas = true;
      _kelasError = null;
    });
    try {
      final list = await _state.api.kelas();
      if (!mounted) return;
      setState(() {
        _kelasList = list;
        _loadingKelas = false;
      });
      if (widget.autoScan) _refreshNfcStatus();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingKelas = false;
        _kelasError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingKelas = false;
        _kelasError = 'Gagal memuat daftar kelas.';
      });
    }
  }

  void _onRfidChanged() {
    if (!mounted) return;
    final v = _rfidCtrl.text.trim();
    setState(() {
      _serverErrors.remove('rfid_tag');
      if (_rfidWarning != null && _rfidWarning!.startsWith('RFID ')) {
        _rfidWarning = null;
      }
    });
    _rfidDebounce?.cancel();
    if (v.length == 10) {
      _rfidDebounce = Timer(const Duration(milliseconds: 450), () => _cekRfidDuplikat(v));
    }
  }

  Future<void> _cekRfidDuplikat(String tag) async {
    try {
      final res = await _state.api.cekRfid(tag, ignoreId: widget.siswa?.id);
      if (!mounted) return;
      if (_rfidCtrl.text.trim() != tag) return;
      if (res.exists) {
        setState(() {
          _rfidWarning =
              'RFID $tag sudah dipakai ${res.nama ?? 'siswa lain'}${res.nisn != null ? ' (${res.nisn})' : ''}. Gunakan kartu lain.';
        });
      }
    } catch (_) {
      // Abaikan; validasi unik tetap dilakukan server saat menyimpan.
    }
  }

  Future<void> _mulaiScan() async {
    if (_saving) return;
    if (_scanning) {
      await _nfc.stop();
      if (mounted) {
        setState(() {
          _scanning = false;
          _rfidInfo = 'Scan dibatalkan.';
        });
      }
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _scanning = true;
      _rfidInfo = null;
      _rfidWarning = null;
    });
    try {
      final tag = await _nfc.scan(timeout: const Duration(seconds: 30));
      if (!mounted) return;
      final decimal = tag.decimal;
      if (decimal.length == 10) {
        _rfidCtrl.text = decimal;
        _rfidCtrl.selection = TextSelection.collapsed(offset: decimal.length);
        if (!mounted) return;
        setState(() {
          _scanning = false;
          _rfidWarning = null;
          _rfidInfo =
              'Kartu terbaca: UID ${tag.hexTampil} (${tag.byteLength} byte) → desimal $decimal. Sama dengan pembacaan RC522.';
        });
        await _cekRfidDuplikat(decimal);
      } else {
        final pesan = decimal.length > 10
            ? 'UID ${tag.byteLength} byte (${tag.hexTampil}) menghasilkan desimal $decimal (>10 digit). Gunakan kartu MIFARE 4 byte seperti yang dibaca RC522.'
            : 'UID ${tag.hexTampil} menghasilkan desimal $decimal (${decimal.length} digit). Diperlukan RFID 10 digit agar sama dengan format RC522.';
        setState(() {
          _scanning = false;
          _rfidWarning = pesan;
        });
      }
    } on NfcException catch (e) {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        if (e.code == 'CANCELLED') {
          _rfidInfo = 'Scan dibatalkan.';
        } else {
          _rfidWarning = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _rfidWarning = 'Gagal scan NFC. Coba lagi.';
      });
    }
  }

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalLahir ?? DateTime(now.year - 13, 1, 1),
      firstDate: DateTime(1980, 1, 1),
      lastDate: now,
      helpText: 'Pilih Tanggal Lahir',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _tanggalLahir = picked;
      _tanggalCtrl.text = formatTanggalApi(picked);
      _serverErrors.remove('tanggal_lahir');
    });
  }

  Future<void> _pilihFoto() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        maxHeight: 800,
        imageQuality: 72,
      );
      if (picked == null || !mounted) return;
      final file = File(picked.path);
      final size = await file.length();
      if (!mounted) return;
      if (size > 300 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ukuran foto melebihi 300 KB. Pilih foto lain yang lebih kecil.')),
        );
        return;
      }
      setState(() {
        _fotoPath = picked.path;
        _hapusFoto = false;
        _serverErrors.remove('foto');
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memilih foto.')),
      );
    }
  }

  String? _validateRfid(String? value) {
    final t = (value ?? '').trim();
    if (t.isEmpty) return 'RFID wajib diisi.';
    if (!RegExp(r'^[0-9]+$').hasMatch(t)) return 'RFID hanya angka.';
    final unchanged = _isEdit && t == _originalRfid;
    if (!unchanged && t.length != 10) {
      return 'RFID harus 10 digit angka (scan NFC / RC522).';
    }
    if (t.length > 50) return 'RFID maks 50 karakter.';
    return null;
  }

  String? _validateNisn(String? value) {
    final t = (value ?? '').trim();
    if (t.isEmpty) return 'NISN wajib diisi.';
    if (!RegExp(r'^[0-9]{1,10}$').hasMatch(t)) return 'NISN hanya angka, maks 10 digit.';
    return null;
  }

  String? _validateHp(String? value) {
    final t = (value ?? '').trim();
    if (t.isEmpty) return null;
    if (!RegExp(r'^[+]?[0-9][0-9\s-]{6,18}$').hasMatch(t)) {
      return 'No HP ortu/wali tidak valid.';
    }
    return null;
  }

  String? _validateTahun(String? value) {
    final t = (value ?? '').trim();
    if (t.isEmpty) return null;
    final n = int.tryParse(t);
    if (n == null) return 'Tahun masuk harus angka.';
    if (n < 2000 || n > 2100) return 'Tahun masuk 2000-2100.';
    return null;
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _serverErrors = {};
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_kelasId == null) {
      setState(() => _serverErrors = {'kelas_id': 'Pilih kelas dulu.'});
      return;
    }

    setState(() => _saving = true);
    try {
      await _state.api.saveSiswa(
        id: widget.siswa?.id,
        fields: {
          'nisn': _nisnCtrl.text.trim(),
          'rfid_tag': _rfidCtrl.text.trim(),
          'nama': _namaCtrl.text.trim(),
          'kelas_id': '$_kelasId',
          'gender': _gender,
          'tempat_lahir': _tempatCtrl.text.trim(),
          'tanggal_lahir': _tanggalLahir == null ? '' : formatTanggalApi(_tanggalLahir!),
          'tahun_masuk': _tahunCtrl.text.trim(),
          'no_hp_ortu': _hpCtrl.text.trim(),
        },
        fotoPath: _fotoPath,
        hapusFoto: _hapusFoto,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
        _serverErrors = e.fieldErrors;
      });
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan siswa. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPreview = _fotoPath != null || (_existingFotoUrl != null && !_hapusFoto);
    final showExisting = _fotoPath == null && _existingFotoUrl != null && !_hapusFoto;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(_isEdit ? 'Edit Siswa' : 'Tambah Siswa'),
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        body: _loadingKelas && _kelasList.isEmpty
            ? Center(
                child: _kelasError != null
                    ? StateMessage(
                        icon: Icons.cloud_off_rounded,
                        title: 'Gagal memuat kelas',
                        message: _kelasError!,
                        actionLabel: 'Coba Lagi',
                        onAction: _loadKelas,
                        color: AppColors.rose,
                      )
                    : const CircularProgressIndicator(),
              )
            : Form(
                key: _formKey,
                child: ListView(
                  controller: _scrollCtrl,
                  padding: EdgeInsets.fromLTRB(16, 6, 16, 28 + MediaQuery.of(context).viewInsets.bottom * 0.3),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    if (_error != null) ...[
                      ErrorBanner(
                        message: _error!,
                        onClose: () => setState(() => _error = null),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _buildScanCard(theme),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _rfidCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 10,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        letterSpacing: 1.2,
                      ),
                      decoration: InputDecoration(
                        labelText: 'RFID Tag (10 digit angka)',
                        hintText: '2234749610',
                        counterText: '',
                        prefixIcon: const Icon(Icons.nfc_rounded),
                        errorText: _serverErrors['rfid_tag'],
                        helperText: _isEdit
                            ? 'Nilai lama tetap boleh dipakai; RFID baru wajib 10 digit.'
                            : 'Harus tepat 10 digit angka hasil scan NFC / RC522.',
                      ),
                      validator: _validateRfid,
                    ),
                    if (_rfidWarning != null || _rfidInfo != null) ...[
                      const SizedBox(height: 8),
                      if (_rfidWarning != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.rose.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.rose.withValues(alpha: 0.28)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.warning_amber_rounded, color: AppColors.rose, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _rfidWarning!,
                                  style: const TextStyle(
                                    color: AppColors.rose,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_rfidInfo != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.teal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.teal.withValues(alpha: 0.28)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.check_circle_rounded, color: AppColors.teal, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _rfidInfo!,
                                  style: const TextStyle(
                                    color: AppColors.teal,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 16),
                    SectionCard(
                      title: 'Identitas Siswa',
                      icon: Icons.person_rounded,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _nisnCtrl,
                            keyboardType: TextInputType.number,
                            maxLength: 10,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            decoration: InputDecoration(
                              labelText: 'NISN',
                              hintText: '0082234749',
                              counterText: '',
                              prefixIcon: const Icon(Icons.badge_rounded),
                              errorText: _serverErrors['nisn'],
                            ),
                            validator: _validateNisn,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _namaCtrl,
                            textCapitalization: TextCapitalization.words,
                            maxLength: 100,
                            decoration: InputDecoration(
                              labelText: 'Nama Lengkap',
                              hintText: 'Nama siswa',
                              counterText: '',
                              prefixIcon: const Icon(Icons.person_outline_rounded),
                              errorText: _serverErrors['nama'],
                            ),
                            validator: (v) {
                              final t = (v ?? '').trim();
                              if (t.isEmpty) return 'Nama wajib diisi.';
                              if (t.length > 100) return 'Nama maks 100 karakter.';
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SectionCard(
                      title: 'Data Akademik',
                      icon: Icons.school_rounded,
                      accent: AppColors.teal,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<int>(
                            initialValue: _kelasList.any((k) => k.id == _kelasId) ? _kelasId : null,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Kelas',
                              prefixIcon: const Icon(Icons.class_rounded),
                              errorText: _serverErrors['kelas_id'],
                            ),
                            hint: const Text('Pilih kelas'),
                            items: [
                              for (final k in _kelasList)
                                DropdownMenuItem(value: k.id, child: Text(k.nama)),
                            ],
                            onChanged: (v) => setState(() {
                              _kelasId = v;
                              _serverErrors.remove('kelas_id');
                            }),
                            validator: (v) => v == null ? 'Pilih kelas dulu.' : null,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Gender',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _GenderOption(
                                  label: 'Laki-laki',
                                  icon: Icons.male_rounded,
                                  selected: _gender == 'L',
                                  color: AppColors.deepBlue,
                                  onTap: () => setState(() => _gender = 'L'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _GenderOption(
                                  label: 'Perempuan',
                                  icon: Icons.female_rounded,
                                  selected: _gender == 'P',
                                  color: AppColors.pink,
                                  onTap: () => setState(() => _gender = 'P'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _tempatCtrl,
                            textCapitalization: TextCapitalization.words,
                            maxLength: 50,
                            decoration: InputDecoration(
                              labelText: 'Tempat Lahir (opsional)',
                              hintText: 'cth Bandung',
                              counterText: '',
                              prefixIcon: const Icon(Icons.location_on_outlined),
                              errorText: _serverErrors['tempat_lahir'],
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _tanggalCtrl,
                            readOnly: true,
                            onTap: _pilihTanggal,
                            decoration: InputDecoration(
                              labelText: 'Tanggal Lahir (opsional)',
                              hintText: 'Pilih tanggal',
                              prefixIcon: const Icon(Icons.cake_rounded),
                              suffixIcon: const Icon(Icons.calendar_month_rounded),
                              errorText: _serverErrors['tanggal_lahir'],
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _tahunCtrl,
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                            ],
                            decoration: InputDecoration(
                              labelText: 'Tahun Masuk (opsional)',
                              hintText: 'cth 2025',
                              counterText: '',
                              prefixIcon: const Icon(Icons.event_rounded),
                              errorText: _serverErrors['tahun_masuk'],
                            ),
                            validator: _validateTahun,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _hpCtrl,
                            keyboardType: TextInputType.phone,
                            maxLength: 20,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
                              LengthLimitingTextInputFormatter(20),
                            ],
                            decoration: InputDecoration(
                              labelText: 'No HP Orang Tua / Wali (opsional)',
                              hintText: 'cth 6281234567890',
                              counterText: '',
                              prefixIcon: const Icon(Icons.phone_iphone_rounded),
                              errorText: _serverErrors['no_hp_ortu'],
                            ),
                            validator: _validateHp,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SectionCard(
                      title: 'Foto Siswa (opsional)',
                      icon: Icons.photo_camera_rounded,
                      accent: AppColors.pink,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 74,
                                height: 96,
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                                ),
                                child: _fotoPath != null
                                    ? Image.file(File(_fotoPath!), fit: BoxFit.cover)
                                    : showExisting
                                        ? Image.network(
                                            _existingFotoUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) => const Icon(
                                              Icons.broken_image_rounded,
                                              color: AppColors.primary,
                                            ),
                                          )
                                        : const Icon(Icons.person_rounded, color: AppColors.primary, size: 34),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: _saving ? null : _pilihFoto,
                                      icon: const Icon(Icons.photo_library_rounded, size: 18),
                                      label: Text(hasPreview ? 'Ganti Foto' : 'Pilih Foto'),
                                    ),
                                    const SizedBox(height: 6),
                                    if (_fotoPath != null || showExisting || _hapusFoto)
                                      TextButton.icon(
                                        onPressed: () => setState(() {
                                          if (_fotoPath != null) {
                                            _fotoPath = null;
                                          } else if (_hapusFoto) {
                                            _hapusFoto = false;
                                          } else {
                                            _hapusFoto = true;
                                          }
                                          _serverErrors.remove('foto');
                                        }),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.rose,
                                          padding: const EdgeInsets.symmetric(horizontal: 4),
                                        ),
                                        icon: Icon(
                                          _fotoPath != null || _hapusFoto
                                              ? Icons.undo_rounded
                                              : Icons.delete_outline_rounded,
                                          size: 17,
                                        ),
                                        label: Text(
                                          _fotoPath != null
                                              ? 'Batalkan pilih foto'
                                              : _hapusFoto
                                                  ? 'Urungkan hapus foto'
                                                  : 'Hapus foto',
                                        ),
                                      ),
                                    if (_hapusFoto)
                                      const Text(
                                        'Foto lama akan dihapus saat disimpan.',
                                        style: TextStyle(fontSize: 11, color: AppColors.rose, fontWeight: FontWeight.w600),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Format jpg/png/webp, maksimal 300 KB. Foto otomatis diubah ke WebP oleh server.',
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                          if (_serverErrors['foto'] != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              _serverErrors['foto']!,
                              style: const TextStyle(fontSize: 12, color: AppColors.rose, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    GradientButton(
                      label: _isEdit ? 'Update Siswa' : 'Simpan Siswa',
                      icon: Icons.save_rounded,
                      loading: _saving,
                      onPressed: _saving ? null : _simpan,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _saving ? null : () => Navigator.of(context).maybePop(),
                      child: const Text('Batal'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildScanCard(ThemeData theme) {
    final current = _rfidCtrl.text.trim();
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.26),
            blurRadius: 18,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            top: -42,
            right: -34,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.12)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(Icons.nfc_rounded, color: Colors.white, size: 23),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scan Kartu RFID (NFC HP)',
                            style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                          SizedBox(height: 1),
                          Text(
                            'UID 4 byte → desimal big-endian, sama dengan RC522',
                            style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    _NfcStatusBadge(status: _nfcStatus),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        current.isEmpty ? '••••••••••' : current,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: current.isEmpty ? Colors.white54 : Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                          letterSpacing: 2.5,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _scanning
                            ? 'Tempelkan kartu ke bagian belakang HP...'
                            : current.length == 10
                                ? '10 digit angka siap digunakan'
                                : current.isEmpty
                                    ? 'Belum ada kartu discan'
                                    : '${current.length} digit — menunggu input 10 digit',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      disabledBackgroundColor: Colors.white.withValues(alpha: 0.7),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _saving ? null : _mulaiScan,
                    icon: _scanning
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.primary),
                          )
                        : Icon(_scanning ? Icons.stop_rounded : Icons.nfc_rounded, size: 21),
                    label: Text(
                      _scanning ? 'Menunggu Kartu... (ketuk untuk batal)' : 'Scan Kartu NFC',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                if (_nfcStatus == 'disabled' || _nfcStatus == 'unsupported') ...[
                  const SizedBox(height: 8),
                  Text(
                    _nfcStatus == 'disabled'
                        ? 'NFC nonaktif di HP ini. Aktifkan NFC di Pengaturan untuk scan kartu.'
                        : 'HP ini tidak memiliki NFC. Isi RFID 10 digit secara manual.',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600, height: 1.35),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NfcStatusBadge extends StatelessWidget {
  final String status;

  const _NfcStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    if (status == 'unknown') return const SizedBox.shrink();
    final Color dot;
    final String label;
    switch (status) {
      case 'ok':
        dot = const Color(0xFF7CFFB2);
        label = 'NFC siap';
      case 'disabled':
        dot = const Color(0xFFFFD166);
        label = 'NFC off';
      default:
        dot = const Color(0xFFFF8FA3);
        label = 'Tanpa NFC';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _GenderOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _GenderOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected ? color.withValues(alpha: 0.13) : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 19, color: selected ? color : theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? color : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
