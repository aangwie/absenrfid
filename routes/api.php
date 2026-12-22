<?php

use App\Http\Controllers\Api\MobileAuthController;
use App\Http\Controllers\Api\MobileSiswaController;
use App\Http\Controllers\Api\TapController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| API Perangkat RFID (ESP32 + MFRC522)
|--------------------------------------------------------------------------
|
| Semua rute di sini otomatis berprefix /api dan memakai grup middleware
| "api" (tanpa sesi & tanpa CSRF). Autentikasi memakai header X-API-Key.
|
*/

Route::middleware(['rfid.key'])->group(function () {
    Route::post('/tap', [TapController::class, 'tap'])->middleware('throttle:rfid');
    Route::get('/ping', [TapController::class, 'ping']);
});

/*
|--------------------------------------------------------------------------
| API Aplikasi Android (mobile-app)
|--------------------------------------------------------------------------
|
| Login memakai email + password dan mengembalikan Bearer token. Endpoint
| di dalam grup mobile.auth memakai header "Authorization: Bearer <token>".
|
*/
Route::prefix('mobile')->group(function () {
    Route::post('/login', [MobileAuthController::class, 'login'])->middleware('throttle:20,1');

    Route::middleware('mobile.auth')->group(function () {
        Route::post('/logout', [MobileAuthController::class, 'logout']);
        Route::get('/me', [MobileAuthController::class, 'me']);
        Route::get('/dashboard', [MobileSiswaController::class, 'dashboard']);
        Route::get('/kelas', [MobileSiswaController::class, 'kelas']);
        Route::get('/siswa', [MobileSiswaController::class, 'index']);
        Route::get('/siswa/cek-rfid', [MobileSiswaController::class, 'cekRfid']);
        Route::post('/siswa', [MobileSiswaController::class, 'store']);
        Route::get('/siswa/{siswa}', [MobileSiswaController::class, 'show']);
        Route::post('/siswa/{siswa}', [MobileSiswaController::class, 'update']);
        Route::delete('/siswa/{siswa}', [MobileSiswaController::class, 'destroy']);
    });
});
