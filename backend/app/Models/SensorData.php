<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SensorData extends Model
{
    protected $table = 'sensor_data';
    protected $fillable = [
        'device',
        'level',
        'level_reported_at',
        'debit',
        'debit_reported_at',
        'pompa',
        'pompa_reported_at',
        'katup',
        'katup_reported_at',
    ];

    protected function casts(): array
    {
        return [
            'level' => 'float',
            'level_reported_at' => 'datetime',
            'debit' => 'float',
            'debit_reported_at' => 'datetime',
            'pompa' => 'boolean',
            'pompa_reported_at' => 'datetime',
            'katup' => 'boolean',
            'katup_reported_at' => 'datetime',
        ];
    }
}
