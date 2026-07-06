import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:mobile_skripsi/helper/iaqi_calculation_helper.dart';
import 'package:mobile_skripsi/models/home_model.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MqttService {
  static final MqttService _instance = MqttService._internal();

  factory MqttService() => _instance;

  MqttService._internal();

  late MqttServerClient client;
  bool _connected = false;
  bool _isConnecting = false;
  bool _manualDisconnect = false; // true kalau disconnect() dipanggil sengaja

  // ── Auto-reconnect state ───────────────────────────────────
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;
  static const _reconnectBaseDelay = Duration(seconds: 3);
  static const _reconnectMaxDelay = Duration(seconds: 30);

  AiRecommendation? _lastRecommendation;
  DateTime? _lastApiCall;
  int? _lastIaqiFinal;
  static const _apiCooldown = Duration(minutes: 5);

  static const AiRecommendation _defaultRecommendation = AiRecommendation(
    kategori: 'baik',
    ringkasan: 'Kualitas udara dalam ruangan sangat baik. Kondisi ini aman dan tidak menimbulkan risiko kesehatan bagi seluruh penghuni ruangan.',
    saran: [
      'Pertahankan ventilasi ruangan yang sudah berjalan baik',
      'Bersihkan ruangan secara rutin untuk menjaga kualitas udara',
      'Hindari aktivitas yang dapat meningkatkan polutan seperti merokok di dalam ruangan',
    ],
  );

  final _airDataController = StreamController<AirDataWithRecommendation>.broadcast();

  Stream<AirDataWithRecommendation> get airDataStream => _airDataController.stream;

  bool get isConnected => _connected;

  Future<void> connect() async {
    // Guard: jangan connect dobel kalau sudah connected atau sedang proses connect
    if (_connected || _isConnecting) return;
    _isConnecting = true;
    _manualDisconnect = false; // reset flag, karena ini permintaan connect baru

    client = MqttServerClient.withPort(
      '0.tcp.ap.ngrok.io',
      'flutter_client_global',
      21698,
    );

    client.keepAlivePeriod = 20;
    client.setProtocolV311();
    client.logging(on: true);
    client.autoReconnect = true; // bantu reconnect internal saat keepalive timeout

    client.onConnected = () {
      _connected = true;
      _isConnecting = false;
      _reconnectAttempt = 0; // reset backoff counter setelah sukses connect
      print('MQTT Connected');
    };

    client.onDisconnected = () {
      _connected = false;
      _isConnecting = false;
      print('MQTT Disconnected');

      // Hanya auto-reconnect kalau bukan disconnect manual (mis. logout)
      if (!_manualDisconnect) {
        _scheduleReconnect();
      }
    };

    client.onAutoReconnect = () {
      print('MQTT auto-reconnecting (internal library)...');
    };

    client.onAutoReconnected = () {
      _connected = true;
      _reconnectAttempt = 0;
      print('MQTT auto-reconnected (internal library)');
    };

    try {
      await client.connect();
    } catch (e) {
      print('MQTT connect() error: $e');
      _isConnecting = false;
      client.disconnect();
      if (!_manualDisconnect) {
        _scheduleReconnect();
      }
      return;
    }

    // Jika setelah connect() ternyata statusnya bukan connected, jadwalkan reconnect
    if (client.connectionStatus?.state != MqttConnectionState.connected) {
      print('MQTT connect gagal, status: ${client.connectionStatus?.state}');
      _isConnecting = false;
      if (!_manualDisconnect) {
        _scheduleReconnect();
      }
      return;
    }

    client.subscribe('sensor/air', MqttQos.atMostOnce);

    client.updates!.listen(
          (events) async {
        final recMess = events.first.payload as MqttPublishMessage;
        final payload = MqttPublishPayload.bytesToStringAsString(
          recMess.payload.message,
        );

        final json = jsonDecode(payload);
        final data = AirData.fromJson(json);

        print('MQTT → CO: ${data.co} | PM2.5: ${data.pm25} | IAQI: ${data.iaqiFinal} (${data.iaqiLabel})');

        if (IaqiCalculator.isGood(data.iaqiFinal)) {
          _lastRecommendation = _defaultRecommendation;
          _lastIaqiFinal      = data.iaqiFinal;
          _lastApiCall        = null;
        } else {
          final now           = DateTime.now();
          final labelSekarang = data.iaqiLabel;
          final labelTerakhir = _lastIaqiFinal != null
              ? IaqiCalculator.getLabel(_lastIaqiFinal!)
              : null;
          final labelBerubah  = labelSekarang != labelTerakhir;
          final cooldownHabis = _lastApiCall == null ||
              now.difference(_lastApiCall!) >= _apiCooldown;

          if (labelBerubah || cooldownHabis) {
            final result = await _callRecommendationApi(data.iaqiFinal);
            if (result != null) {
              _lastRecommendation = result;
              _lastApiCall        = now;
              _lastIaqiFinal      = data.iaqiFinal;
            } else {
              _lastRecommendation ??= _getStaticRecommendation(data.iaqiFinal);
            }
          }
        }

        _airDataController.add(AirDataWithRecommendation(
          airData:        data,
          recommendation: _lastRecommendation,
        ));
      },
      onError: (error) {
        // Kalau stream error, listener mati (lihat cancelOnError di bawah).
        // onDisconnected biasanya akan ter-trigger otomatis setelahnya,
        // tapi kita jaga-jaga di sini juga.
        print('MQTT stream error: $error');
        _connected = false;
        if (!_manualDisconnect) {
          _scheduleReconnect();
        }
      },
      cancelOnError: true,
    );
  }

  /// Menjadwalkan reconnect dengan exponential backoff (3s, 6s, 12s, ... max 30s)
  void _scheduleReconnect() {
    _reconnectTimer?.cancel();

    final delayMs = (_reconnectBaseDelay.inMilliseconds * (1 << _reconnectAttempt))
        .clamp(_reconnectBaseDelay.inMilliseconds, _reconnectMaxDelay.inMilliseconds);
    final delay = Duration(milliseconds: delayMs);

    print('MQTT akan reconnect dalam ${delay.inSeconds}s (percobaan ke-${_reconnectAttempt + 1})');

    _reconnectTimer = Timer(delay, () {
      _reconnectAttempt++;
      if (!_manualDisconnect) {
        connect();
      }
    });
  }

  /// Panggil ini untuk disconnect sengaja (misal saat logout).
  /// Ini akan menghentikan auto-reconnect.
  void disconnect() {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    if (_connected || _isConnecting) {
      client.disconnect();
    }
    _connected = false;
    _isConnecting = false;
  }



























  // ── Pindah ke sini, sebagai method class ──────────────────
  AiRecommendation _getStaticRecommendation(int iaqi) {
    if (iaqi >= 61) {
      return const AiRecommendation(
        kategori: 'sedang',
        ringkasan: 'Kualitas udara dalam ruangan cukup baik namun perlu diwaspadai.',
        saran: [
          'Buka jendela secara berkala',
          'Kurangi aktivitas yang menghasilkan polutan',
          'Pantau kondisi udara secara rutin',
        ],
      );
    } else if (iaqi >= 41) {
      return const AiRecommendation(
        kategori: 'tercemar',
        ringkasan: 'Kualitas udara dalam ruangan tercemar dan perlu penanganan segera.',
        saran: [
          'Buka semua ventilasi ruangan',
          'Nyalakan kipas angin atau AC',
          'Identifikasi sumber polusi di dalam ruangan',
        ],
      );
    } else if (iaqi >= 21) {
      return const AiRecommendation(
        kategori: 'sangat tercemar',
        ringkasan: 'Kualitas udara dalam ruangan sangat tercemar dan berbahaya.',
        saran: [
          'Segera buka semua ventilasi',
          'Evakuasi ruangan sementara',
          'Matikan semua sumber polutan',
        ],
      );
    } else {
      return const AiRecommendation(
        kategori: 'berbahaya',
        ringkasan: 'Kualitas udara dalam ruangan sangat berbahaya, tindakan darurat diperlukan.',
        saran: [
          'Segera tinggalkan ruangan',
          'Matikan semua peralatan',
          'Hubungi teknisi untuk pemeriksaan',
        ],
      );
    }
  }

  Future<AiRecommendation?> _callRecommendationApi(int iaqi) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        print('Token tidak ditemukan');
        return null;
      }

      // final url = Uri.parse('http://10.0.2.2:8000/api/air/recommendation');
      final url = Uri.parse('https://orientation-mitsubishi-tool-group.trycloudflare.com/api/air/recommendation');

      final response = await http.post(
        url,
        headers: {
          'Content-Type':  'application/json',
          'Authorization': 'Bearer $token',
          'Accept':        'application/json',
        },
        body: jsonEncode({'iaqi': iaqi}),
      );

      if (response.statusCode == 200) {
        final json  = jsonDecode(response.body);
        final rawAi = json['ai'] as String;
        print('AI Recommendation: $rawAi');
        return AiRecommendation.fromRawAi(rawAi);
      } else {
        print('API Error: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('API Exception: $e');
      return null;
    }
  }
}