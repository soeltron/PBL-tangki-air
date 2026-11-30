import 'dart:async';

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/mqtt_service.dart';
import '../services/theme_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'admin_users_page.dart';
import 'control_page.dart';
import 'dashboard_page.dart';
import 'filling_history_page.dart';
import 'history_page.dart';
import 'settings_page.dart';
import 'statistics_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  final authService = AuthService();
  final themeService = ThemeService();
  Timer? _freshnessTimer;

  @override
  void initState() {
    super.initState();
    _freshnessTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => MqttService().loadLatestFromServer(),
    );
  }

  @override
  void dispose() {
    _freshnessTimer?.cancel();
    super.dispose();
  }

  bool get _isAdmin => authService.isAdmin;

  List<Widget> get _pages => _isAdmin
      ? const [
          DashboardPage(),
          ControlPage(),
          HistoryPage(),
          FillingHistoryPage(),
          StatisticsPage(),
          SettingsPage(),
          AdminUsersPage(),
        ]
      : const [
          DashboardPage(),
          HistoryPage(),
          FillingHistoryPage(),
          StatisticsPage(),
          SettingsPage(),
        ];

  List<String> get _titles => _isAdmin
      ? const [
          'Beranda',
          'Kontrol pompa',
          'Riwayat telemetri',
          'Riwayat pengisian',
          'Statistik',
          'Pengaturan sistem',
          'Kelola pengguna',
        ]
      : const [
          'Beranda',
          'Riwayat telemetri',
          'Riwayat pengisian',
          'Statistik',
          'Pengaturan sistem',
        ];

  List<IconData> get _icons => _isAdmin
      ? const [
          Icons.dashboard_outlined,
          Icons.power_settings_new_rounded,
          Icons.show_chart_rounded,
          Icons.waterfall_chart_rounded,
          Icons.query_stats_rounded,
          Icons.settings_outlined,
          Icons.manage_accounts_outlined,
        ]
      : const [
          Icons.dashboard_outlined,
          Icons.show_chart_rounded,
          Icons.waterfall_chart_rounded,
          Icons.query_stats_rounded,
          Icons.settings_outlined,
        ];

  List<int> get _mainDestinationIndexes =>
      _isAdmin ? const [0, 1, 2, 5] : const [0, 1, 3, 4];

  List<String> get _drawerLabels => _isAdmin
      ? const [
          'Beranda',
          'Kontrol pompa',
          'Riwayat telemetri',
          'Riwayat pengisian',
          'Statistik',
          'Pengaturan sistem',
          'Kelola pengguna',
        ]
      : const [
          'Beranda',
          'Riwayat telemetri',
          'Riwayat pengisian',
          'Statistik',
          'Pengaturan sistem',
        ];

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<AppThemeColors>()!;
    final username = authService.username.isNotEmpty
        ? authService.username
        : 'kelompok2';
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= AppSpacing.wideBreakpoint;
    final selectedDestination = _mainDestinationIndexes.indexOf(_selectedIndex);

    return Scaffold(
      appBar: _selectedIndex == 0
          ? null
          : AppBar(
              leading: Builder(
                builder: (context) => IconButton(
                  tooltip: 'Buka menu',
                  icon: const Icon(Icons.menu_rounded),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
              title: Text(_titles[_selectedIndex]),
              actions: [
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
                    PopupMenuItem(
                      value: ThemeMode.system,
                      child: Text('Ikuti sistem'),
                    ),
                    PopupMenuItem(
                      value: ThemeMode.light,
                      child: Text('Terang'),
                    ),
                    PopupMenuItem(value: ThemeMode.dark, child: Text('Gelap')),
                  ],
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.x2,
                    end: AppSpacing.x4,
                  ),
                  child: CircleAvatar(
                    backgroundColor: scheme.primary.withValues(alpha: 0.12),
                    foregroundColor: scheme.primary,
                    child: Text(username.characters.first.toUpperCase()),
                  ),
                ),
              ],
            ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.x4),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.x4),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppSpacing.panelRadius),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: scheme.primary.withValues(alpha: 0.12),
                        foregroundColor: scheme.primary,
                        child: Text(username.characters.first.toUpperCase()),
                      ),
                      const SizedBox(width: AppSpacing.x3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              authService.isAdmin
                                  ? 'Administrator'
                                  : 'Pengguna',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x4),
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('Sistem'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Terang'),
                    ),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
                  ],
                  selected: {themeService.themeMode},
                  onSelectionChanged: (selection) {
                    themeService.setThemeMode(selection.first);
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.x4),
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppSpacing.x4,
                  bottom: AppSpacing.x2,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'NAVIGASI',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x2,
                  ),
                  itemCount: _pages.length,
                  itemBuilder: (context, index) => ListTile(
                    selected: index == _selectedIndex,
                    leading: Icon(_icons[index]),
                    title: Text(_drawerLabels[index]),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.controlRadius,
                      ),
                    ),
                    onTap: () {
                      _onItemTapped(index);
                      Navigator.pop(context);
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.x4),
                child: ListTile(
                  leading: Icon(Icons.logout_rounded, color: palette.danger),
                  title: Text(
                    'Logout',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: palette.danger,
                    ),
                  ),
                  onTap: _confirmLogout,
                ),
              ),
            ],
          ),
        ),
      ),
      body: Row(
        children: [
          if (isWide)
            NavigationRail(
              selectedIndex: selectedDestination < 0
                  ? null
                  : selectedDestination,
              onDestinationSelected: (destination) {
                _onItemTapped(_mainDestinationIndexes[destination]);
              },
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final index in _mainDestinationIndexes)
                  NavigationRailDestination(
                    icon: Icon(_icons[index]),
                    label: Text(_mainDestinationLabel(index)),
                  ),
              ],
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => Center(
                child: SizedBox(
                  width: constraints.maxWidth > AppSpacing.contentMaxWidth
                      ? AppSpacing.contentMaxWidth
                      : constraints.maxWidth,
                  child: IndexedStack(index: _selectedIndex, children: _pages),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: selectedDestination < 0 ? 0 : selectedDestination,
              onDestinationSelected: (destination) {
                _onItemTapped(_mainDestinationIndexes[destination]);
              },
              destinations: [
                for (final index in _mainDestinationIndexes)
                  NavigationDestination(
                    icon: Icon(_icons[index]),
                    label: _mainDestinationLabel(index),
                  ),
              ],
            ),
    );
  }

  String _mainDestinationLabel(int index) {
    if (index == 0) return 'Beranda';
    if (_isAdmin) {
      return switch (index) {
        1 => 'Kontrol',
        2 => 'Riwayat',
        _ => 'Pengaturan',
      };
    }
    return switch (index) {
      1 => 'Riwayat',
      3 => 'Statistik',
      _ => 'Pengaturan',
    };
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi logout'),
        content: const Text('Apakah Anda yakin ingin logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true && mounted) {
      Navigator.pop(context);
      await authService.logout();
    }
  }
}
