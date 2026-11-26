<?php

namespace App\Http\Controllers;

use App\Models\SensorData;
use App\Models\Setting;
use App\Services\MqttPublisher;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Throwable;

class PumpCommandController extends Controller
{
    public function store(Request $request, MqttPublisher $publisher): JsonResponse
    {
        $data = $request->validate([
            'command' => ['required', 'in:on,off'],
        ]);
        $command = $data['command'];
        $user = $request->user();
        $requestedAt = now()->toIso8601String();

        Log::info('Perintah pompa manual diminta.', [
            'user_id' => $user?->id,
            'command' => $command,
            'requested_at' => $requestedAt,
        ]);

        if ($user?->role !== 'admin') {
            return response()->json([
                'message' => 'Hanya admin yang dapat mengendalikan pompa secara manual.',
            ], 403);
        }

        $setting = Setting::firstOrCreate(['id' => 1], [
            'batas_air' => 30,
            'batas_suhu' => 30,
            'batas_debit' => 1,
        ]);

        if ($setting->automatic_pump) {
            return response()->json([
                'message' => 'Matikan mode otomatis dulu.',
            ], 409);
        }

        if ($command === 'on') {
            $latest = SensorData::query()
                ->where('device', 'd1')
                ->latest('id')
                ->first();

            if ($latest === null) {
                Log::warning('Tidak ada data sensor d1 saat perintah pompa manual.', [
                    'user_id' => $user->id,
                    'command' => $command,
                    'requested_at' => $requestedAt,
                ]);
            } elseif ($latest->level !== null && $latest->level >= $setting->pump_off_level) {
                return response()->json([
                    'message' => 'Tandon sudah penuh.',
                ], 409);
            } elseif ($latest->level === null) {
                Log::warning('Level sensor d1 tidak tersedia saat perintah pompa manual.', [
                    'user_id' => $user->id,
                    'command' => $command,
                    'requested_at' => $requestedAt,
                ]);
            }
        }

        try {
            $publisher->publish(
                'tandon/pompa/cmd',
                json_encode(['command' => strtoupper($command)], JSON_THROW_ON_ERROR),
                1,
                false,
            );
        } catch (Throwable $exception) {
            Log::error('Gagal menerbitkan perintah pompa manual.', [
                'user_id' => $user->id,
                'command' => $command,
                'requested_at' => $requestedAt,
                'exception' => $exception::class,
            ]);

            return response()->json([
                'message' => 'Gagal mengirim perintah ke perangkat.',
            ], 503);
        }

        return response()->json([
            'message' => 'Perintah dikirim, menunggu konfirmasi perangkat',
        ], 202);
    }
}
