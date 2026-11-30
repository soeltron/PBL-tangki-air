import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:monitoring_tandon/pages/control_page.dart';
import 'package:monitoring_tandon/pages/dashboard_page.dart';
import 'package:monitoring_tandon/pages/login_page.dart';
import 'package:monitoring_tandon/services/config.dart';
import 'package:monitoring_tandon/services/mqtt_service.dart';
import 'package:monitoring_tandon/services/theme_service.dart';
import 'package:monitoring_tandon/theme/app_theme.dart';
import 'package:monitoring_tandon/widgets/manual_pump_toggle.dart';
import 'package:monitoring_tandon/widgets/tank_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MqttService().applyLatestResponse({
      'd1': {'received_age_ms': 0},
      'd2': {'received_age_ms': 0, 'level': null},
    });
  });

  group('TankView', () {
    Widget buildTank(double level) {
      return MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: TankView(
            waterLevel: level,
            capacityLiters: 1000,
            isPumpOn: false,
          ),
        ),
      );
    }

    testWidgets('animates the displayed and painted level after an update', (
      tester,
    ) async {
      await tester.pumpWidget(buildTank(20));
      expect(find.text('20.0%'), findsOneWidget);

      await tester.pumpWidget(buildTank(80));
      await tester.pump(const Duration(milliseconds: 250));

      final midAnimationPainter =
          tester
                  .widget<CustomPaint>(
                    find
                        .descendant(
                          of: find.byType(TankView),
                          matching: find.byType(CustomPaint),
                        )
                        .first,
                  )
                  .painter!
              as WaterTankPainter;
      expect(midAnimationPainter.waterLevel, greaterThan(20));
      expect(midAnimationPainter.waterLevel, lessThan(80));
      expect(find.text('80.0%'), findsNothing);

      await tester.pump(const Duration(milliseconds: 300));

      final updatedPainter =
          tester
                  .widget<CustomPaint>(
                    find
                        .descendant(
                          of: find.byType(TankView),
                          matching: find.byType(CustomPaint),
                        )
                        .first,
                  )
                  .painter!
              as WaterTankPainter;
      expect(find.text('80.0%'), findsOneWidget);
      expect(updatedPainter.waterLevel, 80);
    });

    test('repaints when the water level changes', () {
      final oldPainter = WaterTankPainter(
        waterLevel: 20,
        waveValue: 0,
        isPumpOn: false,
        accent: Colors.blue,
        highlight: Colors.white,
      );
      final newPainter = WaterTankPainter(
        waterLevel: 80,
        waveValue: 0,
        isPumpOn: false,
        accent: Colors.blue,
        highlight: Colors.white,
      );

      expect(newPainter.shouldRepaint(oldPainter), isTrue);
    });
  });

  group('AppConfig API URLs', () {
    test('uses HTTP and the API port for localhost and IP addresses', () {
      expect(
        AppConfig.apiUri(host: 'localhost').toString(),
        'http://localhost:8000/api',
      );
      expect(
        AppConfig.apiUri(host: '192.168.1.25').toString(),
        'http://192.168.1.25:8000/api',
      );
    });

    test('uses HTTPS without an explicit port for domain hosts', () {
      expect(
        AppConfig.apiUri(host: 'api.example.com').toString(),
        'https://api.example.com/api',
      );
    });
  });

  group('AppConfig MQTT URLs', () {
    test(
      'uses the HTTP host port and one /mqtt path for web on localhost/IP',
      () {
        expect(
          AppConfig.mqttUri(isWeb: true, host: 'localhost').toString(),
          'ws://localhost:8000/mqtt',
        );
        expect(
          AppConfig.mqttUri(isWeb: true, host: '192.168.1.25').toString(),
          'ws://192.168.1.25:8000/mqtt',
        );
        expect(AppConfig.mqttPort(isWeb: true, host: 'localhost'), 8000);
        expect(AppConfig.mqttPort(isWeb: true, host: '192.168.1.25'), 8000);
      },
    );

    test('uses secure WebSocket on port 443 for web domain hosts', () {
      expect(
        AppConfig.mqttUri(isWeb: true, host: 'broker.example.com').toString(),
        'wss://broker.example.com:443/mqtt',
      );
      expect(AppConfig.mqttPort(isWeb: true, host: 'broker.example.com'), 443);
    });

    test('uses native MQTT TCP on port 1883 for localhost, IP, and domain', () {
      for (final host in ['localhost', '192.168.1.25', 'broker.example.com']) {
        expect(
          AppConfig.mqttUri(isWeb: false, host: host).toString(),
          'mqtt://$host:1883',
        );
        expect(AppConfig.mqttPort(isWeb: false, host: host), 1883);
      }
    });
  });

  group('Manual pump toggle', () {
    Widget buildToggle({
      bool pumpOn = false,
      bool settingsLoaded = true,
      bool automatic = false,
      bool admin = true,
      bool deviceOnline = true,
      bool waiting = false,
      String? deviceUnavailableReason,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: ManualPumpToggle(
            isPumpOn: pumpOn,
            isSettingsLoaded: settingsLoaded,
            isAutomatic: automatic,
            isAdmin: admin,
            isDeviceOnline: deviceOnline,
            isWaiting: waiting,
            deviceUnavailableReason: deviceUnavailableReason,
            onPressed: () {},
          ),
        ),
      );
    }

    testWidgets('label follows the reported pump status', (tester) async {
      await tester.pumpWidget(buildToggle());
      expect(find.text('Nyalakan pompa'), findsOneWidget);

      await tester.pumpWidget(buildToggle(pumpOn: true));
      expect(find.text('Matikan pompa'), findsOneWidget);
    });

    testWidgets('button is disabled while automatic mode is active', (
      tester,
    ) async {
      await tester.pumpWidget(buildToggle(automatic: true));

      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );
      expect(
        find.text('Matikan mode otomatis untuk menggunakan kontrol manual.'),
        findsOneWidget,
      );
    });

    testWidgets('button is disabled and shows progress while waiting', (
      tester,
    ) async {
      await tester.pumpWidget(buildToggle(waiting: true));

      expect(find.text('Menunggu perangkat...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );
    });

    testWidgets(
      'button is disabled when the device is offline or user is not admin',
      (tester) async {
        await tester.pumpWidget(buildToggle(deviceOnline: false));
        expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          isNull,
        );

        await tester.pumpWidget(buildToggle(admin: false));
        expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          isNull,
        );
      },
    );

    testWidgets('shows the specific reason when a device is offline', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildToggle(
          deviceOnline: false,
          deviceUnavailableReason:
              'Level tidak tersedia, pompa dimatikan perangkat.',
        ),
      );

      expect(
        find.text('Level tidak tersedia, pompa dimatikan perangkat.'),
        findsOneWidget,
      );
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );
    });
  });

  testWidgets('theme can switch between light and dark', (tester) async {
    final themeService = ThemeService();

    await themeService.setThemeMode(ThemeMode.light);
    await tester.pumpWidget(
      AnimatedBuilder(
        animation: themeService,
        builder: (context, _) => MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeService.themeMode,
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  Text(Theme.of(context).brightness.name),
                  ElevatedButton(
                    onPressed: () => themeService.setThemeMode(ThemeMode.dark),
                    child: const Text('Ganti tema'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('light'), findsOneWidget);

    await tester.tap(find.text('Ganti tema'));
    await tester.pumpAndSettle();

    expect(find.text('dark'), findsOneWidget);

    await themeService.setThemeMode(ThemeMode.system);
    expect(themeService.themeMode, ThemeMode.system);
    expect(
      (await SharedPreferences.getInstance()).getString('themeMode'),
      'system',
    );
  });

  testWidgets('login shows an inline error when authentication fails', (
    tester,
  ) async {
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            home: const LoginPage(),
          ),
        );
        await tester.enterText(
          find.byType(TextField).first,
          'admin@example.com',
        );
        await tester.enterText(find.byType(TextField).last, 'password');
        await tester.tap(find.byKey(const Key('login-submit')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('login-error')), findsOneWidget);
      },
      () => MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'Kredensial tidak valid'}),
          401,
        ),
      ),
    );
  });

  testWidgets('login adapts its composition to mobile and wide layouts', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [const Size(390, 844), const Size(1280, 900)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          home: const LoginPage(),
        ),
      );
      await tester.pump();

      expect(find.text('SIKAD'), findsOneWidget);
      expect(find.byKey(const Key('login-submit')), findsOneWidget);
      expect(find.byKey(const Key('login-username')), findsOneWidget);
      expect(find.byKey(const Key('login-password')), findsOneWidget);
      if (size.width >= 900) {
        expect(find.text('Pantau level air'), findsOneWidget);
        expect(find.text('Kontrol pompa'), findsOneWidget);
        expect(find.text('Riwayat'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('dashboard builds and explains when telemetry is absent', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [const Size(390, 844), const Size(1280, 900)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          home: const DashboardPage(),
        ),
      );
      await tester.pump();

      expect(find.text('Selamat datang, Admin'), findsOneWidget);
      expect(find.text('Data belum tersedia'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  group('dashboard device freshness', () {
    final service = MqttService();

    Map<String, dynamic> latest({
      required int d1AgeMs,
      required int d2AgeMs,
      double level = 57.3,
      bool pump = true,
      bool valve = true,
    }) => {
      'd1': {
        'received_age_ms': d1AgeMs,
        'debit': 2.4,
        'pompa': pump,
        'katup': valve,
      },
      'd2': {'received_age_ms': d2AgeMs, 'level': level},
    };

    Widget buildDashboard() => MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const DashboardPage(),
    );

    testWidgets('shows fresh values and seven remaining parameters', (
      tester,
    ) async {
      service.applyLatestResponse(latest(d1AgeMs: 0, d2AgeMs: 0));
      await tester.pumpWidget(buildDashboard());

      expect(find.text('57.3%'), findsOneWidget);
      expect(find.text('NYALA'), findsWidgets);
      expect(find.text('TERBUKA'), findsOneWidget);
      expect(find.text('Suhu'), findsNothing);
      expect(find.text('Level air'), findsOneWidget);
      expect(find.text('Volume air'), findsOneWidget);
      expect(find.text('Debit'), findsWidgets);
      expect(find.text('Status pompa'), findsWidgets);
      expect(find.text('Mode kontrol'), findsOneWidget);
      expect(find.text('Kapasitas tandon'), findsOneWidget);
      expect(find.text('Koneksi perangkat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dims only the stale D2 gauge and shows server age', (
      tester,
    ) async {
      service.applyLatestResponse(latest(d1AgeMs: 0, d2AgeMs: 31000));
      await tester.pumpWidget(buildDashboard());

      expect(
        find.text('Data lama · terakhir diperbarui 31 detik lalu'),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Opacity && widget.opacity == 0.35,
        ),
        findsOneWidget,
      );
      expect(find.text('NYALA'), findsWidgets);
      expect(service.canControlManualPump, isFalse);
      expect(
        service.manualPumpUnavailableReason,
        'Level tidak tersedia, pompa dimatikan perangkat.',
      );
    });

    testWidgets('marks D1 pump and valve unknown when D1 is stale', (
      tester,
    ) async {
      service.applyLatestResponse(latest(d1AgeMs: 31000, d2AgeMs: 0));
      await tester.pumpWidget(buildDashboard());

      expect(
        find.text('Device 1 offline. Status pompa dan katup tidak diketahui.'),
        findsOneWidget,
      );
      expect(find.text('TIDAK DIKETAHUI'), findsWidgets);
      expect(find.text('57.3%'), findsOneWidget);
      expect(service.canControlManualPump, isFalse);
      expect(service.manualPumpUnavailableReason, 'Perangkat pompa offline.');
    });

    testWidgets('reports both devices offline and recovers on fresh data', (
      tester,
    ) async {
      service.applyLatestResponse(latest(d1AgeMs: 31000, d2AgeMs: 31000));
      await tester.pumpWidget(buildDashboard());
      expect(
        find.text('Perangkat offline. Data terakhir tidak lagi segar.'),
        findsOneWidget,
      );

      service.applyLatestResponse(
        latest(d1AgeMs: 0, d2AgeMs: 0, level: 73.3, pump: false, valve: false),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('73.3%'), findsOneWidget);
      expect(find.text('MATI'), findsWidgets);
      expect(find.text('TERTUTUP'), findsOneWidget);
      expect(
        find.text('Perangkat offline. Data terakhir tidak lagi segar.'),
        findsNothing,
      );
    });
  });

  testWidgets('control page displays the D1 valve status', (tester) async {
    MqttService().applyLatestResponse({
      'd1': {'received_age_ms': 0, 'debit': 2.4, 'pompa': true, 'katup': true},
      'd2': {'received_age_ms': 0, 'level': 57.3},
    });

    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: ControlPage()),
          ),
        );
        await tester.pump();

        expect(find.text('Status katup: TERBUKA'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient(
        (_) async => http.Response(
          jsonEncode({
            'batas_air': 30,
            'batas_debit': 1,
            'automatic_pump': false,
          }),
          200,
        ),
      ),
    );
  });
}
