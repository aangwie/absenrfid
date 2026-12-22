class User {
  final int id;
  final String name;
  final String email;
  final String role;

  const User({required this.id, required this.name, required this.email, required this.role});

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        role: (json['role'] ?? 'admin').toString(),
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'email': email, 'role': role};

  String get initial => name.trim().isEmpty ? '?' : name.trim().substring(0, 1).toUpperCase();

  String get roleLabel => role == 'guru' ? 'Guru' : 'Admin';
}

class Kelas {
  final int id;
  final String nama;

  const Kelas({required this.id, required this.nama});

  factory Kelas.fromJson(Map<String, dynamic> json) => Kelas(
        id: (json['id'] as num?)?.toInt() ?? 0,
        nama: (json['nama'] ?? '').toString(),
      );
}

class Siswa {
  final int id;
  final String nisn;
  final String rfidTag;
  final String nama;
  final int? kelasId;
  final String? kelasNama;
  final String gender;
  final String? tempatLahir;
  final String? tanggalLahir;
  final int? tahunMasuk;
  final String? noHpOrtu;
  final String? fotoUrl;

  const Siswa({
    required this.id,
    required this.nisn,
    required this.rfidTag,
    required this.nama,
    this.kelasId,
    this.kelasNama,
    required this.gender,
    this.tempatLahir,
    this.tanggalLahir,
    this.tahunMasuk,
    this.noHpOrtu,
    this.fotoUrl,
  });

  factory Siswa.fromJson(Map<String, dynamic> json) => Siswa(
        id: (json['id'] as num?)?.toInt() ?? 0,
        nisn: (json['nisn'] ?? '').toString(),
        rfidTag: (json['rfid_tag'] ?? '').toString(),
        nama: (json['nama'] ?? '').toString(),
        kelasId: (json['kelas_id'] as num?)?.toInt(),
        kelasNama: json['kelas_nama']?.toString(),
        gender: (json['gender'] ?? 'L').toString(),
        tempatLahir: json['tempat_lahir']?.toString(),
        tanggalLahir: json['tanggal_lahir']?.toString(),
        tahunMasuk: (json['tahun_masuk'] as num?)?.toInt(),
        noHpOrtu: json['no_hp_ortu']?.toString(),
        fotoUrl: json['foto_url']?.toString(),
      );

  String get initial => nama.trim().isEmpty ? '?' : nama.trim().substring(0, 1).toUpperCase();
  String get genderLabel => gender == 'P' ? 'Perempuan' : 'Laki-laki';
}

class SiswaPage {
  final List<Siswa> items;
  final int currentPage;
  final int lastPage;
  final int total;

  const SiswaPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });
}

class DashboardData {
  final String sekolah;
  final String tanggal;
  final int totalSiswa;
  final int totalKelas;
  final int masuk;
  final int pulang;
  final int terlambat;
  final int belum;

  const DashboardData({
    required this.sekolah,
    required this.tanggal,
    required this.totalSiswa,
    required this.totalKelas,
    required this.masuk,
    required this.pulang,
    required this.terlambat,
    required this.belum,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) => DashboardData(
        sekolah: (json['sekolah'] ?? 'Absen RFID').toString(),
        tanggal: (json['tanggal'] ?? '').toString(),
        totalSiswa: (json['total_siswa'] as num?)?.toInt() ?? 0,
        totalKelas: (json['total_kelas'] as num?)?.toInt() ?? 0,
        masuk: (json['masuk'] as num?)?.toInt() ?? 0,
        pulang: (json['pulang'] as num?)?.toInt() ?? 0,
        terlambat: (json['terlambat'] as num?)?.toInt() ?? 0,
        belum: (json['belum'] as num?)?.toInt() ?? 0,
      );
}

class LoginResult {
  final String token;
  final User user;

  const LoginResult({required this.token, required this.user});
}
