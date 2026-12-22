<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

/**
 * Autentikasi aplikasi Android (mobile-app).
 */
class MobileAuthController extends Controller
{
    public function login(Request $request)
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
            'device' => ['nullable', 'string', 'max:100'],
        ], [
            'email.required' => 'Email wajib diisi.',
            'email.email' => 'Format email tidak valid.',
            'password.required' => 'Password wajib diisi.',
        ]);

        $user = User::where('email', $data['email'])->first();

        if (! $user || ! Hash::check($data['password'], $user->password)) {
            return response()->json([
                'ok' => false,
                'kode' => 'LOGIN_GAGAL',
                'message' => 'Email atau password salah.',
            ], 401);
        }

        $plain = Str::random(64);
        $user->forceFill(['api_token' => hash('sha256', $plain)])->save();

        return response()->json([
            'ok' => true,
            'message' => 'Login berhasil.',
            'token' => $plain,
            'user' => $this->userPayload($user),
        ]);
    }

    public function me(Request $request)
    {
        return response()->json([
            'ok' => true,
            'user' => $this->userPayload($this->user($request)),
        ]);
    }

    public function logout(Request $request)
    {
        $this->user($request)->forceFill(['api_token' => null])->save();

        return response()->json([
            'ok' => true,
            'message' => 'Logout berhasil.',
        ]);
    }

    private function user(Request $request): User
    {
        return $request->attributes->get('mobile_user');
    }

    private function userPayload(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'role' => $user->role ?? 'admin',
        ];
    }
}
