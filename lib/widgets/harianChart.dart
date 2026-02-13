import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

enum AirType { co, pm25 }

class HarianChart extends StatefulWidget {
  final List<FlSpot> spots;
  final String days;
  final AirType type;

  const HarianChart({
    super.key,
    required this.spots,
    required this.days,
    required this.type,
  });

  int get totalHours => int.parse(days) * 24;

  @override
  State<HarianChart> createState() => _HarianChartState();
}

class _HarianChartState extends State<HarianChart> {
  double get maxY {
    double baseLimit;
    switch (widget.type) {
      case AirType.co:
        baseLimit = 50.0;
        break;
      case AirType.pm25:
        baseLimit = 100.0;
        break;
    }

    if (widget.spots.isEmpty) return baseLimit;

    double maxDataValue = widget.spots
        .map((e) => e.y)
        .reduce((a, b) => a > b ? a : b);

    if (maxDataValue > baseLimit) {
      return maxDataValue * 1.2;
    }
    return baseLimit;
  }

  double get yInterval {
    double calculatedInterval = maxY / 5;

    return calculatedInterval == 0 ? 10 : calculatedInterval;
  }

  Color get lineColor {
    switch (widget.type) {
      case AirType.co:
        return Colors.blue;
      case AirType.pm25:
        return Colors.orange;
    }
  }

  String get unit {
    switch (widget.type) {
      case AirType.co:
        return 'ppm';
      case AirType.pm25:
        return 'µg/m³';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.spots.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('Tidak ada data')),
      );
    }

    return AspectRatio(
      aspectRatio: 1.7,
      child: Padding(
        padding: const EdgeInsets.only(
          right: 18,
          left: 12,
          top: 24,
          bottom: 12,
        ),
        child: LineChart(mainData()),
      ),
    );
  }

  Widget bottomTitleWidgets(double value, TitleMeta meta) {
    if (value % 24 != 0) return const SizedBox.shrink();

    final day = (value / 24).round();
    return SideTitleWidget(
      meta: meta,
      child: Text(
        day == 0 ? '0h' : 'Day $day',
        style: const TextStyle(fontSize: 12),
      ),
    );
  }

  Widget leftTitleWidgets(double value, TitleMeta meta) {
    if (value % yInterval != 0) return const SizedBox.shrink();

    return Text(value.toInt().toString(), style: const TextStyle(fontSize: 12));
  }

  LineChartData mainData() {
    return LineChartData(
      minX: 0,
      maxX: widget.totalHours.toDouble(),
      minY: 0,
      maxY: maxY,

      gridData: FlGridData(
        show: true,
        horizontalInterval: yInterval,
        verticalInterval: 24,
      ),

      titlesData: FlTitlesData(
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 24,
            getTitlesWidget: bottomTitleWidgets,
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: yInterval,
            getTitlesWidget: leftTitleWidgets,
            reservedSize: 44,
          ),
        ),
      ),

      borderData: FlBorderData(
        show: true,
        border: Border.all(color: Colors.grey),
      ),

      lineBarsData: [
        LineChartBarData(
          spots: widget.spots,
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
