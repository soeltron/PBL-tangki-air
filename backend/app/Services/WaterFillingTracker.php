<?php

namespace App\Services;

use App\Models\SensorData;
use App\Models\WaterFilling;
use Illuminate\Support\Facades\DB;

class WaterFillingTracker
{
    public function record(SensorData $sensor, ?bool $previousPumpOn): void
    {
        if ($sensor->device === 'd1') {
            if ($sensor->pompa !== null) {
                $this->recordPumpState($sensor, (bool) $sensor->pompa, $previousPumpOn);
            }

            return;
        }

        if ($sensor->device === 'd2') {
            DB::transaction(function () use ($sensor): void {
                $filling = WaterFilling::query()
                    ->whereNull('ended_at')
                    ->lockForUpdate()
                    ->latest('started_at')
                    ->first();

                if ($filling !== null) {
                    $filling->update([
                        'end_level' => $sensor->level,
                        'end_debit' => $this->latestFreshValue(
                            'd1',
                            'debit',
                            'debit_reported_at',
                            $sensor->created_at,
                        ),
                    ]);
                }
            });
        }
    }

    private function recordPumpState(
        SensorData $sensor,
        bool $pumpOn,
        ?bool $previousPumpOn,
    ): void
    {
        DB::transaction(function () use ($sensor, $pumpOn, $previousPumpOn): void {
            $level = $this->latestFreshValue(
                'd2',
                'level',
                'level_reported_at',
                $sensor->created_at,
            );
            $filling = WaterFilling::query()
                ->whereNull('ended_at')
                ->lockForUpdate()
                ->latest('started_at')
                ->first();

            if ($pumpOn) {
                if (!$filling) {
                    if ($previousPumpOn === true) {
                        return;
                    }

                    $filling = new WaterFilling([
                        'started_at' => $sensor->created_at,
                        'start_level' => $level,
                        'start_debit' => $sensor->debit,
                    ]);
                }

                $filling->end_level = $level;
                $filling->end_debit = $sensor->debit;
                $filling->save();
            } elseif ($filling) {
                $filling->ended_at = $sensor->created_at;
                $filling->end_level = $level;
                $filling->end_debit = $sensor->debit;
                $filling->save();
            }
        });
    }

    private function latestFreshValue(
        string $device,
        string $field,
        string $reportedAtField,
        $at,
    ): mixed {
        return SensorData::query()
            ->where('device', $device)
            ->whereNotNull($reportedAtField)
            ->where($reportedAtField, '>', $at->copy()->subSeconds(60))
            ->where($reportedAtField, '<=', $at)
            ->orderByDesc($reportedAtField)
            ->orderByDesc('id')
            ->value($field);
    }
}
