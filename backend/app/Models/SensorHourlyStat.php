<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SensorHourlyStat extends Model
{
    protected $fillable = [
        'device',
        'hour_start',
        'avg_level',
        'min_level',
        'max_level',
        'level_samples',
        'avg_debit',
        'min_debit',
        'max_debit',
        'debit_samples',
        'samples',
    ];

    protected function casts(): array
    {
        return [
            'hour_start' => 'datetime',
            'avg_level' => 'float',
            'min_level' => 'float',
            'max_level' => 'float',
            'level_samples' => 'integer',
            'avg_debit' => 'float',
            'min_debit' => 'float',
            'max_debit' => 'float',
            'debit_samples' => 'integer',
            'samples' => 'integer',
        ];
    }
}
