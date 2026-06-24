import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../models/measurement_model.dart';

class TrendView extends StatelessWidget {
  const TrendView({super.key, required this.items});

  final List<MeasurementModel> items;

  @override
  Widget build(BuildContext context) {
    final sorted = List<MeasurementModel>.from(items)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    if (sorted.length < 2) {
      return const Scaffold(
        body: Center(child: Text('至少需要 2 条记录')),
      );
    }

    final dateFormat = DateFormat('MM/dd HH:mm');
    final detailFormat = DateFormat('yyyy-MM-dd');
    final spots = <FlSpot>[];
    for (var i = 0; i < sorted.length; i++) {
      spots.add(FlSpot(i.toDouble(), sorted[i].angleValue));
    }

    final minY = sorted.map((m) => m.angleValue).reduce((a, b) => a < b ? a : b);
    final maxY = sorted.map((m) => m.angleValue).reduce((a, b) => a > b ? a : b);
    final padding = 10.0;

    final first = sorted.first;
    final maxItem = sorted.reduce(
      (a, b) => a.angleValue >= b.angleValue ? a : b,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('柔韧性趋势追踪')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '客户：${first.customerName} | 评估关节：${first.jointTag}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 240,
              child: LineChart(
                LineChartData(
                  minY: (minY - padding).clamp(0, double.infinity),
                  maxY: maxY + padding,
                  gridData: const FlGridData(show: true),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toInt()}°',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= sorted.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              dateFormat.format(sorted[index].createdAt),
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: AppColors.primary,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.primary.withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '选中记录明细（按时间正序排列）',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            ...sorted.reversed.map((item) {
              final isMax = item.id == maxItem.id;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  '• ${detailFormat.format(item.createdAt)}  --  '
                  '${item.angleValue.toStringAsFixed(1)}°'
                  '${isMax ? ' (最高值)' : ''}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
