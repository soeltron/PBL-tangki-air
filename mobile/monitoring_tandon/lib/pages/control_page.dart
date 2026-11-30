import 'dart:async';

import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/mqtt_service.dart';
import '../services/theme_service.dart';
import '../theme/app_colors.dart';
import '../widgets/manual_pump_toggle.dart';

class ControlPage extends StatefulWidget {
  const ControlPage({super.key});

  @override
  State<ControlPage> createState() => _ControlPageState();
}

class _ControlPageState extends State<ControlPage> {
  final mqttService = MqttService();
  final authService = AuthService();
  final themeService = ThemeService();
  bool _settingsLoaded = false;
  bool _isSavingAutomaticPump = false;
  bool _isWaitingForDevice = false;
  bool _pumpOnAtCommand = false;
  String? _commandMessage;
  Timer? _commandTimer;
  Timer? _freshnessTimer;

  @override
  void initState() {
    super.initState();
    mqttService.addListener(_onUpdate);
    themeService.addListener(_onUpdate);
    _freshnessTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() {});
    });
    _loadSettings();
  }

  @override
  void dispose() {
    mqttService.removeListener(_onUpdate);
    themeService.removeListener(_onUpdate);
    _commandTimer?.cancel();
    _freshnessTimer?.cancel();
    super.dispose();
  }

  void _onUpdate() {
    if (!mounted) return;
    if (_isWaitingForDevice &&
        mqttService.hasPumpStatus &&
        mqttService.isPumpOn != _pumpOnAtCommand) {
      _commandTimer?.cancel();
      _isWaitingForDevice = false;
      _commandMessage = null;
    } else if (_commandMessage == 'Perangkat belum merespons' &&
        mqttService.hasPumpStatus &&
        mqttService.isPumpOn != _pumpOnAtCommand) {
      _commandMessage = null;
    }
    setState(() {});
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await ApiService.getSettings();
      if (!mounted) return;
      mqttService.applyServerSettings(settings);
      setState(() => _settingsLoaded = true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiService.pumpCommandErrorMessage(error))),
      );
    }
  }

  Future<void> _setAutomaticPump(bool value) async {
    setState(() => _isSavingAutomaticPump = true);
    try {
      final settings = await ApiService.updateSettings({
        'automatic_pump': value,
      });
      if (!mounted) return;
      mqttService.applyServerSettings(settings);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mode otomatis berhasil diperbarui.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiService.pumpCommandErrorMessage(error))),
      );
    } finally {
      if (mounted) setState(() => _isSavingAutomaticPump = false);
    }
  }

  Future<void> _sendPumpCommand() async {
    _pumpOnAtCommand = mqttService.isPumpOn;
    setState(() {
      _isWaitingForDevice = true;
      _commandMessage = null;
    });
    _commandTimer?.cancel();
    _commandTimer = Timer(const Duration(seconds: 10), () {
      if (!mounted || !_isWaitingForDevice) return;
      setState(() {
        _isWaitingForDevice = false;
        _commandMessage = 'Perangkat belum merespons';
      });
    });

    try {
      await ApiService.sendPumpCommand(_pumpOnAtCommand ? 'off' : 'on');
    } catch (error) {
      if (!mounted) return;
      _commandTimer?.cancel();
      final message = ApiService.pumpCommandErrorMessage(error);
      setState(() {
        _isWaitingForDevice = false;
        _commandMessage = message;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<AppThemeColors>()!;
    final isAuto = mqttService.isAutoMode;
    final pumpOn = mqttService.isPumpOn;
    final isAdmin = authService.isAdmin;
    final accent = scheme.primary;
    final textPrimary = scheme.onSurface;
    final textSecondary = palette.textSecondary;
    final card = scheme.surface;
    final border = palette.border;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Icon(Icons.autorenew_rounded, color: accent, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kontrol Pompa Otomatis',
                      style: TextStyle(
                        color: textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pompa hidup pada level ${mqttService.minThreshold.toStringAsFixed(0)}% '
                      'dan mati pada ${mqttService.maxThreshold.toStringAsFixed(0)}%.',
                      style: TextStyle(color: textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (_isSavingAutomaticPump)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Switch(
                  value: isAuto,
                  activeThumbColor: accent,
                  onChanged: _settingsLoaded ? _setAutomaticPump : null,
                ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kontrol manual',
                style: TextStyle(
                  color: textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 6),
              ManualPumpToggle(
                isPumpOn: pumpOn,
                isSettingsLoaded: _settingsLoaded,
                isAutomatic: isAuto,
                isAdmin: isAdmin,
                isDeviceOnline: mqttService.canControlManualPump,
                deviceUnavailableReason:
                    mqttService.manualPumpUnavailableReason,
                isWaiting: _isWaitingForDevice,
                onPressed: _sendPumpCommand,
              ),
              if (_commandMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _commandMessage!,
                  style: TextStyle(
                    color:
                        _commandMessage ==
                            'Perintah terkirim, menunggu perangkat'
                        ? palette.success
                        : palette.danger,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Text(
                'STATUS POMPA',
                style: TextStyle(
                  color: textSecondary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 14),
              Icon(
                mqttService.reportedPumpStatus == true
                    ? Icons.water_drop_rounded
                    : Icons.power_settings_new_rounded,
                size: 56,
                color: mqttService.reportedPumpStatus == true
                    ? palette.success
                    : textSecondary,
              ),
              const SizedBox(height: 10),
              Text(
                mqttService.pumpStatusLabel,
                style: TextStyle(
                  color: mqttService.reportedPumpStatus == true
                      ? palette.success
                      : textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Status katup: ${mqttService.valveStatusLabel}',
                style: TextStyle(color: textSecondary),
              ),
              const SizedBox(height: 6),
              Text(
                mqttService.hasFreshLevel
                    ? 'Level air: ${mqttService.waterLevel.toStringAsFixed(1)}%'
                    : 'Level air: TIDAK DIKETAHUI',
                style: TextStyle(color: textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
