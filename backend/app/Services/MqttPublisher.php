<?php

namespace App\Services;

use PhpMqtt\Client\ConnectionSettings;
use PhpMqtt\Client\MqttClient;

class MqttPublisher
{
    public function publish(string $topic, string $payload, int $qos, bool $retain): void
    {
        $mqtt = new MqttClient(
            env('MQTT_HOST', 'mosquitto'),
            (int) env('MQTT_PORT', 1883),
            'laravel-' . bin2hex(random_bytes(8)),
        );

        try {
            $mqtt->connect(
                (new ConnectionSettings)
                    ->setUsername(env('MQTT_USERNAME'))
                    ->setPassword(env('MQTT_PASSWORD')),
                true,
            );
            $mqtt->publish($topic, $payload, $qos, $retain);
        } finally {
            if ($mqtt->isConnected()) {
                $mqtt->disconnect();
            }
        }
    }
}
