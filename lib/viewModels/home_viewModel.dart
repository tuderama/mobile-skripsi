import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_skripsi/models/home_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeViewModel extends ChangeNotifier {
  List<DeviceModel> devices = [];
  DeviceModel? selectedDevice;

  bool isLoading = false;
  String? errorMessage;

  AirSummaryModel? coSummary;
  AirSummaryModel? pm25Summary;

  bool isLoadingCO = false;
  bool isLoadingPM25 = false;

  List<FlSpot> coSpots = [];
  List<FlSpot> pm25Spots = [];

  String coParameterDays = "1";
  String pm25ParameterDays = "1";

  int _selectedDuration = 1;

  int get selectedDuration => _selectedDuration;

  static const String _baseUrl = 'http://10.0.2.2:8000/api/air';
  static const String _deviceUrl = '$_baseUrl/device';
  static const String _coUrl = '$_baseUrl/co';
  static const String _pm25Url = '$_baseUrl/pm25';

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) {
      throw Exception('Token tidak ditemukan, silakan login ulang');
    }
    return token;
  }

  Future<void> changeDuration(int days) async {
    _selectedDuration = days;

    coParameterDays = days.toString();
    pm25ParameterDays = days.toString();

    notifyListeners();

    await Future.wait([loadCOSummary(), loadPM25Summary()]);
  }

  Future<void> loadDevices() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final token = await _getToken();

      final response = await http.get(
        Uri.parse(_deviceUrl),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);

        devices = (json['devices'] as List)
            .map((d) => DeviceModel.fromString(d))
            .toList();

        if (devices.isNotEmpty && selectedDevice == null) {
          selectedDevice = devices.first;
          await selectDevice(selectedDevice!);
        }
      } else if (response.statusCode == 401) {
        errorMessage = 'Unauthorized, token tidak valid';
      } else {
        errorMessage = 'Gagal mengambil device';
      }
    } catch (e) {
      errorMessage = e.toString();
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> selectDevice(DeviceModel device) async {
    selectedDevice = device;
    notifyListeners();
    await Future.wait([loadCOSummary(), loadPM25Summary()]);
  }

  Future<void> loadCOSummary() async {
    if (selectedDevice == null) return;

    isLoadingCO = true;
    notifyListeners();

    try {
      final token = await _getToken();

      final uri = Uri.parse(_coUrl).replace(
        queryParameters: {
          'device': selectedDevice!.id,
          'days': coParameterDays,
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        coSummary = AirSummaryModel.fromJson(json);
        _generateCOSpots();
      } else {
        errorMessage = 'Gagal mengambil data CO';
      }
    } catch (e) {
      errorMessage = e.toString();
    }

    isLoadingCO = false;
    notifyListeners();
  }

  Future<void> loadPM25Summary() async {
    debugPrint('LOAD PM25 dipanggil');
    if (selectedDevice == null) return;

    isLoadingPM25 = true;
    notifyListeners();

    try {
      final token = await _getToken();
      final uri = Uri.parse(_pm25Url).replace(
        queryParameters: {
          'device': selectedDevice!.id,
          'days': pm25ParameterDays,
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        pm25Summary = AirSummaryModel.fromJson(json);
        _generatePM25Spots();
      } else {
        errorMessage =
            'Gagal mengambil data PM 2.5. Status: ${response.statusCode}';
        debugPrint(errorMessage);
      }
    } catch (e) {
      errorMessage = e.toString();
    }

    isLoadingPM25 = false;
    notifyListeners();
  }

  void _generateCOSpots() {
    if (coSummary == null || coSummary!.data.isEmpty) {
      coSpots = [];
      return;
    }

    final sortedData = List<AirDataPoint>.from(coSummary!.data);
    sortedData.sort((a, b) => a.time.compareTo(b.time));

    final startTime = sortedData.first.time;

    coSpots = sortedData.map((e) {
      final diffMinutes = e.time.difference(startTime).inMinutes;
      final xValue = diffMinutes / 60.0;

      return FlSpot(xValue, e.value);
    }).toList();

    coParameterDays = coSummary!.parameterDays.toString();
  }

  void _generatePM25Spots() {
    if (pm25Summary == null || pm25Summary!.data.isEmpty) {
      pm25Spots = [];
      return;
    }

    final sortedData = List<AirDataPoint>.from(pm25Summary!.data);
    sortedData.sort((a, b) => a.time.compareTo(b.time));

    final startTime = sortedData.first.time;

    pm25Spots = sortedData.map((e) {
      final diffMinutes = e.time.difference(startTime).inMinutes;
      final xValue = diffMinutes / 60.0;

      return FlSpot(xValue, e.value);
    }).toList();

    pm25ParameterDays = pm25Summary!.parameterDays.toString();
  }
}
