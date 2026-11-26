import 'package:flutter/material.dart';

import 'pages/home_shell.dart';
import 'pages/login_page.dart';
import 'services/auth_service.dart';
import 'services/config.dart';
import 'services/mqtt_service.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  await ThemeService().load();
  if (AppConfig.hasServerHost) {
    await MqttService().loadTankSettings();
    await AuthService().init();
  }
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final authService = AuthService();
  final themeService = ThemeService();

  @override
  void initState() {
    super.initState();
    authService.addListener(_onStateChange);
    themeService.addListener(_onStateChange);
  }

  @override
  void dispose() {
    authService.removeListener(_onStateChange);
    themeService.removeListener(_onStateChange);
    super.dispose();
  }

  void _onStateChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monitoring Tandon IoT',
      debugShowCheckedModeBanner: false,
      themeMode: themeService.themeMode,

      theme: AppTheme.light,
      darkTheme: AppTheme.dark,

      home: !AppConfig.hasServerHost
          ? const _ServerAddressRequiredPage()
          : authService.isLoggedIn
          ? const HomeShell()
          : const LoginPage(),
    );
  }
}

class _ServerAddressRequiredPage extends StatelessWidget {
  const _ServerAddressRequiredPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Isi alamat server pada SERVER_HOST di dart_defines.json, '
            'lalu jalankan ulang aplikasi.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
