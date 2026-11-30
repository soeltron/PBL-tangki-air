<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('sensor_data', function (Blueprint $table) {
            $table->dropColumn('suhu');
        });

        Schema::table('sensor_data', function (Blueprint $table) {
            $table->boolean('katup')->nullable();
            $table->timestamp('level_reported_at')->nullable();
            $table->timestamp('debit_reported_at')->nullable();
            $table->timestamp('pompa_reported_at')->nullable();
            $table->timestamp('katup_reported_at')->nullable();
        });

        Schema::table('settings', function (Blueprint $table) {
            $table->dropColumn('batas_suhu');
        });

        Schema::table('water_fillings', function (Blueprint $table) {
            $table->dropColumn(['start_suhu', 'end_suhu']);
        });

        Schema::table('sensor_hourly_stats', function (Blueprint $table) {
            $table->dropColumn(['avg_suhu', 'min_suhu', 'max_suhu']);
        });

        Schema::table('sensor_hourly_stats', function (Blueprint $table) {
            $table->unsignedInteger('level_samples')->default(0);
            $table->unsignedInteger('debit_samples')->default(0);
        });

        DB::table('sensor_hourly_stats')
            ->whereNotNull('avg_level')
            ->update(['level_samples' => DB::raw('samples')]);
        DB::table('sensor_hourly_stats')
            ->whereNotNull('avg_debit')
            ->update(['debit_samples' => DB::raw('samples')]);
    }

    public function down(): void
    {
        Schema::table('sensor_hourly_stats', function (Blueprint $table) {
            $table->dropColumn(['level_samples', 'debit_samples']);
            $table->double('avg_suhu')->nullable();
            $table->double('min_suhu')->nullable();
            $table->double('max_suhu')->nullable();
        });

        Schema::table('water_fillings', function (Blueprint $table) {
            $table->float('start_suhu')->nullable();
            $table->float('end_suhu')->nullable();
        });

        Schema::table('settings', function (Blueprint $table) {
            $table->float('batas_suhu')->default(30);
        });

        Schema::table('sensor_data', function (Blueprint $table) {
            $table->dropColumn([
                'katup',
                'level_reported_at',
                'debit_reported_at',
                'pompa_reported_at',
                'katup_reported_at',
            ]);
            $table->float('suhu')->nullable();
        });
    }
};
