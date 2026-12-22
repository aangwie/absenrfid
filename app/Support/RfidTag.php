<?php

namespace App\Support;

use App\Models\Siswa;

/**
 * Utilitas kunci RFID untuk kartu NFC 8H10D (4 byte -> 10 digit) dan 6H8D
 * (3 byte -> 8 digit).
 *
 * Aplikasi Android menyimpan kunci utama dalam urutan byte reverse /
 * little-endian. Data lama hasil reader RC522 (big-endian) dan data seed
 * tetap dapat dikenali dengan mencocokkan semua varian byte-order kunci.
 */
class RfidTag
{
    public const MIN_DIGITS = 6;

    public const MAX_DIGITS = 25;

    /** Ambil hanya digit dari input RFID. */
    public static function bersih(string $tag): string
    {
        return preg_replace('/[^0-9]/', '', trim($tag)) ?? '';
    }

    /** Validasi kunci RFID numerik 6–25 digit (6H8D, 8H10D, UID lebih panjang). */
    public static function valid(string $tag): bool
    {
        $t = self::bersih($tag);
        $len = strlen($t);

        return $t === trim($tag) && $len >= self::MIN_DIGITS && $len <= self::MAX_DIGITS;
    }

    /**
     * Semua varian desimal sebuah tag: nilai asli (big-endian/RC522) dan
     * nilai hasil pembalikan byte (little-endian/8H10D/6H8D), termasuk varian
     * tanpa dan dengan nol di depan.
     *
     * @return array<int, string>
     */
    public static function varian(string $tag): array
    {
        $raw = trim($tag);
        if ($raw === '') {
            return [];
        }

        $out = [$raw];
        $t = self::bersih($raw);

        if ($t !== '' && strlen($t) <= self::MAX_DIGITS) {
            $out[] = $t;
            // 3 byte (6H8D), 4 byte (8H10D), 7 byte (UID NTAG), 10 byte.
            foreach ([3, 4, 7, 10] as $bytes) {
                $hexTerbalik = self::decimalToReversedHex($t, $bytes);
                if ($hexTerbalik === null) {
                    continue;
                }
                $dec = self::hexToDecimal($hexTerbalik);
                $maxDigits = self::maxDigits($bytes);
                $out[] = $dec;
                $out[] = str_pad($dec, $maxDigits, '0', STR_PAD_LEFT);
            }
        }

        return array_values(array_unique(array_filter($out, fn ($v) => $v !== '')));
    }

    /** Cari siswa berdasarkan RFID, cocok dengan big-endian maupun little-endian. */
    public static function cari(string $tag, ?int $ignoreId = null): ?Siswa
    {
        $varian = self::varian($tag);
        if ($varian === []) {
            return null;
        }

        return Siswa::whereIn('rfid_tag', $varian)
            ->when($ignoreId !== null, fn ($q) => $q->where('id', '!=', $ignoreId))
            ->first();
    }

    /** Jumlah digit desimal maksimum untuk UID sepanjang $bytes byte. */
    public static function maxDigits(int $bytes): int
    {
        return (int) ceil($bytes * 2 * log10(16));
    }

    /**
     * Ubah angka desimal menjadi hex UID terbalik (little-endian) untuk
     * panjang kartu tertentu. Mengembalikan null bila nilai tidak muat.
     */
    private static function decimalToReversedHex(string $dec, int $bytes): ?string
    {
        $dec = ltrim($dec, '0');
        if ($dec === '') {
            $dec = '0';
        }
        if (strlen($dec) > self::maxDigits($bytes)) {
            return null;
        }

        $digits = array_map('intval', str_split($dec));
        $bytesOut = [];
        for ($i = 0; $i < $bytes; $i++) {
            $rem = 0;
            $next = [];
            foreach ($digits as $d) {
                $cur = $rem * 10 + $d;
                $q = intdiv($cur, 256);
                $rem = $cur % 256;
                if ($q !== 0 || $next !== []) {
                    $next[] = $q;
                }
            }
            // Byte paling rendah keluar lebih dulu = urutan terbalik.
            $bytesOut[] = $rem;
            $digits = $next !== [] ? $next : [0];
        }

        return implode('', array_map(fn ($b) => sprintf('%02X', $b), $bytesOut));
    }

    /** Konversi hex ke desimal tanpa bergantung pada presisi float. */
    private static function hexToDecimal(string $hex): string
    {
        $dec = '0';
        foreach (str_split($hex) as $ch) {
            $carry = (int) hexdec($ch);
            $res = '';
            for ($i = strlen($dec) - 1; $i >= 0; $i--) {
                $x = ((int) $dec[$i]) * 16 + $carry;
                $res = ($x % 10).$res;
                $carry = intdiv($x, 10);
            }
            while ($carry > 0) {
                $res = ($carry % 10).$res;
                $carry = intdiv($carry, 10);
            }
            $dec = ltrim($res, '0') ?: '0';
        }

        return $dec;
    }
}
