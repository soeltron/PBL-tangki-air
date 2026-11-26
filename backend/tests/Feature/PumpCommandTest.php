<?php

namespace Tests\Feature;

use App\Models\SensorData;
use App\Models\Setting;
use App\Models\User;
use App\Services\MqttPublisher;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Log;
use Laravel\Sanctum\Sanctum;
use RuntimeException;
use Tests\TestCase;

class PumpCommandTest extends TestCase
{
    use RefreshDatabase;

    private FakeMqttPublisher $publisher;

    protected function setUp(): void
    {
        parent::setUp();

        $this->publisher = new FakeMqttPublisher;
        $this->app->instance(MqttPublisher::class, $this->publisher);
    }

    public function test_command_requires_a_sanctum_token(): void
    {
        $this->postJson('/api/pump/command', ['command' => 'on'])
            ->assertUnauthorized();
    }

    public function test_command_must_be_on_or_off(): void
    {
        Sanctum::actingAs($this->user('user'));

        $this->postJson('/api/pump/command', ['command' => 'start'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('command');
    }

    public function test_role_without_manual_pump_permission_is_forbidden(): void
    {
        Sanctum::actingAs($this->user('user'));
        $this->disableAutomaticPump();

        $this->postJson('/api/pump/command', ['command' => 'off'])
            ->assertForbidden();
    }

    public function test_manual_command_is_rejected_while_automatic_pump_is_enabled(): void
    {
        Sanctum::actingAs($this->user('admin'));
        $this->settings(automaticPump: true);

        $this->postJson('/api/pump/command', ['command' => 'off'])
            ->assertStatus(409)
            ->assertJsonPath('message', 'Matikan mode otomatis dulu.');

        $this->assertSame([], $this->publisher->publishedMessages);
    }

    public function test_turning_on_is_rejected_when_latest_tank_level_reaches_pump_off_level(): void
    {
        Sanctum::actingAs($this->user('admin'));
        $this->settings(automaticPump: false, pumpOffLevel: 90);
        SensorData::create([
            'device' => 'd1',
            'level' => 90,
            'suhu' => 25,
            'pompa' => false,
        ]);

        $this->postJson('/api/pump/command', ['command' => 'on'])
            ->assertStatus(409)
            ->assertJsonPath('message', 'Tandon sudah penuh.');

        $this->assertSame([], $this->publisher->publishedMessages);
    }

    public function test_manual_commands_publish_json_without_retain_and_allow_missing_sensor_data(): void
    {
        Sanctum::actingAs($this->user('admin'));
        $this->settings(automaticPump: false);
        Log::spy();

        $this->postJson('/api/pump/command', ['command' => 'on'])
            ->assertStatus(202)
            ->assertJsonPath('message', 'Perintah dikirim, menunggu konfirmasi perangkat');
        $this->postJson('/api/pump/command', ['command' => 'off'])
            ->assertStatus(202);

        $this->assertSame([[
            'topic' => 'tandon/pompa/cmd',
            'payload' => '{"command":"ON"}',
            'qos' => 1,
            'retain' => false,
        ], [
            'topic' => 'tandon/pompa/cmd',
            'payload' => '{"command":"OFF"}',
            'qos' => 1,
            'retain' => false,
        ]], $this->publisher->publishedMessages);
        Log::shouldHaveReceived('warning')
            ->once()
            ->with('Tidak ada data sensor d1 saat perintah pompa manual.', \Mockery::on(
                fn (array $context): bool => $context['user_id'] === auth()->id()
                    && $context['command'] === 'on'
                    && isset($context['requested_at']),
            ));
    }

    public function test_dashboard_manual_command_uses_the_backend_publisher(): void
    {
        $this->actingAs($this->user('admin'), 'web');
        $this->settings(automaticPump: false);

        $this->postJson('/dashboard/data/pump-command', ['command' => 'off'])
            ->assertStatus(202)
            ->assertJsonPath('message', 'Perintah dikirim, menunggu konfirmasi perangkat');

        $this->assertSame('{"command":"OFF"}', $this->publisher->publishedMessages[0]['payload']);
    }

    public function test_publish_failure_returns_service_unavailable(): void
    {
        Sanctum::actingAs($this->user('admin'));
        $this->settings(automaticPump: false);
        $this->publisher->fail = true;

        $this->postJson('/api/pump/command', ['command' => 'off'])
            ->assertStatus(503)
            ->assertJsonPath('message', 'Gagal mengirim perintah ke perangkat.');
    }

    public function test_a_user_is_limited_to_six_commands_per_minute(): void
    {
        Sanctum::actingAs($this->user('admin'));
        $this->settings(automaticPump: false);

        for ($command = 0; $command < 6; $command++) {
            $this->postJson('/api/pump/command', ['command' => 'off'])
                ->assertStatus(202);
        }

        $this->postJson('/api/pump/command', ['command' => 'off'])
            ->assertTooManyRequests();

        $this->assertCount(6, $this->publisher->publishedMessages);
    }

    private function user(string $role): User
    {
        $user = User::factory()->create();
        $user->forceFill(['role' => $role])->save();

        return $user;
    }

    private function settings(bool $automaticPump, float $pumpOffLevel = 95): void
    {
        Setting::query()->create([
            'batas_air' => 30,
            'batas_suhu' => 30,
            'batas_debit' => 1,
            'capacity_liters' => 1000,
            'pump_on_level' => 30,
            'pump_off_level' => $pumpOffLevel,
            'automatic_pump' => $automaticPump,
        ]);
    }

    private function disableAutomaticPump(): void
    {
        $this->settings(automaticPump: false);
    }
}

class FakeMqttPublisher extends MqttPublisher
{
    public array $publishedMessages = [];

    public bool $fail = false;

    public function publish(string $topic, string $payload, int $qos, bool $retain): void
    {
        if ($this->fail) {
            throw new RuntimeException('Simulated publisher failure.');
        }

        $this->publishedMessages[] = compact('topic', 'payload', 'qos', 'retain');
    }
}
