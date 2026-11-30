<?php

namespace Tests\Feature;

use App\Models\SensorData;
use App\Models\SensorHourlyStat;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SensorStatsTest extends TestCase
{
    use RefreshDatabase;

    protected function tearDown(): void
    {
        Carbon::setTestNow();

        parent::tearDown();
    }

    public function test_aggregation_excludes_missing_fields_and_is_idempotent(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-03 14:30:00'));
        $this->createReading([
            'device' => 'd1',
            'debit' => 1,
        ], '2026-11-03 14:05:00');
        $this->createReading([
            'device' => 'd1',
            'debit' => 3,
        ], '2026-11-03 14:45:00');
        $this->createReading([
            'device' => 'd1',
            'pompa' => true,
        ], '2026-11-03 14:50:00');
        $this->createReading([
            'device' => 'd2',
            'level' => 99,
        ], '2026-11-03 14:10:00');

        $this->artisan('stats:aggregate', ['--hours' => 24])
            ->expectsOutput('Aggregated 2 hourly row(s).')
            ->assertExitCode(0);

        $this->assertDatabaseHas('sensor_hourly_stats', [
            'device' => 'd1',
            'hour_start' => '2026-11-03 14:00:00',
            'avg_level' => null,
            'level_samples' => 0,
            'avg_debit' => 2,
            'debit_samples' => 2,
            'samples' => 3,
        ]);
        $this->assertDatabaseHas('sensor_hourly_stats', [
            'device' => 'd2',
            'hour_start' => '2026-11-03 14:00:00',
            'avg_level' => 99,
            'level_samples' => 1,
            'avg_debit' => null,
            'debit_samples' => 0,
            'samples' => 1,
        ]);
        $this->assertDatabaseCount('sensor_hourly_stats', 2);

        $this->createReading([
            'device' => 'd1',
            'debit' => 5,
        ], '2026-11-03 14:55:00');

        $this->artisan('stats:aggregate', ['--hours' => 24])->assertExitCode(0);

        $this->assertDatabaseCount('sensor_hourly_stats', 2);
        $this->assertDatabaseHas('sensor_hourly_stats', [
            'device' => 'd1',
            'hour_start' => '2026-11-03 14:00:00',
            'avg_debit' => 3,
            'debit_samples' => 3,
            'samples' => 4,
        ]);
    }

    public function test_stats_endpoint_requires_auth_and_valid_device(): void
    {
        $this->getJson('/api/stats?device=d1')->assertUnauthorized();

        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/stats?device=invalid')->assertUnprocessable();
    }

    public function test_authenticated_user_can_read_ordered_hourly_stats_without_temperature(): void
    {
        Sanctum::actingAs(User::factory()->create());
        SensorHourlyStat::create([
            'device' => 'd1',
            'hour_start' => now()->startOfHour()->subHour(),
            'avg_debit' => 2,
            'min_debit' => 1,
            'max_debit' => 3,
            'debit_samples' => 2,
            'samples' => 2,
        ]);
        SensorHourlyStat::create([
            'device' => 'd1',
            'hour_start' => now()->startOfHour(),
            'avg_debit' => 4,
            'min_debit' => 3,
            'max_debit' => 5,
            'debit_samples' => 3,
            'samples' => 3,
        ]);

        $response = $this->getJson('/api/stats?device=d1&range=24h')
            ->assertOk()
            ->assertJsonPath('device', 'd1')
            ->assertJsonPath('range', '24h')
            ->assertJsonPath('points.0.avg_debit', 2)
            ->assertJsonPath('points.1.avg_debit', 4)
            ->assertJsonPath('summary.avg_debit', 3.2)
            ->assertJsonStructure([
                'device',
                'range',
                'points' => [[
                    'hour',
                    'avg_level',
                    'min_level',
                    'max_level',
                    'level_samples',
                    'avg_debit',
                    'min_debit',
                    'max_debit',
                    'debit_samples',
                    'samples',
                ]],
                'summary' => [
                    'avg_level',
                    'min_level',
                    'max_level',
                    'avg_debit',
                    'min_debit',
                    'max_debit',
                ],
            ]);

    }

    public function test_stats_summary_averages_use_per_field_sample_counts(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-04 12:00:00'));
        Sanctum::actingAs(User::factory()->create());

        foreach ([
            [
                'avg_level' => 47.5,
                'level_samples' => 2,
                'avg_debit' => 4.5,
                'debit_samples' => 2,
                'samples' => 4,
            ],
            [
                'avg_level' => 30,
                'level_samples' => 1,
                'avg_debit' => 3,
                'debit_samples' => 1,
                'samples' => 3,
            ],
            [
                'avg_level' => 55,
                'level_samples' => 1,
                'avg_debit' => 5,
                'debit_samples' => 1,
                'samples' => 3,
            ],
            [
                'avg_level' => 70,
                'level_samples' => 1,
                'avg_debit' => 7,
                'debit_samples' => 1,
                'samples' => 3,
            ],
            [
                'avg_level' => null,
                'level_samples' => 0,
                'avg_debit' => null,
                'debit_samples' => 0,
                'samples' => 10,
            ],
        ] as $index => $averages) {
            SensorHourlyStat::create([
                'device' => 'd1',
                'hour_start' => now()->startOfHour()->subHours($index),
                ...$averages,
            ]);
        }

        $this->getJson('/api/stats?device=d1&range=24h')
            ->assertOk()
            ->assertJsonPath('summary.avg_level', 50)
            ->assertJsonPath('summary.avg_debit', 4.8);
    }

    private function createReading(array $attributes, string $createdAt): void
    {
        SensorData::create($attributes)
            ->forceFill(['created_at' => $createdAt])
            ->save();
    }
}
