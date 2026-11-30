import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// Efficiency trend rendered by fl_chart while preserving the existing card
/// dimensions and color tokens.
class PortfolioTrendChart extends StatelessWidget {
  const PortfolioTrendChart({
    super.key,
    required this.points,
    required this.color,
    required this.gridColor,
  });

  final List<double> points;
  final Color color;
  final Color gridColor;

  @override
  Widget build(BuildContext context) {
    final series = points.isEmpty ? const [0.0, 0.2, 0.35, 0.5, 0.55] : points;
    final spots = [
      for (var index = 0; index < series.length; index++)
        FlSpot(index.toDouble(), series[index].clamp(0.0, 1.0)),
    ];
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (series.length - 1).clamp(1, series.length).toDouble(),
        minY: 0,
        maxY: 1,
        lineTouchData: const LineTouchData(enabled: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: 0.25,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: gridColor, strokeWidth: 1),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: false,
            color: color,
            barWidth: 3,
            dotData: FlDotData(
              show: true,
              getDotPainter: (_, _, _, _) =>
                  FlDotCirclePainter(radius: 4, color: color, strokeWidth: 0),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: color.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
    );
  }
}

/// Portfolio health donut rendered by fl_chart.
class PortfolioDonutChart extends StatelessWidget {
  const PortfolioDonutChart({
    super.key,
    required this.percent,
    required this.color,
    required this.track,
  });

  final int percent;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) {
    final progress = percent.clamp(0, 100).toDouble();
    return PieChart(
      PieChartData(
        startDegreeOffset: -90,
        sectionsSpace: 0,
        centerSpaceRadius: 34,
        pieTouchData: PieTouchData(enabled: false),
        sections: [
          PieChartSectionData(
            value: progress,
            color: color,
            radius: 14,
            showTitle: false,
          ),
          PieChartSectionData(
            value: 100 - progress,
            color: track,
            radius: 14,
            showTitle: false,
          ),
        ],
      ),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
    );
  }
}
