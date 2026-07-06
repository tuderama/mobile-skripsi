import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_skripsi/service/mqtt_service.dart';

enum AirType2 { co, pm25 }

class RealtimeChart extends StatefulWidget {
  final AirType2 type;
  final String deviceId;

  const RealtimeChart({super.key, required this.type, required this.deviceId});

  @override
  State<RealtimeChart> createState() => _RealtimeChartState();
}

class _RealtimeChartState extends State<RealtimeChart> {
  final List<FlSpot> spots = [];
  double currentX = 0;

  StreamSubscription? _mqttSubscription;
  double maxY = 50;

  double get yInterval {
    if (maxY <= 50) return 10;
    if (maxY <= 100) return 20;
    if (maxY <= 200) return 50;
    return 100;
  }

  Color get lineColor {
    switch (widget.type) {
      case AirType2.co:
        return Colors.blue;
      case AirType2.pm25:
        return Colors.orange;
    }
  }

  double get initialMaxY {
    switch (widget.type) {
      case AirType2.co:
        return 50; // ppm
      case AirType2.pm25:
        return 100; // µg/m³
    }
  }

  @override
  void initState() {
    super.initState();
    maxY = initialMaxY;

    _mqttSubscription = MqttService().airDataStream.listen((data) {
      if (data.airData.deviceId != widget.deviceId) {
        return;
      }
      final value = widget.type == AirType2.co ? data.airData.co : data.airData.pm25;

      if (!mounted) return;

      setState(() {
        spots.add(FlSpot(currentX, value));
        currentX += 1;

        if (value > maxY) {
          maxY = ((value / 10).ceil() * 10).toDouble();
        }

        if (spots.length > 100) {
          spots.removeAt(0);
        }
      });
    });
  }

  @override
  void dispose() {
    _mqttSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (spots.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Text(
            'Menunggu data...',
            style: GoogleFonts.poppins(fontSize: 14),
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: 1.7,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LineChart(mainData()),
      ),
    );
  }

  // ===== TITLES =====

  Widget bottomTitleWidgets(double value, TitleMeta meta) {
    if (value % 10 != 0) return const SizedBox.shrink();
    return SideTitleWidget(
      meta: meta,
      child: Text(
        value.toInt().toString(),
        style: const TextStyle(fontSize: 12),
      ),
    );
  }

  Widget leftTitleWidgets(double value, TitleMeta meta) {
    if (value % yInterval != 0) return const SizedBox.shrink();
    return Text(value.toInt().toString(), style: const TextStyle(fontSize: 12));
  }

  // ===== CHART DATA =====

  LineChartData mainData() {
    return LineChartData(
      minX: spots.first.x,
      maxX: spots.last.x,
      minY: 0,
      maxY: maxY,

      gridData: FlGridData(
        show: true,
        horizontalInterval: yInterval,
        verticalInterval: 10,
      ),

      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: bottomTitleWidgets,
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: yInterval,
            reservedSize: 44,
            getTitlesWidget: leftTitleWidgets,
          ),
        ),
      ),

      borderData: FlBorderData(
        show: true,
        border: Border.all(color: Colors.grey),
      ),

      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          barWidth: 3,
          color: lineColor,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            color: lineColor.withOpacity(0.2),
          ),
        ),
      ],
    );
  }
}
