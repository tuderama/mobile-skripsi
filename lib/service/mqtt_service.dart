import 'dart:async';
import 'dart:convert';
import 'package:mobile_skripsi/models/home_model.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class MqttService {
  static final MqttService _instance = MqttService._internal();

  factory MqttService() => _instance;

  MqttService._internal();

  late MqttServerClient client;
  bool _connected = false;

  final _airDataController = StreamController<AirData>.broadcast();

  Stream<AirData> get airDataStream => _airDataController.stream;

  Future<void> connect() async {
    if (_connected) return;

    client = MqttServerClient.withPort(
      '10.0.2.2',
      'flutter_client_global',
      1883,
    );

    client.keepAlivePeriod = 20;
    client.setProtocolV311();
    client.logging(on: true);

    client.onConnected = () {
      _connected = true;
      print('MQTT Connected');
    };

    client.onDisconnected = () {
      _connected = false;
      print('MQTT Disconnected');
    };

    await client.connect();
    client.subscribe('sensor/air', MqttQos.atMostOnce);

    client.updates!.listen((events) {
      final recMess = events.first.payload as MqttPublishMessage;
      final payload = MqttPublishPayload.bytesToStringAsString(
        recMess.payload.message,
      );

      final json = jsonDecode(payload);
      final data = AirData.fromJson(json);

      _airDataController.add(data);
    });
  }
}
