import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class TankView extends StatefulWidget {
  final double waterLevel; // 0.0 to 100.0
  final double capacityLiters;
  final bool isPumpOn;

  const TankView({
    super.key,
    required this.waterLevel,
    required this.capacityLiters,
    required this.isPumpOn,
  });

  @override
  State<TankView> createState() => _TankViewState();
}

class _TankViewState extends State<TankView>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<AppThemeColors>()!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: widget.waterLevel),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (context, waterLevel, _) {
            final currentVolume = waterLevel / 100 * widget.capacityLiters;

            return Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: AppSpacing.tankWidth,
                  height: AppSpacing.tankHeight,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.panelRadius),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.55),
                      width: 2,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      AppSpacing.panelRadius - AppSpacing.x1,
                    ),
                    child: AnimatedBuilder(
                      animation: _waveController,
                      builder: (context, _) => CustomPaint(
                        painter: WaterTankPainter(
                          waterLevel: waterLevel,
                          waveValue: _waveController.value,
                          isPumpOn: widget.isPumpOn,
                          accent: scheme.primary,
                          highlight: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: AppSpacing.x3,
                  top: AppSpacing.x6,
                  bottom: AppSpacing.x6,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _scaleText(context, '100%'),
                      _scaleText(context, '75%'),
                      _scaleText(context, '50%'),
                      _scaleText(context, '25%'),
                      _scaleText(context, '0%'),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x4,
                        vertical: AppSpacing.x2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.panelRadius,
                        ),
                        border: Border.all(
                          color: palette.border.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${waterLevel.toStringAsFixed(1)}%',
                            style: theme.textTheme.displaySmall?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                          Text(
                            '${currentVolume.toStringAsFixed(0)} / ${widget.capacityLiters.toStringAsFixed(0)} L',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.isPumpOn) ...[
                      const SizedBox(height: AppSpacing.x2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.x3,
                          vertical: AppSpacing.x1,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.panelRadius,
                          ),
                        ),
                        child: Text(
                          'Pompa aktif',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.success,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _scaleText(BuildContext context, String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: Theme.of(context).extension<AppThemeColors>()!.textSecondary,
      ),
    );
  }
}

class WaterTankPainter extends CustomPainter {
  final double waterLevel;
  final double waveValue;
  final bool isPumpOn;
  final Color accent;
  final Color highlight;

  WaterTankPainter({
    required this.waterLevel,
    required this.waveValue,
    required this.isPumpOn,
    required this.accent,
    required this.highlight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double height = size.height;
    final double width = size.width;

    final double fillPercentage = (waterLevel.clamp(0.0, 100.0)) / 100.0;
    final double waterHeight = height * fillPercentage;
    final double baseLevel = height - waterHeight;

    final waterPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          highlight.withValues(alpha: 0.72),
          accent.withValues(alpha: 0.88),
          accent,
        ],
      ).createShader(Rect.fromLTWH(0, baseLevel, width, waterHeight));

    final backWavePaint = Paint()..color = highlight.withValues(alpha: 0.42);

    final Path backPath = Path();
    backPath.moveTo(0, height);
    for (double x = 0; x <= width; x += 1) {
      final double y =
          baseLevel + sin((x / width * 2 * pi) + (waveValue * 2 * pi) + pi) * 6;
      backPath.lineTo(x, y);
    }
    backPath.lineTo(width, height);
    backPath.close();
    canvas.drawPath(backPath, backWavePaint);

    final Path frontPath = Path();
    frontPath.moveTo(0, height);
    for (double x = 0; x <= width; x += 1) {
      final double y =
          baseLevel + sin((x / width * 2 * pi) - (waveValue * 2 * pi)) * 7;
      frontPath.lineTo(x, y);
    }
    frontPath.lineTo(width, height);
    frontPath.close();
    canvas.drawPath(frontPath, waterPaint);

    final surfacePaint = Paint()
      ..color = highlight.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(frontPath, surfacePaint);

    if (isPumpOn && fillPercentage < 0.98) {
      final dropPaint = Paint()..color = accent;
      for (int i = 0; i < 5; i++) {
        final double dropX = (width / 2) + (i * 12 - 24);
        final double dropY = ((waveValue * 3 + i * 0.2) % 1.0) * baseLevel;
        if (dropY < baseLevel) {
          canvas.drawCircle(Offset(dropX, dropY), 3.5, dropPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant WaterTankPainter oldDelegate) {
    return oldDelegate.waterLevel != waterLevel ||
        oldDelegate.waveValue != waveValue ||
        oldDelegate.isPumpOn != isPumpOn ||
        oldDelegate.accent != accent ||
        oldDelegate.highlight != highlight;
  }
}
