<?php

namespace Tests\Feature;

use App\Models\Kelas;
use App\Models\Siswa;
use App\Models\User;
use App\Support\RfidTag;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MobileApiTest extends TestCase
{
    use RefreshDatabase;

    private function loginToken(): string
    {
        User::factory()->create([
            'email' => 'mobile@sekolah.test',
            'password' => 'rahasia123',
        ]);

        $res = $this->postJson('/api/mobile/login', [
            'email' => 'mobile@sekolah.test',
            'password' => 'rahasia123',
            'device' => 'Tes Android',
        ])->assertOk()->assertJsonPath('ok', true);

        return $res->json('token');
    }

    public function test_login_berhasil_dan_gagal(): void
    {
        $this->loginToken();

        $this->postJson('/api/mobile/login', [
            'email' => 'mobile@sekolah.test',
            'password' => 'salah',
        ])->assertStatus(401)->assertJsonPath('kode', 'LOGIN_GAGAL');
    }

    public function test_endpoint_mobile_butuh_token(): void
    {
        $this->getJson('/api/mobile/siswa')->assertStatus(401)->assertJsonPath('kode', 'UNAUTHORIZED');
        $this->withToken('token-palsu')->getJson('/api/mobile/siswa')->assertStatus(401);
    }

    public function test_crud_siswa_dan_validasi_rfid_10_digit(): void
    {
        $token = $this->loginToken();
        $kelas = Kelas::create(['nama' => '7A']);
        $auth = ['Authorization' => 'Bearer '.$token];

        $this->getJson('/api/mobile/me', $auth)->assertOk()->assertJsonPath('user.email', 'mobile@sekolah.test');
        $this->getJson('/api/mobile/kelas', $auth)->assertOk()->assertJsonCount(1, 'data');

        // RFID < 6 digit ditolak; kunci 6H8D (8 digit) dan 8H10D (10 digit) diterima.
        $this->postJson('/api/mobile/siswa', [
            'nisn' => '0082234749',
            'rfid_tag' => '12345',
            'nama' => 'Siswa NFC',
            'kelas_id' => $kelas->id,
            'gender' => 'L',
        ], $auth)->assertStatus(422)->assertJsonValidationErrors(['rfid_tag']);

        $create = $this->postJson('/api/mobile/siswa', [
            'nisn' => '0082234749',
            'rfid_tag' => '2234749610',
            'nama' => 'Siswa NFC',
            'kelas_id' => $kelas->id,
            'gender' => 'L',
            'no_hp_ortu' => '6281234567890',
            'tempat_lahir' => 'Bandung',
            'tanggal_lahir' => '2011-05-12',
            'tahun_masuk' => 2023,
        ], $auth)->assertStatus(201)->assertJsonPath('ok', true)
            ->assertJsonPath('data.rfid_tag', '2234749610')
            ->assertJsonPath('data.kelas_nama', '7A');

        $id = $create->json('data.id');

        // RFID duplikat ditolak.
        $this->postJson('/api/mobile/siswa', [
            'nisn' => '0082234750',
            'rfid_tag' => '2234749610',
            'nama' => 'Duplikat',
            'kelas_id' => $kelas->id,
            'gender' => 'P',
        ], $auth)->assertStatus(422)->assertJsonValidationErrors(['rfid_tag']);

        // Data lama dengan RFID non-10 digit tetap bisa diedit tanpa mengganti RFID.
        $lama = Siswa::create([
            'nisn' => '0080000001', 'rfid_tag' => '2094812', 'nama' => 'Data Lama',
            'kelas_id' => $kelas->id, 'gender' => 'L',
        ]);
        $this->postJson('/api/mobile/siswa/'.$lama->id, [
            'nisn' => '0080000001',
            'rfid_tag' => '2094812',
            'nama' => 'Data Lama Update',
            'kelas_id' => $kelas->id,
            'gender' => 'L',
        ], $auth)->assertOk()->assertJsonPath('data.nama', 'Data Lama Update')
            ->assertJsonPath('data.rfid_tag', '2094812');
        $lama->delete();
        $this->assertDatabaseCount('tb_siswa', 1);

        // Daftar + pencarian.
        $this->getJson('/api/mobile/siswa?q=Siswa+NFC', $auth)->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.nama', 'Siswa NFC');

        // Cek RFID dengan ignore_id saat edit siswa sendiri.
        $this->getJson('/api/mobile/siswa/cek-rfid?rfid_tag=2234749610', $auth)->assertOk()->assertJsonPath('exists', true);
        $this->getJson('/api/mobile/siswa/cek-rfid?rfid_tag=2234749610&ignore_id='.$id, $auth)->assertOk()->assertJsonPath('exists', false);

        // Update via POST (kompatibel multipart upload foto dari Android).
        $this->postJson('/api/mobile/siswa/'.$id, [
            'nisn' => '0082234749',
            'rfid_tag' => '1234567890',
            'nama' => 'Siswa NFC Update',
            'kelas_id' => $kelas->id,
            'gender' => 'P',
        ], $auth)->assertOk()->assertJsonPath('data.nama', 'Siswa NFC Update')
            ->assertJsonPath('data.rfid_tag', '1234567890');

        // Dashboard ringkas.
        $this->getJson('/api/mobile/dashboard', $auth)->assertOk()
            ->assertJsonPath('total_siswa', 1);

        // Hapus siswa.
        $this->deleteJson('/api/mobile/siswa/'.$id, [], $auth)->assertOk();
        $this->assertDatabaseMissing('tb_siswa', ['id' => $id]);

        // Logout mencabut token.
        $this->postJson('/api/mobile/logout', [], $auth)->assertOk();
        $this->getJson('/api/mobile/me', $auth)->assertStatus(401);
    }

    public function test_store_dan_update_dari_android_multipart_mengembalikan_tipe_data_sesuai(): void
    {
        $token = $this->loginToken();
        $kelas = Kelas::create(['nama' => '7A']);
        $auth = ['Authorization' => 'Bearer '.$token, 'Accept' => 'application/json'];

        // Android mengirim MultipartRequest: semua field berupa string (termasuk kelas_id).
        // Respons harus mengembalikan id/kelas_id/tahun_masuk sebagai angka JSON, bukan string,
        // agar Siswa.fromJson di Flutter tidak melempar TypeError saat menyimpan.
        $create = $this->withHeaders($auth)->post('/api/mobile/siswa', [
            'nisn' => '0081111111',
            'rfid_tag' => '12825249',
            'nama' => 'Siswa Multipart',
            'kelas_id' => (string) $kelas->id,
            'gender' => 'P',
            'tempat_lahir' => 'Pacitan',
            'tanggal_lahir' => '2012-03-04',
            'tahun_masuk' => '2024',
            'no_hp_ortu' => '081234567890',
        ]);
        $create->assertStatus(201)->assertJsonPath('ok', true);
        $this->assertIsInt($create->json('data.id'));
        $this->assertIsInt($create->json('data.kelas_id'));
        $this->assertIsInt($create->json('data.tahun_masuk'));

        $id = $create->json('data.id');

        $update = $this->withHeaders($auth)->post('/api/mobile/siswa/'.$id, [
            'nisn' => '0081111111',
            'rfid_tag' => '2861708165',
            'nama' => 'Siswa Multipart Update',
            'kelas_id' => (string) $kelas->id,
            'gender' => 'L',
            'tempat_lahir' => '',
            'tanggal_lahir' => '',
            'tahun_masuk' => '',
            'no_hp_ortu' => '',
        ]);
        $update->assertOk()
            ->assertJsonPath('ok', true)
            ->assertJsonPath('data.nama', 'Siswa Multipart Update')
            ->assertJsonPath('data.rfid_tag', '2861708165');
        $this->assertIsInt($update->json('data.id'));
        $this->assertIsInt($update->json('data.kelas_id'));
        $this->assertNull($update->json('data.tahun_masuk'));

        // kasus update tanpa mengganti RFID lama (non-angka/7 digit) tetap berhasil.
        $lama = Siswa::create([
            'nisn' => '0082222222', 'rfid_tag' => 'abc-lama', 'nama' => 'RFID Non Angka',
            'kelas_id' => $kelas->id, 'gender' => 'L',
        ]);
        $this->withHeaders($auth)->post('/api/mobile/siswa/'.$lama->id, [
            'nisn' => '0082222222',
            'rfid_tag' => 'abc-lama',
            'nama' => 'RFID Non Angka Update',
            'kelas_id' => (string) $kelas->id,
            'gender' => 'L',
        ])->assertOk()->assertJsonPath('data.nama', 'RFID Non Angka Update');
    }

    public function test_rfid_little_endian_8h10d_dan_6h8d_dikenali(): void
    {
        $token = $this->loginToken();
        $kelas = Kelas::create(['nama' => '7A']);
        $auth = ['Authorization' => 'Bearer '.$token];

        // 8H10D: UID 85 33 92 AA -> reverse AA 92 33 85 = 2861708165.
        $this->assertContains('2861708165', RfidTag::varian('2234749610'));
        // 6H8D: UID A1 B2 C3 -> reverse C3 B2 A1 = 12825249 (big-endian 10597059).
        $this->assertContains('12825249', RfidTag::varian('10597059'));

        $this->postJson('/api/mobile/siswa', [
            'nisn' => '0090000001',
            'rfid_tag' => '12825249',
            'nama' => 'Siswa 6H8D',
            'kelas_id' => $kelas->id,
            'gender' => 'L',
        ], $auth)->assertStatus(201)->assertJsonPath('data.rfid_tag', '12825249');

        $this->postJson('/api/mobile/siswa', [
            'nisn' => '0090000002',
            'rfid_tag' => '2861708165',
            'nama' => 'Siswa 8H10D',
            'kelas_id' => $kelas->id,
            'gender' => 'P',
        ], $auth)->assertStatus(201)->assertJsonPath('data.rfid_tag', '2861708165');

        // Cek RFID memakai varian big-endian lama tetap menemukan siswa.
        $this->getJson('/api/mobile/siswa/cek-rfid?rfid_tag=10597059', $auth)
            ->assertOk()->assertJsonPath('exists', true)
            ->assertJsonPath('nama', 'Siswa 6H8D')
            ->assertJsonPath('tag', '12825249');

        // Kunci big-endian yang setara dengan siswa lain ditolak sebagai duplikat.
        $this->postJson('/api/mobile/siswa', [
            'nisn' => '0090000003',
            'rfid_tag' => '2234749610',
            'nama' => 'Duplikat Varian',
            'kelas_id' => $kelas->id,
            'gender' => 'L',
        ], $auth)->assertStatus(422)->assertJsonValidationErrors(['rfid_tag']);

        // Tap absensi dengan kunci big-endian (firmware lama) tetap mengenali siswa.
        $this->assertSame('Siswa 8H10D', RfidTag::cari('2234749610')?->nama);
        $this->assertSame('Siswa 6H8D', RfidTag::cari('10597059')?->nama);
    }
}
