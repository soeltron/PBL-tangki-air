import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _handleLogin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final success = await AuthService().login(
      _usernameController.text,
      _passwordController.text,
    );
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      if (!success) {
        _errorMessage =
            AuthService().error ?? 'Username/email atau password salah';
      }
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= AppSpacing.wideBreakpoint) {
              return _buildWideLayout(context, constraints);
            }
            return _buildMobileLayout(context, constraints);
          },
        ),
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context, BoxConstraints constraints) {
    final height = math.max(
      constraints.maxHeight * 0.4,
      AppSpacing.tankHeight + AppSpacing.x8,
    );

    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(
            height: height,
            width: double.infinity,
            child: _BrandPanel(
              mobile: true,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _BrandMark(size: AppSpacing.logoSize + AppSpacing.x4),
                  const SizedBox(height: AppSpacing.x3),
                  Text(
                    'SIKAD',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(color: Colors.white, fontSize: 28),
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    'Monitoring Tandon Air',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: Colors.white.withValues(alpha: 0.84)),
                  ),
                ],
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -AppSpacing.x6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x6),
              child: _buildForm(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWideLayout(BuildContext context, BoxConstraints constraints) {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: SizedBox(
            height: constraints.maxHeight,
            child: _BrandPanel(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x8 * 2,
                  vertical: AppSpacing.x8,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _BrandMark(size: 76),
                        const SizedBox(height: AppSpacing.x6),
                        Text(
                          'SIKAD',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(color: Colors.white, fontSize: 42),
                        ),
                        const SizedBox(height: AppSpacing.x2),
                        Text(
                          'Monitoring Tandon Air',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.86),
                                fontWeight: FontWeight.w400,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.x8),
                        const _FeaturePoint(
                          icon: Icons.water_drop_outlined,
                          title: 'Pantau level air',
                          description: 'Lihat volume tandon secara langsung.',
                        ),
                        const SizedBox(height: AppSpacing.x4),
                        const _FeaturePoint(
                          icon: Icons.power_settings_new_rounded,
                          title: 'Kontrol pompa',
                          description: 'Kelola perangkat dengan lebih mudah.',
                        ),
                        const SizedBox(height: AppSpacing.x4),
                        const _FeaturePoint(
                          icon: Icons.history_rounded,
                          title: 'Riwayat',
                          description: 'Tinjau perubahan data dan pengisian.',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 6,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.x8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.loginMaxWidth,
                ),
                child: _buildForm(context),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<AppThemeColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Masuk', style: theme.textTheme.displaySmall),
        const SizedBox(height: AppSpacing.x1),
        Text(
          'Gunakan akun terdaftar untuk melanjutkan.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: palette.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.x6),
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.x3),
            decoration: BoxDecoration(
              color: palette.danger.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
            ),
            child: Text(
              _errorMessage!,
              key: const Key('login-error'),
              style: theme.textTheme.bodySmall?.copyWith(color: palette.danger),
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
        ],
        TextField(
          key: const Key('login-username'),
          controller: _usernameController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Email atau username',
            hintText: 'nama@contoh.com',
          ),
        ),
        const SizedBox(height: AppSpacing.x4),
        TextField(
          key: const Key('login-password'),
          controller: _passwordController,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (!_isLoading) _handleLogin();
          },
          decoration: InputDecoration(
            labelText: 'Kata sandi',
            hintText: 'Masukkan kata sandi',
            suffixIcon: IconButton(
              tooltip: _obscurePassword
                  ? 'Tampilkan kata sandi'
                  : 'Sembunyikan kata sandi',
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.x6),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            key: const Key('login-submit'),
            onPressed: _isLoading ? null : _handleLogin,
            child: _isLoading
                ? const SizedBox(
                    width: AppSpacing.x6,
                    height: AppSpacing.x6,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Masuk'),
          ),
        ),
      ],
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({required this.child, this.mobile = false});

  final Widget child;
  final bool mobile;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    return ClipPath(
      clipper: mobile ? _BrandWaveClipper() : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isLight
                    ? [AppColors.lightBrandStart, AppColors.lightBrandEnd]
                    : [AppColors.darkBrandStart, AppColors.darkBrandEnd],
              ),
            ),
          ),
          CustomPaint(painter: _BrandWavePainter()),
          child,
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.38)),
      ),
      child: const Icon(
        Icons.water_drop_rounded,
        size: AppSpacing.largeIconSize + AppSpacing.x2,
        color: Colors.white,
      ),
    );
  }
}

class _FeaturePoint extends StatelessWidget {
  const _FeaturePoint({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, color: Colors.white, size: AppSpacing.largeIconSize),
        const SizedBox(width: AppSpacing.x4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: style.titleMedium?.copyWith(color: Colors.white),
              ),
              Text(
                description,
                style: style.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BrandWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(0, size.height - 28)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height + 24,
        size.width,
        size.height - 20,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant _BrandWaveClipper oldClipper) => false;
}

class _BrandWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final wavePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    final wavePath = Path()
      ..moveTo(0, size.height * 0.77)
      ..cubicTo(
        size.width * 0.24,
        size.height * 0.68,
        size.width * 0.62,
        size.height * 0.9,
        size.width,
        size.height * 0.73,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(wavePath, wavePaint);

    final accentPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;
    final accentPath = Path()
      ..moveTo(0, size.height * 0.86)
      ..cubicTo(
        size.width * 0.35,
        size.height * 0.78,
        size.width * 0.7,
        size.height * 0.97,
        size.width,
        size.height * 0.83,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(accentPath, accentPaint);
  }

  @override
  bool shouldRepaint(covariant _BrandWavePainter oldDelegate) => false;
}
