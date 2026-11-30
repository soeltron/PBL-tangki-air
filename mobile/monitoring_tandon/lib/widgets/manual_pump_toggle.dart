import 'package:flutter/material.dart';

class ManualPumpToggle extends StatelessWidget {
  const ManualPumpToggle({
    required this.isPumpOn,
    required this.isSettingsLoaded,
    required this.isAutomatic,
    required this.isAdmin,
    required this.isDeviceOnline,
    required this.isWaiting,
    required this.onPressed,
    this.deviceUnavailableReason,
    super.key,
  });

  final bool isPumpOn;
  final bool isSettingsLoaded;
  final bool isAutomatic;
  final bool isAdmin;
  final bool isDeviceOnline;
  final bool isWaiting;
  final VoidCallback onPressed;
  final String? deviceUnavailableReason;

  String get disabledReason {
    if (!isAdmin) {
      return 'Kontrol manual hanya tersedia untuk admin.';
    }
    if (!isSettingsLoaded) {
      return 'Mode otomatis belum diverifikasi dari server.';
    }
    if (isAutomatic) {
      return 'Matikan mode otomatis untuk menggunakan kontrol manual.';
    }
    if (!isDeviceOnline) {
      return deviceUnavailableReason ??
          'Data pompa tidak tersedia atau perangkat offline.';
    }
    return 'Status mengikuti laporan perangkat.';
  }

  @override
  Widget build(BuildContext context) {
    final canSend =
        isAdmin &&
        isSettingsLoaded &&
        !isAutomatic &&
        isDeviceOnline &&
        !isWaiting;
    final turnPumpOff = isPumpOn;
    final color = turnPumpOff ? Colors.red : Colors.green;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: canSend ? onPressed : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              disabledBackgroundColor: color.withValues(alpha: 0.35),
              disabledForegroundColor: Colors.white70,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: isWaiting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    turnPumpOff
                        ? Icons.power_settings_new_rounded
                        : Icons.water_drop_rounded,
                  ),
            label: Text(
              isWaiting
                  ? 'Menunggu perangkat...'
                  : turnPumpOff
                  ? 'Matikan pompa'
                  : 'Nyalakan pompa',
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isWaiting
              ? 'Menunggu status pompa terbaru dari perangkat.'
              : disabledReason,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
