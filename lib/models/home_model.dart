class DeviceModel {
  final String id;

  DeviceModel({required this.id});

  factory DeviceModel.fromString(String value) {
    return DeviceModel(id: value);
  }
}

class AirSummaryModel {
  final String device;
  final int parameterDays;
  final double min;
  final double max;
  final double avg;
  final String ringkasan;
  final String rekomendasi;
  final List<AirDataPoint> data;

  AirSummaryModel({
    required this.device,
    required this.parameterDays,
    required this.min,
    required this.max,
    required this.avg,
    required this.ringkasan,
    required this.rekomendasi,
    required this.data,
  });

  factory AirSummaryModel.fromJson(Map<String, dynamic> json) {
    // 1. Ambil raw string AI dan bersihkan
    String aiString = json['ai'] as String? ?? "";

    // Default values
    String parsedRingkasan = "Ringkasan tidak tersedia";
    String parsedRekomendasi = "Rekomendasi tidak tersedia";

    if (aiString.isNotEmpty) {
      String lowerAi = aiString.toLowerCase();

      int idxRingkasan = lowerAi.indexOf("ringkasan:");

      int idxSaran = lowerAi.indexOf("saran:");
      if (idxSaran == -1) {
        idxSaran = lowerAi.indexOf("rekomendasi:");
      }

      if (idxRingkasan != -1) {
        int start = idxRingkasan + "ringkasan:".length;
        int end = (idxSaran != -1) ? idxSaran : aiString.length;

        parsedRingkasan = aiString.substring(start, end).trim();

        if (parsedRingkasan.endsWith(',') || parsedRingkasan.endsWith('.')) {
          parsedRingkasan = parsedRingkasan.substring(
            0,
            parsedRingkasan.length - 1,
          );
        }
      }

      if (idxSaran != -1) {
        int keywordLen = lowerAi.contains("saran:")
            ? "saran:".length
            : "rekomendasi:".length;
        int start = idxSaran + keywordLen;

        parsedRekomendasi = aiString.substring(start).trim();
      }
    }

    final stats = json['stats'] ?? {};

    return AirSummaryModel(
      device: json['device'] ?? '',
      parameterDays: int.tryParse(json['parameter_days'].toString()) ?? 1,
      min: (stats['min'] as num?)?.toDouble() ?? 0.0,
      max: (stats['max'] as num?)?.toDouble() ?? 0.0,
      avg: (stats['avg'] as num?)?.toDouble() ?? 0.0,
      ringkasan: parsedRingkasan,
      rekomendasi: parsedRekomendasi,
      data: (json['data'] as List? ?? [])
          .map((e) => AirDataPoint.fromJson(e))
          .toList(),
    );
  }
}

class AirDataPoint {
  final DateTime time;
  final double value;

  AirDataPoint({required this.time, required this.value});

  factory AirDataPoint.fromJson(Map<String, dynamic> json) {
    double val = 0.0;

    if (json.containsKey('pm_2_5')) {
      val = (json['pm_2_5'] as num).toDouble();
    } else if (json.containsKey('pm25')) {
      val = (json['pm25'] as num).toDouble();
    } else if (json.containsKey('co')) {
      val = (json['co'] as num).toDouble();
    } else if (json.containsKey('value')) {
      val = (json['value'] as num).toDouble();
    }

    return AirDataPoint(time: DateTime.parse(json['time']), value: val);
  }
}

class AirData {
  final String deviceId;
  final double co;
  final double pm25;

  AirData({required this.deviceId, required this.co, required this.pm25});

  factory AirData.fromJson(Map<String, dynamic> json) {
    return AirData(
      deviceId: json['device_id'],
      co: (json['co'] as num?)?.toDouble() ?? 0.0,
      pm25: (json['pm_2_5'] ?? json['pm25'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
