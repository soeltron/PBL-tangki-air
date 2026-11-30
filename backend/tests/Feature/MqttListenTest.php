<?php

namespace Tests\Feature;

use App\Console\Commands\MqttListen;
use App\Models\SensorData;
use App\Models\User;
use App\Models\WaterFilling;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class MqttListenTest extends TestCase
{
    use RefreshDatabase;

    protected function tearDown(): void
    {
        Carbon::setTestNow();

        parent::tearDown();
    }

    public function test_d1_message_with_only_its_fields_is_saved(): void
    {
        $sensor = app(MqttListen::class)->processMessage(
            '{"device":"d1","debit":2.4,"pompa":true,"katup":true}',
        );

        $this->assertNotNull($sensor);
        $this->assertSame('d1', $sensor->device);
        $this->assertNull($sensor->level);
        $this->assertSame(2.4, $sensor->debit);
        $this->assertTrue($sensor->pompa);
        $this->assertTrue($sensor->katup);
        $this->assertDatabaseCount('sensor_data', 1);
    }

    public function test_d2_message_with_only_its_level_is_saved(): void
    {
        $sensor = app(MqttListen::class)->processMessage(
            '{"device":"d2","level":57.3}',
        );

        $this->assertNotNull($sensor);
        $this->assertSame('d2', $sensor->device);
        $this->assertSame(57.3, $sensor->level);
        $this->assertNull($sensor->debit);
        $this->assertNull($sensor->pompa);
        $this->assertNull($sensor->katup);
        $this->assertDatabaseCount('sensor_data', 1);
    }

    public function test_partial_d1_message_carries_forward_recent_fields_without_refreshing_their_age(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-27 04:00:00'));
        $listener = app(MqttListen::class);
        $listener->processMessage('{"device":"d1","debit":2.4,"pompa":true,"katup":true}');

        Carbon::setTestNow(now()->addSeconds(30));
        $partial = $listener->processMessage('{"device":"d1","debit":2.8}');

        $this->assertNotNull($partial);
        $this->assertSame(2.8, $partial->debit);
        $this->assertTrue($partial->pompa);
        $this->assertTrue($partial->katup);
        $this->assertEquals(
            Carbon::parse('2026-11-27 04:00:00'),
            $partial->pompa_reported_at,
        );
        $this->assertDatabaseCount('sensor_data', 2);
    }

    public function test_fields_older_than_sixty_seconds_are_null_and_not_returned_as_current(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-27 04:00:00'));
        $listener = app(MqttListen::class);
        $listener->processMessage('{"device":"d1","debit":2.4,"pompa":true,"katup":true}');
        $listener->processMessage('{"device":"d2","level":57.3}');

        Carbon::setTestNow(now()->addSeconds(61));
        $d1 = $listener->processMessage('{"device":"d1","katup":false}');
        $d2 = $listener->processMessage('{"device":"d2"}');

        $this->assertNull($d1?->debit);
        $this->assertNull($d1?->pompa);
        $this->assertFalse($d1?->katup);
        $this->assertNull($d2?->level);

        Sanctum::actingAs(User::factory()->create());
        $this->getJson('/api/latest')
            ->assertOk()
            ->assertJsonPath('d1.debit', null)
            ->assertJsonPath('d1.pompa', null)
            ->assertJsonPath('d1.katup', false)
            ->assertJsonPath('d2.level', null);
    }

    public function test_invalid_values_and_invalid_devices_are_not_recorded(): void
    {
        $listener = app(MqttListen::class);
        $invalidMessages = [
            '{invalid json',
            'null',
            '[]',
            '{}',
            '{"device":"d3","level":20}',
            '{"device":"d1","debit":-0.1}',
            '{"device":"d1","pompa":1}',
            '{"device":"d1","katup":"true"}',
            '{"device":"d2","level":-1}',
            '{"device":"d2","level":100.1}',
            '{"device":"d2","level":"high"}',
        ];

        foreach ($invalidMessages as $message) {
            $this->assertNull($listener->processMessage($message), $message);
        }

        $this->assertDatabaseCount('sensor_data', 0);
        $this->assertDatabaseCount('water_fillings', 0);
    }

    public function test_pump_transition_from_d1_tracks_d2_level_and_d1_flow(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-27 04:00:00'));
        $listener = app(MqttListen::class);
        $listener->processMessage('{"device":"d2","level":40}');
        $listener->processMessage('{"device":"d1","debit":2.4,"pompa":true,"katup":true}');

        Carbon::setTestNow(now()->addSeconds(20));
        $listener->processMessage('{"device":"d2","level":55}');
        $listener->processMessage('{"device":"d1","debit":2.6}');

        Carbon::setTestNow(now()->addSeconds(20));
        $listener->processMessage('{"device":"d1","pompa":false}');

        $filling = WaterFilling::firstOrFail();
        $this->assertNotNull($filling->ended_at);
        $this->assertSame(40.0, $filling->start_level);
        $this->assertSame(55.0, $filling->end_level);
        $this->assertSame(2.4, $filling->start_debit);
        $this->assertSame(2.6, $filling->end_debit);
        $this->assertDatabaseCount('water_fillings', 1);
    }
}
