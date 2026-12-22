import 'dart:math' as math;

const _namaBulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const _namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

String formatTanggalIndo(DateTime d) => '${d.day} ${_namaBulan[d.month - 1]} ${d.year}';

String formatHariTanggalIndo(DateTime d) =>
    '${_namaHari[d.weekday - 1]}, ${formatTanggalIndo(d)}';

String formatTanggalApi(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Format tanggal ISO (YYYY-MM-DD) dari API menjadi "12 Mei 2011".
String formatTanggalIso(String? iso) {
  if (iso == null || iso.isEmpty) return '-';
  final d = DateTime.tryParse(iso);
  return d == null ? iso : formatTanggalIndo(d);
}

/// Singkat nama panjang untuk sapaan, mis. "Budi Santoso" -> "Budi".
String namaDepan(String nama) {
  final bersih = nama.trim();
  if (bersih.isEmpty) return 'Pengguna';
  return bersih.split(RegExp(r'\s+')).first;
}

/// Hitung lebar kartu grid 2 kolom secara proporsional.
double gridCardWidth(double maxWidth, {int columns = 2, double spacing = 12}) {
  final w = (maxWidth - spacing * (columns - 1)) / columns;
  return math.max(120, w);
}
