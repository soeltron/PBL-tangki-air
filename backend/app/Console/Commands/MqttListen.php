<?php

namespace App\Console\Commands;

use App\Models\SensorData;
use App\Services\WaterFillingTracker;
use Illuminate\Console\Command;
use PhpMqtt\Client\MqttClient;
use PhpMqtt\Client\ConnectionSettings;

class MqttListen extends Command
{
    protected $signature = 'mqtt:listen';
    protected $description = 'Subscribe MQTT dan simpan data ke database';

    public function handle()
    {
        $mqtt = new MqttClient(
            env('MQTT_HOST', 'mosquitto'),
            (int) env('MQTT_PORT', 1883),
            'laravel-worker'
        );
        $mqtt->connect((new ConnectionSettings)->setUsername(env("MQTT_USERNAME"))->setPassword(env("MQTT_PASSWORD")), true);
        $this->info('Terhubung ke MQTT, menunggu data...');

        $mqtt->subscribe('tandon/data', function (string $topic, string $message) {
            if ($this->processMessage($message) !== null) {
                $this->line("Disimpan: $message");
            }
        }, 0);

        $mqtt->loop(true);
    }

    public function processMessage(string $message): ?SensorData
    {
        $data = json_decode($message);
        if (
            !is_object($data)
            || !isset($data->device)
            || !in_array($data->device, ['d1', 'd2'], true)
        ) {
            return null;
        }

        if ($data->device === 'd1') {
            if (
                (isset($data->debit) && (!is_numeric($data->debit) || $data->debit < 0))
                || (isset($data->pompa) && !is_bool($data->pompa))
                || (isset($data->katup) && !is_bool($data->katup))
            ) {
                return null;
            }
        } elseif (
            isset($data->level)
            && (!is_numeric($data->level) || $data->level < 0 || $data->level > 100)
        ) {
            return null;
        }

        $receivedAt = now();
        $previousPump = null;
        if ($data->device === 'd1') {
            $previousPump = SensorData::query()
                ->where('device', 'd1')
                ->whereNotNull('pompa_reported_at')
                ->orderByDesc('pompa_reported_at')
                ->orderByDesc('id')
                ->value('pompa');
            $previousPump = $previousPump === null ? null : (bool) $previousPump;
        }

        $attributes = [
            'device' => $data->device,
            'level' => null,
            'level_reported_at' => null,
            'debit' => null,
            'debit_reported_at' => null,
            'pompa' => null,
            'pompa_reported_at' => null,
            'katup' => null,
            'katup_reported_at' => null,
        ];
        $fields = $data->device === 'd2'
            ? ['level']
            : ['debit', 'pompa', 'katup'];

        foreach ($fields as $field) {
            $reportedAtField = "{$field}_reported_at";
            if (isset($data->{$field})) {
                $attributes[$field] = $data->{$field};
                $attributes[$reportedAtField] = $receivedAt;

                continue;
            }

            $previous = SensorData::query()
                ->where('device', $data->device)
                ->whereNotNull($reportedAtField)
                ->where($reportedAtField, '>', $receivedAt->copy()->subSeconds(60))
                ->where($reportedAtField, '<=', $receivedAt)
                ->orderByDesc($reportedAtField)
                ->orderByDesc('id')
                ->first([$field, $reportedAtField]);

            if ($previous !== null) {
                $attributes[$field] = $previous->{$field};
                $attributes[$reportedAtField] = $previous->{$reportedAtField};
            }
        }

        $sensorData = SensorData::create([
            ...$attributes,
            'created_at' => $receivedAt,
            'updated_at' => $receivedAt,
        ]);

        app(WaterFillingTracker::class)->record($sensorData, $previousPump);

        return $sensorData;
    }
}
