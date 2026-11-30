import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/mqtt_service.dart';
import '../services/theme_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/tank_view.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final mqttService = MqttService();
  final themeService = ThemeService();
  int _activeTab = 0;
  late DateTime _currentTime;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _currentTime = DateTime.now();
    mqttService.addListener(_onMqttUpdate);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _currentTime = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    mqttService.removeListener(_onMqttUpdate);
    super.dispose();
  }

  void _onMqttUpdate() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.x6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              const SizedBox(height: AppSpacing.x4),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >=
                      AppSpacing.dashboardWideBreakpoint) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            children: [
                              _HeroCard(),
                              const SizedBox(height: AppSpacing.x4),
                              _buildSegmentedControl(),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.x4),
                        Expanded(child: _buildTabContent(context)),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HeroCard(),
                      const SizedBox(height: AppSpacing.x4),
                      _buildSegmentedControl(),
                      const SizedBox(height: AppSpacing.x4),
                      _buildTabContent(context),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.x6),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final username = AuthService().username;

    return Row(
      children: [
        Builder(
          builder: (context) => IconButton(
            tooltip: 'Buka menu',
            onPressed: () => Scaffold.of(context).openDrawer(),
            icon: const Icon(Icons.menu_rounded),
          ),
        ),
        const SizedBox(width: AppSpacing.x2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Selamat datang, Admin',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                _dateTimeLabel(_currentTime),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.extension<AppThemeColors>()!.textSecondary,
                ),
              ),
            ],
          ),
        ),
        PopupMenuButton<ThemeMode>(
          tooltip: 'Pilih tema',
          initialValue: themeService.themeMode,
          onSelected: themeService.setThemeMode,
          icon: Icon(
            theme.brightness == Brightness.dark
                ? Icons.dark_mode_outlined
                : Icons.light_mode_outlined,
          ),
          itemBuilder: (context) => const [
            PopupMenuItem(value: ThemeMode.system, child: Text('Ikuti sistem')),
            PopupMenuItem(value: ThemeMode.light, child: Text('Terang')),
            PopupMenuItem(value: ThemeMode.dark, child: Text('Gelap')),
          ],
        ),
        const SizedBox(width: AppSpacing.x2),
        CircleAvatar(
          radius: AppSpacing.x4,
          backgroundColor: scheme.primary.withValues(alpha: 0.12),
          foregroundColor: scheme.primary,
          child: Text(
            username.isNotEmpty ? username.characters.first.toUpperCase() : 'A',
            style: theme.textTheme.titleMedium,
          ),
        ),
      ],
    );
  }

  String _dateTimeLabel(DateTime now) {
    final wib = now.toUtc().add(const Duration(hours: 7));
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final hour = wib.hour.toString().padLeft(2, '0');
    final minute = wib.minute.toString().padLeft(2, '0');
    return '${weekdays[wib.weekday - 1]}, ${wib.day} '
        '${months[wib.month - 1]} · $hour:$minute WIB';
  }

  Widget _buildSegmentedControl() {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SegmentedButton<int>(
        showSelectedIcon: false,
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(
              horizontal: AppSpacing.x4,
              vertical: AppSpacing.x2,
            ),
          ),
        ),
        segments: const [
          ButtonSegment(
            value: 0,
            icon: Icon(Icons.dashboard_outlined),
            label: Text('Overview'),
          ),
          ButtonSegment(
            value: 1,
            icon: Icon(Icons.show_chart_rounded),
            label: Text('Telemetri'),
          ),
          ButtonSegment(
            value: 2,
            icon: Icon(Icons.sensors_outlined),
            label: Text('Sensor'),
          ),
        ],
        selected: {_activeTab},
        onSelectionChanged: (selection) {
          setState(() => _activeTab = selection.first);
        },
      ),
    );
  }

  Widget _buildTabContent(BuildContext context) {
    return switch (_activeTab) {
      0 => _buildParameterSection(context),
      1 => _buildTelemetry(context),
      _ => _buildSensorInfo(context),
    };
  }

  Widget _buildParameterSection(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<AppThemeColors>()!;
    final logs = mqttService.historyLogs.reversed.toList();

    final parameters = [
      _Parameter(
        title: 'Level air',
        value: mqttService.hasData
            ? mqttService.waterLevel.toStringAsFixed(1)
            : '—',
        unit: '%',
        icon: Icons.water_drop_outlined,
        values: [for (final log in logs) log.waterLevel],
      ),
      _Parameter(
        title: 'Volume air',
        value: mqttService.hasData
            ? mqttService.waterVolume.toStringAsFixed(0)
            : '—',
        unit: 'L',
        icon: Icons.opacity_outlined,
        values: [
          for (final log in logs)
            log.waterLevel / 100 * mqttService.capacityLiters,
        ],
      ),
      _Parameter(
        title: 'Debit',
        value: mqttService.isD1Online && mqttService.hasFlowRate
            ? mqttService.flowRate.toStringAsFixed(1)
            : '—',
        unit: 'L/m',
        icon: Icons.waterfall_chart_outlined,
        values: const [],
      ),
      _Parameter(
        title: 'Status pompa',
        value: mqttService.pumpStatusLabel,
        icon: Icons.power_settings_new_rounded,
        valueColor: mqttService.reportedPumpStatus == true
            ? palette.success
            : null,
        values: [
          for (final log in logs)
            if (log.pumpStatus != null) log.pumpStatus! ? 1 : 0,
        ],
      ),
      _Parameter(
        title: 'Mode kontrol',
        value: mqttService.isAutoMode ? 'Otomatis' : 'Manual',
        icon: Icons.tune_rounded,
        valueColor: mqttService.isAutoMode ? palette.success : null,
        values: const [],
      ),
      _Parameter(
        title: 'Kapasitas tandon',
        value: mqttService.capacityLiters.toStringAsFixed(0),
        unit: 'L',
        icon: Icons.straighten_rounded,
        values: const [],
      ),
      _Parameter(
        title: 'Koneksi perangkat',
        value: mqttService.connectionStatus,
        icon: Icons.wifi_outlined,
        valueColor: mqttService.lastError != null
            ? palette.danger
            : mqttService.isConnected
            ? palette.success
            : palette.warning,
        values: const [],
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Parameter tandon', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.x3),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 440 ? 2 : 1;
            return GridView.builder(
              itemCount: parameters.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: AppSpacing.x4,
                mainAxisSpacing: AppSpacing.x4,
                mainAxisExtent: 164,
              ),
              itemBuilder: (context, index) =>
                  _ParameterCard(parameter: parameters[index]),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTelemetry(BuildContext context) {
    final theme = Theme.of(context);
    final logs = mqttService.historyLogs.reversed.toList();

    if (logs.isEmpty) {
      return _EmptyPanel(
        icon: Icons.show_chart_rounded,
        title: 'Belum ada data telemetri',
        message: 'Data terbaru akan muncul saat perangkat terhubung.',
      );
    }

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.x6),
            child: Text('Telemetri terbaru', style: theme.textTheme.titleLarge),
          ),
          for (final log in logs.reversed.take(12))
            ListTile(
              leading: Icon(
                Icons.circle,
                size: AppSpacing.x2,
                color: theme.colorScheme.primary,
              ),
              title: Text('Level ${log.waterLevel}%'),
              subtitle: Text(log.formattedTime),
              trailing: Text(
                log.pumpStatus == null
                    ? 'Status pompa —'
                    : log.pumpStatus!
                    ? 'Pompa nyala'
                    : 'Pompa mati',
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSensorInfo(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.x6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sensor IoT', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.x3),
            const _SensorItem(
              icon: Icons.water_outlined,
              text: 'Device 2 memakai ultrasonik untuk mengirim level air.',
            ),
            const _SensorItem(
              icon: Icons.electrical_services_outlined,
              text: 'Device 1 mengirim debit, status pompa, dan status katup.',
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<AppThemeColors>()!;
    final service = MqttService();
    final isAutomatic = service.isAutoMode;
    final isPumpOn = service.reportedPumpStatus == true;
    final warning = _warningFor(service);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.x6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'VOLUME TANDON',
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                Icon(
                  Icons.water_drop_outlined,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.x4),
            LayoutBuilder(
              builder: (context, constraints) {
                final showSideMetrics =
                    constraints.maxWidth >= AppSpacing.tankWidth + 180;
                final gauge = service.hasLevelReading
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Opacity(
                            opacity: service.isD2Online ? 1 : 0.35,
                            child: TankView(
                              waterLevel: service.waterLevel,
                              capacityLiters: service.capacityLiters,
                              isPumpOn: isPumpOn,
                            ),
                          ),
                          if (service.isD2Offline) ...[
                            const SizedBox(height: AppSpacing.x2),
                            Text(
                              'Data lama · terakhir diperbarui '
                              '${service.d2LastUpdatedLabel}',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.warning,
                              ),
                            ),
                          ],
                        ],
                      )
                    : service.isConnecting
                    ? const _GaugeSkeleton()
                    : _EmptyPanel(
                        compact: true,
                        icon: Icons.sensors_off_outlined,
                        title: service.isD2Offline
                            ? 'Perangkat offline'
                            : 'Data belum tersedia',
                        message: 'Data level belum tersedia.',
                      );
                final metrics = _KeyMetrics(
                  flowRate: service.isD1Online && service.hasFlowRate
                      ? service.flowRate.toStringAsFixed(1)
                      : '—',
                  pumpStatus: service.pumpStatusLabel,
                  valveStatus: service.valveStatusLabel,
                  pumpOn: service.reportedPumpStatus == true,
                  valveOpen: service.valveOpen,
                );

                if (showSideMetrics) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: Center(child: gauge)),
                      const SizedBox(width: AppSpacing.x4),
                      Expanded(child: metrics),
                    ],
                  );
                }

                return Column(
                  children: [
                    Center(child: gauge),
                    const SizedBox(height: AppSpacing.x4),
                    metrics,
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.x4),
            Divider(color: palette.border),
            const SizedBox(height: AppSpacing.x2),
            Wrap(
              spacing: AppSpacing.x4,
              runSpacing: AppSpacing.x2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _StatusLabel(
                  color: isAutomatic ? palette.success : palette.textSecondary,
                  text: 'Mode otomatis: ${isAutomatic ? 'aktif' : 'nonaktif'}',
                ),
                Text(
                  'D1: ${service.d1LastUpdatedLabel} · '
                  'D2: ${service.d2LastUpdatedLabel}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
            if (warning != null) ...[
              const SizedBox(height: AppSpacing.x3),
              _WarningBanner(
                message: warning,
                isError: service.lastError != null,
                onRetry: _retryDashboardConnection,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String? _warningFor(MqttService service) {
  if (service.isD1Offline && service.isD2Offline) {
    return 'Perangkat offline. Data terakhir tidak lagi segar.';
  }
  if (service.lastError != null) return service.lastError;
  if (service.isD1Offline) {
    return 'Device 1 offline. Status pompa dan katup tidak diketahui.';
  }
  if (service.isD2Offline) return null;
  if (service.hasData && service.waterLevel <= service.minThreshold) {
    return 'Level air rendah, periksa kondisi tandon.';
  }
  return null;
}

Future<void> _retryDashboardConnection() async {
  final service = MqttService();
  await Future.wait([service.loadLatestFromServer(), service.connectMqtt()]);
}

class _KeyMetrics extends StatelessWidget {
  const _KeyMetrics({
    required this.flowRate,
    required this.pumpStatus,
    required this.valveStatus,
    required this.pumpOn,
    required this.valveOpen,
  });

  final String flowRate;
  final String pumpStatus;
  final String valveStatus;
  final bool pumpOn;
  final bool? valveOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<AppThemeColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _KeyMetric(
          label: 'Debit',
          value: '$flowRate L/m',
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: AppSpacing.x4),
        _KeyMetric(
          label: 'Status pompa',
          value: pumpStatus,
          color: pumpOn ? palette.success : palette.textSecondary,
          showDot: pumpStatus != 'TIDAK DIKETAHUI',
        ),
        const SizedBox(height: AppSpacing.x4),
        _KeyMetric(
          label: 'Status katup',
          value: valveStatus,
          color: valveOpen == true ? palette.success : palette.textSecondary,
          showDot: valveOpen != null,
        ),
      ],
    );
  }
}

class _KeyMetric extends StatelessWidget {
  const _KeyMetric({
    required this.label,
    required this.value,
    required this.color,
    this.showDot = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.extension<AppThemeColors>()!.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.x1),
        Row(
          mainAxisSize: MainAxisSize.max,
          children: [
            if (showDot) ...[
              Container(
                width: AppSpacing.x2,
                height: AppSpacing.x2,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: AppSpacing.x2),
            ],
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(
                  value,
                  key: ValueKey(value),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(color: color),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Parameter {
  const _Parameter({
    required this.title,
    required this.value,
    required this.icon,
    required this.values,
    this.unit,
    this.valueColor,
  });

  final String title;
  final String value;
  final String? unit;
  final IconData icon;
  final List<num> values;
  final Color? valueColor;
}

class _ParameterCard extends StatelessWidget {
  const _ParameterCard({required this.parameter});

  final _Parameter parameter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<AppThemeColors>()!;
    final valueColor = parameter.valueColor ?? scheme.onSurface;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: AppSpacing.x8,
                  height: AppSpacing.x8,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(parameter.icon, color: scheme.primary),
                ),
                const Spacer(),
                SizedBox(
                  width: 76,
                  height: AppSpacing.x6,
                  child: CustomPaint(
                    painter: _SparklinePainter(
                      values: parameter.values,
                      lineColor: scheme.primary,
                      emptyColor: palette.border,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              parameter.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.x1),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      parameter.value,
                      key: ValueKey(parameter.value),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: valueColor,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                if (parameter.unit != null) ...[
                  const SizedBox(width: AppSpacing.x1),
                  Text(
                    parameter.unit!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.values,
    required this.lineColor,
    required this.emptyColor,
  });

  final List<num> values;
  final Color lineColor;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = values.isEmpty ? emptyColor : lineColor
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    if (values.length < 2) {
      canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        paint,
      );
      return;
    }

    final numericValues = values.map((value) => value.toDouble()).toList();
    final minValue = numericValues.reduce(math.min);
    final maxValue = numericValues.reduce(math.max);
    final span = math.max(maxValue - minValue, 1);
    final path = Path();

    for (var index = 0; index < numericValues.length; index++) {
      final x = size.width * index / (numericValues.length - 1);
      final y =
          size.height -
          ((numericValues[index] - minValue) / span * size.height * 0.8) -
          size.height * 0.1;
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.emptyColor != emptyColor;
}

class _GaugeSkeleton extends StatelessWidget {
  const _GaugeSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).extension<AppThemeColors>()!.surfaceAlt;
    return Container(
      width: AppSpacing.tankWidth,
      height: AppSpacing.tankHeight,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSpacing.panelRadius),
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<AppThemeColors>()!;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.x2 : AppSpacing.x6,
        vertical: compact ? AppSpacing.x6 : AppSpacing.x8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: compact ? AppSpacing.largeIconSize : AppSpacing.x8,
            color: palette.textSecondary,
          ),
          const SizedBox(height: AppSpacing.x3),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.x1),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({
    required this.message,
    required this.isError,
    required this.onRetry,
  });

  final String message;
  final bool isError;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<AppThemeColors>()!;
    final color = isError ? palette.danger : palette.warning;

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.x3,
        AppSpacing.x2,
        AppSpacing.x2,
        AppSpacing.x2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: color, size: AppSpacing.x6),
          const SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: AppSpacing.x2,
          height: AppSpacing.x2,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.x2),
        Text(
          text,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _SensorItem extends StatelessWidget {
  const _SensorItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.x3),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
