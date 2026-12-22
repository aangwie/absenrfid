import 'package:absenrfid_mobile/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Parsing model siswa dari API', () {
    test('menerima angka JSON bertipe int', () {
      final s = Siswa.fromJson({
        'id': 7,
        'nisn': '0081111111',
        'rfid_tag': '2861708165',
        'nama': 'Siswa Update',
        'kelas_id': 2,
        'kelas_nama': '7A',
        'gender': 'P',
        'tahun_masuk': 2024,
      });
      expect(s.id, 7);
      expect(s.kelasId, 2);
      expect(s.tahunMasuk, 2024);
    });

    test('menerima angka JSON bertipe string (respons multipart lama)', () {
      final s = Siswa.fromJson({
        'id': '7',
        'nisn': '0081111111',
        'rfid_tag': '2861708165',
        'nama': 'Siswa Update',
        'kelas_id': '2',
        'kelas_nama': '7A',
        'gender': 'L',
        'tahun_masuk': '2024',
      });
      expect(s.id, 7);
      expect(s.kelasId, 2);
      expect(s.tahunMasuk, 2024);
    });

    test('nilai null dan kosong tidak melempar error', () {
      final s = Siswa.fromJson({
        'id': 1,
        'nama': 'Tanpa Kelas',
        'kelas_id': null,
        'tahun_masuk': '',
      });
      expect(s.id, 1);
      expect(s.kelasId, isNull);
      expect(s.tahunMasuk, isNull);
    });

    test('dashboard menerima angka bertipe string', () {
      final d = DashboardData.fromJson({
        'sekolah': 'SMP',
        'tanggal': '2026-12-22',
        'total_siswa': '120',
        'total_kelas': '6',
        'masuk': '100',
        'pulang': '90',
        'terlambat': '3',
        'belum': '20',
      });
      expect(d.totalSiswa, 120);
      expect(d.totalKelas, 6);
      expect(d.masuk, 100);
      expect(d.belum, 20);
    });
  });
}
