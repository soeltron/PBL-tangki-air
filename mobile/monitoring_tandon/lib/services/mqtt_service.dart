import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mqtt_client/mqtt_client.dart';

import 'api_service.dart';
import 'config.dart';
import 'mqtt_helper.dart'
    if (dart.library.io) 'mqtt_helper_io.dart'
    if (dart.library.html) 'mqtt_helper_web.dart'
    if (dart.library.js_interop) 'mqtt_helper_web.dart';

class HistoryRecord {
  final DateTime timestamp;
  final double waterLevel;
  final bool? pumpStatus;
  final bool isFilling;

  HistoryRecord({
    required this.timestamp,
    required this.waterLevel,
    required this.pumpStatus,
    this.isFilling = false,
  });

  String get formattedTime {
    final localTimestamp = timestamp.toLocal();
    final h = localTimestamp.hour.toString().padLeft(2, '0');
    final m = localTimestamp.minute.toString().padLeft(2, '0');
    final s = localTimestamp.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}

class MqttService extends ChangeNotifier {
  static final MqttService _instance = MqttService._internal();
  factory MqttService() => _instance;

  MqttService._internal();

  static const _tankCapacityKey = 'tankCapacityLiters';
  static const _pumpMinLevelKey = 'pumpMinLevel';
  static const _pumpMaxLevelKey = 'pumpMaxLevel';
  static const deviceOfflineThreshold = Duration(seconds: 30);

  // IoT State Variables
  double _waterLevel = 0.0;
  double _capacityLiters = 1000.0;
  bool _isPumpOn = false;
  bool _isAutoMode = true;
  double _minThreshold = 30.0; // = batas_air di backend
  double _maxThreshold = 95.0; // lokal saja
  double _batasDebit = 1.0;

  // Data device 1
  double _flowRate = 0.0;
  bool? _valveOpen;
  String? _lastError;
  bool _hasLevel = false;
  bool _hasFlowRate = false;
  bool _hasPumpStatus = false;
  bool _hasValveStatus = false;
  bool _isConnecting = false;
  int? _d1AgeAtSyncMs;
  int? _d2AgeAtSyncMs;
  int _ageSyncElapsedMs = 0;
  final Stopwatch _ageClock = Stopwatch()..start();
  bool _loadingLatest = false;

  // MQTT Connection Settings
  String _brokerHost = AppConfig.host;
  int _brokerPort = AppConfig.mqttPort(isWeb: kIsWeb);
  String _topicTelemetry = 'tandon/data';
  final String _topicConfig = 'tandon/config';
  bool _isConnected = false;
  bool _manualDisconnect = false;

  MqttClient? _client;
  Timer? _reconnectTimer;
  final List<HistoryRecord> _historyLogs = [];
  bool _tankSettingsLoaded = false;
  bool _hasLocalMinThreshold = false;

  // Getters
  double get waterLevel => _waterLevel;
  double get waterVolume => (_waterLevel / 100.0) * _capacityLiters;
  double get capacityLiters => _capacityLiters;
  bool get isPumpOn => _isPumpOn;
  bool get isAutoMode => _isAutoMode;
  double get minThreshold => _minThreshold;
  double get maxThreshold => _maxThreshold;
  double get batasDebit => _batasDebit;
  double get flowRate => _flowRate;
  bool get hasPumpStatus => _hasPumpStatus;
  bool get hasValveStatus => _hasValveStatus;
  bool? get valveOpen => isD1Online && _hasValveStatus ? _valveOpen : null;
  bool get hasLevelReading => _hasLevel;
  bool get hasFlowRate => _hasFlowRate;
  bool get isD1Online => _isFresh(_currentAge(_d1AgeAtSyncMs));
  bool get isD2Online => _isFresh(_currentAge(_d2AgeAtSyncMs));
  bool get isD1Offline => !isD1Online;
  bool get isD2Offline => !isD2Online;
  bool get hasFreshLevel => _hasLevel && isD2Online;
  bool get isPumpStatusOnline => isD1Online && _hasPumpStatus;
  bool get canControlManualPump =>
      hasFreshLevel && isD1Online && _hasPumpStatus;
  bool? get reportedPumpStatus => isPumpStatusOnline ? _isPumpOn : null;
  bool get hasData => hasFreshLevel;
  String get manualPumpUnavailableReason {
    if (!hasFreshLevel) {
      return 'Level tidak tersedia, pompa dimatikan perangkat.';
    }
    if (!isD1Online) return 'Perangkat pompa offline.';
    if (!_hasPumpStatus) return 'Status pompa belum diketahui.';
    return 'Status mengikuti laporan perangkat.';
  }

  String get pumpStatusLabel => reportedPumpStatus == null
      ? 'TIDAK DIKETAHUI'
      : reportedPumpStatus!
      ? 'NYALA'
      : 'MATI';
  String get valveStatusLabel => valveOpen == null
      ? 'TIDAK DIKETAHUI'
      : valveOpen!
      ? 'TERBUKA'
      : 'TERTUTUP';
  String get d1LastUpdatedLabel => _ageLabel(_currentAge(_d1AgeAtSyncMs));
  String get d2LastUpdatedLabel => _ageLabel(_currentAge(_d2AgeAtSyncMs));
  String? get lastError => _lastError;
  bool get isConnected => _isConnected;
  bool get isConnecting => _isConnecting;
  String get connectionStatus => _lastError != null
      ? 'GAGAL'
      : _isConnected
      ? 'TERSAMBUNG'
      : _isConnecting
      ? 'MENGHUBUNGKAN'
      : 'BELUM TERHUBUNG';
  String get brokerHost => _brokerHost;
  int get brokerPort => _brokerPort;
  List<HistoryRecord> get historyLogs => List.unmodifiable(_historyLogs);
  List<HistoryRecord> get fillingLogs =>
      List.unmodifiable(_historyLogs.where((record) => record.isFilling));

  Future<void> loadTankSettings() async {
    if (_tankSettingsLoaded) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      _capacityLiters =
          preferences.getDouble(_tankCapacityKey) ?? _capacityLiters;
      _minThreshold = preferences.getDouble(_pumpMinLevelKey) ?? _minThreshold;
      _maxThreshold = preferences.getDouble(_pumpMaxLevelKey) ?? _maxThreshold;
      _hasLocalMinThreshold = preferences.containsKey(_pumpMinLevelKey);
      _tankSettingsLoaded = true;
      notifyListeners();
    } catch (error) {
      debugPrint('Failed to load tank settings: $error');
    }
  }

  Future<void> saveTankSettings({
    required double capacityLiters,
    required double minLevel,
    required double maxLevel,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble(_tankCapacityKey, capacityLiters);
    await preferences.setDouble(_pumpMinLevelKey, minLevel);
    await preferences.setDouble(_pumpMaxLevelKey, maxLevel);
    _capacityLiters = capacityLiters;
    _minThreshold = minLevel;
    _maxThreshold = maxLevel;
    _hasLocalMinThreshold = true;
    _tankSettingsLoaded = true;
    notifyListeners();
  }

  // ---------------- State dan kontrol ----------------

  void _addHistoryRecord() {
    final previousLevel = _historyLogs.isEmpty
        ? null
        : _historyLogs.first.waterLevel;
    _historyLogs.insert(
      0,
      HistoryRecord(
        timestamp: DateTime.now(),
        waterLevel: double.parse(_waterLevel.toStringAsFixed(1)),
        pumpStatus: isPumpStatusOnline ? _isPumpOn : null,
        isFilling:
            _isPumpOn || (previousLevel != null && _waterLevel > previousLevel),
      ),
    );

    if (_historyLogs.length > 50) {
      _historyLogs.removeLast();
    }
  }

  /// minVal dikirim ke backend sebagai batas_air; maxVal hanya lokal.
  void setThresholds(double minVal, double maxVal) {
    _minThreshold = minVal;
    _maxThreshold = maxVal;
    notifyListeners();
    saveSettings(batasAir: minVal);
  }

  void setCapacity(double liters) {
    _capacityLiters = liters;
    notifyListeners();
  }

  // ---------------- Konfigurasi ke backend ----------------

  Future<void> loadLatestFromServer() async {
    if (_loadingLatest) return;
    _loadingLatest = true;
    try {
      final r = await ApiService.latest();
      applyLatestResponse(r);
    } catch (e) {
      debugPrint('Load latest error: $e');
    } finally {
      _loadingLatest = false;
    }
  }

  void applyLatestResponse(Map<String, dynamic> response) {
    final d1 = response['d1'];
    final d2 = response['d2'];
    final d1Data = d1 is Map<String, dynamic> ? d1 : null;
    final d2Data = d2 is Map<String, dynamic> ? d2 : null;

    final d1Age = _num(d1Data?['received_age_ms']);
    final d2Age = _num(d2Data?['received_age_ms']);
    _d1AgeAtSyncMs = d1Age?.round();
    _d2AgeAtSyncMs = d2Age?.round();
    _ageSyncElapsedMs = _ageClock.elapsedMilliseconds;

    final debit = _num(d1Data?['debit']);
    _hasFlowRate = debit != null;
    if (debit != null) _flowRate = debit;

    final pump = _bool(d1Data?['pompa']);
    _hasPumpStatus = pump != null;
    if (pump != null) _isPumpOn = pump;

    final valve = _bool(d1Data?['katup']);
    _hasValveStatus = valve != null;
    if (valve != null) _valveOpen = valve;

    final level = _num(d2Data?['level']);
    if (level != null) {
      _waterLevel = level;
      _hasLevel = true;
    } else if (_isFresh(d2Age?.round())) {
      _hasLevel = false;
    }

    notifyListeners();
  }

  Future<void> loadSettingsFromServer() async {
    try {
      final s = await ApiService.getSettings();
      applyServerSettings(s);
    } catch (e) {
      debugPrint('Load settings error: $e');
    }
  }

  void applyServerSettings(Map<String, dynamic> settings) {
    final air = _num(settings['batas_air']);
    final debit = _num(settings['batas_debit']);
    final automaticPump = settings['automatic_pump'];
    if (air != null) {
      _minThreshold = air;
      _hasLocalMinThreshold = false;
    }
    if (debit != null) _batasDebit = debit;
    if (automaticPump is bool) _isAutoMode = automaticPump;
    notifyListeners();
  }

  Future<void> loadHistoryFromServer() async {
    try {
      final r = await ApiService.history(device: 'd2');
      final rows = r['data'];
      if (rows is! List) return;
      final records = rows.whereType<Map<String, dynamic>>().map((row) {
        final t =
            DateTime.tryParse('${row['created_at']}')?.toLocal() ??
            DateTime.now();
        return HistoryRecord(
          timestamp: t,
          waterLevel: _num(row['level']) ?? 0,
          pumpStatus: null,
        );
      }).toList();
      if (records.isNotEmpty && !_hasLevel) {
        _waterLevel = records.first.waterLevel;
        _hasLevel = true;
      }

      for (var index = 0; index < records.length - 1; index++) {
        final current = records[index];
        final older = records[index + 1];
        if (current.waterLevel > older.waterLevel) {
          records[index] = HistoryRecord(
            timestamp: current.timestamp,
            waterLevel: current.waterLevel,
            pumpStatus: current.pumpStatus,
            isFilling: true,
          );
        }
      }

      _historyLogs
        ..clear()
        ..addAll(records);
      notifyListeners();
    } catch (e) {
      debugPrint('Load history error: $e');
    }
  }

  Future<bool> saveSettings({double? batasAir, double? batasDebit}) async {
    final body = <String, num>{
      'batas_air': ?batasAir,
      'batas_debit': ?batasDebit,
    };
    if (body.isEmpty) return true;
    try {
      final r = await ApiService.updateSettings(body);
      if (!r.containsKey('batas_air')) return false; // validasi/auth gagal
      final air = _num(r['batas_air']);
      final debit = _num(r['batas_debit']);
      if (air != null) _minThreshold = air;
      if (debit != null) _batasDebit = debit;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Save settings error: $e');
      return false;
    }
  }

  // ---------------- MQTT ----------------

  Future<bool> connectMqtt({
    String? host,
    int? port,
    String? telemetryTopic,
  }) async {
    if (host != null) {
      _brokerHost = host;
      if (port == null) {
        _brokerPort = AppConfig.mqttPort(isWeb: kIsWeb, host: host);
      }
    }
    if (port != null) _brokerPort = port;
    if (telemetryTopic != null) _topicTelemetry = telemetryTopic;

    if (!AppConfig.hasMqttCredentials) {
      _isConnected = false;
      _isConnecting = false;
      final missing = [
        if (AppConfig.mqttUsername.trim().isEmpty) 'MQTT_USERNAME',
        if (AppConfig.mqttPassword.trim().isEmpty) 'MQTT_PASSWORD',
      ];
      _lastError =
          '${missing.join(' dan ')} kosong. Atur lewat --dart-define atau --dart-define-from-file, lalu jalankan ulang aplikasi.';
      _log('MQTT connection skipped: $_lastError');
      notifyListeners();
      return false;
    }

    _manualDisconnect = false;
    _reconnectTimer?.cancel();
    _isConnecting = true;
    _lastError = null;
    _log('Connecting to MQTT broker $_brokerEndpoint');
    notifyListeners();

    // Tutup koneksi lama supaya listener tidak menumpuk.
    final old = _client;
    if (old != null) {
      old.onDisconnected = null;
      old.disconnect();
    }

    final clientIdentifier = 'flutter_tandon_${Random().nextInt(100000)}';

    try {
      _client = createMqttClient(_brokerHost, clientIdentifier, _brokerPort);
      if (kIsWeb) _client!.websocketProtocols = const ['mqtt'];
      _client!.logging(on: false);
      _client!.keepAlivePeriod = 20;
      _client!.onDisconnected = _onDisconnected;
      _client!.onConnected = _onConnected;
      _client!.onSubscribed = (topic) =>
          _log('MQTT subscribe accepted: $topic');
      _client!.onSubscribeFail = (topic) {
        _lastError = 'Broker menolak subscribe ke topik $topic.';
        _log(_lastError!);
        notifyListeners();
      };

      final connMessage = MqttConnectMessage()
          .withClientIdentifier(clientIdentifier)
          .authenticateAs(AppConfig.mqttUsername, AppConfig.mqttPassword)
          .startClean()
          .withWillQos(MqttQos.atLeastOnce);
      _client!.connectionMessage = connMessage;

      await _client!.connect();
      if (_client!.connectionStatus?.state == MqttConnectionState.connected) {
        _isConnected = true;
        _isConnecting = false;
        _lastError = null;
        _client!.updates?.listen(_onMqttMessage);
        _client!.subscribe(_topicTelemetry, MqttQos.atMostOnce);
        _client!.subscribe(_topicConfig, MqttQos.atLeastOnce);
        _log(
          'Connected to $_brokerEndpoint; subscribed to '
          '$_topicTelemetry and $_topicConfig',
        );
        notifyListeners();
        return true;
      } else {
        _isConnected = false;
        _isConnecting = false;
        final returnCode = _client!.connectionStatus?.returnCode;
        _lastError =
            'Broker menolak koneksi ke $_brokerEndpoint'
            '${returnCode == null ? '.' : ': ${returnCode.name}.'}';
        _log(_lastError!);
        _client!.onDisconnected = null;
        _client!.disconnect();
      }
    } catch (e) {
      _client?.onDisconnected = null;
      _client?.disconnect();
      _isConnected = false;
      _isConnecting = false;
      final reason = _safeConnectionError(e);
      _lastError = 'Koneksi ke $_brokerEndpoint gagal: $reason';
      _log(_lastError!);
    }

    _lastError ??= 'Tidak dapat terhubung ke broker $_brokerEndpoint.';
    _scheduleReconnect();
    notifyListeners();
    return false;
  }

  void disconnectMqtt() {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    _client?.disconnect();
    _isConnected = false;
    _isConnecting = false;
    notifyListeners();
  }

  void _scheduleReconnect() {
    if (_manualDisconnect || !AppConfig.hasMqttCredentials) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () => connectMqtt());
  }

  void _onConnected() {
    _isConnected = true;
    _isConnecting = false;
    _lastError = null;
    notifyListeners();
  }

  void _onDisconnected() {
    _isConnected = false;
    _isConnecting = false;
    if (!_manualDisconnect) {
      _lastError = 'Koneksi ke $_brokerEndpoint terputus.';
      _log(_lastError!);
    }
    notifyListeners();
    _scheduleReconnect();
  }

  void _onMqttMessage(List<MqttReceivedMessage<MqttMessage>> messages) {
    for (final m in messages) {
      final rec = m.payload as MqttPublishMessage;
      final payload = MqttPublishPayload.bytesToStringAsString(
        rec.payload.message,
      );
      try {
        final decoded = jsonDecode(payload);
        if (decoded is! Map<String, dynamic>) continue;
        _log(
          'MQTT message received: topic=${m.topic}, device=${decoded['device']}',
        );
        if (m.topic == _topicConfig) {
          _handleConfig(decoded);
        } else if (m.topic == _topicTelemetry) {
          _handleTelemetry(decoded);
        }
      } catch (e) {
        debugPrint('Parse payload error: $e');
      }
    }
    notifyListeners();
  }

  String get _brokerEndpoint {
    if (kIsWeb) {
      final secure = AppConfig.isDomainHost(_brokerHost);
      return '${secure ? 'wss' : 'ws'}://$_brokerHost:$_brokerPort/mqtt';
    }
    return '$_brokerHost:$_brokerPort';
  }

  String _safeConnectionError(Object error) {
    var reason = error.toString();
    for (final secret in [AppConfig.mqttUsername, AppConfig.mqttPassword]) {
      if (secret.isNotEmpty) reason = reason.replaceAll(secret, '[redacted]');
    }
    return reason.length > 180 ? '${reason.substring(0, 180)}…' : reason;
  }

  void _log(String message) {
    if (kDebugMode) debugPrint(message);
  }

  void _handleConfig(Map<String, dynamic> d) {
    final air = _num(d['batas_air']);
    final debit = _num(d['batas_debit']);
    if (air != null && !_hasLocalMinThreshold) _minThreshold = air;
    if (debit != null) _batasDebit = debit;
  }

  void _handleTelemetry(Map<String, dynamic> d) {
    final device = d['device'];
    if (device == 'd1') {
      final debit = _num(d['debit']);
      final pompa = _bool(d['pompa']);
      final valve = _bool(d['katup']);
      if (debit != null) {
        _flowRate = debit;
        _hasFlowRate = true;
      }
      if (pompa != null) {
        _isPumpOn = pompa;
        _hasPumpStatus = true;
      }
      if (valve != null) {
        _valveOpen = valve;
        _hasValveStatus = true;
      }
      if (debit != null || pompa != null || valve != null) {
        _addHistoryRecord();
      }
    } else if (device == 'd2') {
      final level = _num(d['level']);
      if (level != null) {
        _waterLevel = level;
        _hasLevel = true;
        _addHistoryRecord();
      }
    }
  }

  bool _isFresh(int? ageMs) =>
      ageMs != null && ageMs <= deviceOfflineThreshold.inMilliseconds;

  int? _currentAge(int? ageAtSyncMs) {
    if (ageAtSyncMs == null) return null;
    return ageAtSyncMs + _ageClock.elapsedMilliseconds - _ageSyncElapsedMs;
  }

  String _ageLabel(int? ageMs) {
    if (ageMs == null) return 'belum ada data';
    final seconds = ageMs ~/ 1000;
    if (seconds < 60) return '$seconds detik lalu';
    final minutes = seconds ~/ 60;
    if (minutes < 60) return '$minutes menit lalu';
    return '${minutes ~/ 60} jam lalu';
  }

  double? _num(dynamic v) => v is num ? v.toDouble() : null;

  bool? _bool(dynamic v) {
    if (v is bool) return v;
    return null;
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    _client?.disconnect();
    super.dispose();
  }
}
