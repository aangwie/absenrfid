<?php

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Autentikasi aplikasi Android (mobile-app) memakai Bearer token.
 *
 * Token dikirim lewat header "Authorization: Bearer <token>" dan dicocokkan
 * dengan hash SHA-256 di kolom users.api_token.
 */
class AuthenticateMobileToken
{
    public function handle(Request $request, Closure $next): Response
    {
        $token = $request->bearerToken() ?: (string) $request->header('X-API-Token', '');

        $user = null;
        if ($token !== '') {
            $user = User::where('api_token', hash('sha256', $token))->first();
        }

        if (! $user) {
            return response()->json([
                'ok' => false,
                'kode' => 'UNAUTHORIZED',
                'message' => 'Sesi berakhir atau token tidak valid. Silakan login kembali.',
            ], 401);
        }

        $request->attributes->set('mobile_user', $user);

        return $next($request);
    }
}
