import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../models/measurement_model.dart';
import '../../widgets/measurement_thumbnail.dart';

class CompareView extends StatelessWidget {
  const CompareView({super.key, required this.items});

  final List<MeasurementModel> items;

  @override
  Widget build(BuildContext context) {
    if (items.length != 2) {
      return const Scaffold(
        body: Center(child: Text('需要选择 2 条记录进行对比')),
      );
    }

    final first = items[0];
    final second = items[1];
    final diff = second.angleValue - first.angleValue;
    final dateFormat = DateFormat('yyyy/MM/dd HH:mm');
    final isLandscape = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      appBar: AppBar(title: const Text('对比结果')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '客户：${first.customerName} | 评估关节：${first.jointTag}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            if (isLandscape)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _ComparePanel(item: first, dateFormat: dateFormat, label: '第一次测试')),
                  const SizedBox(width: 12),
                  Expanded(child: _ComparePanel(item: second, dateFormat: dateFormat, label: '第二次测试')),
                ],
              )
            else ...[
              _ComparePanel(item: first, dateFormat: dateFormat, label: '第一次测试'),
              const SizedBox(height: 12),
              _ComparePanel(item: second, dateFormat: dateFormat, label: '第二次测试'),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.quickCardBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lightbulb_outline, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        '柔韧性分析',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '关节角度由 ${first.angleValue.toStringAsFixed(1)}° '
                    '${diff >= 0 ? '改善至' : '变化至'} ${second.angleValue.toStringAsFixed(1)}°',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    diff >= 0
                        ? '本次拉伸后，角度显著提升了 ${diff.abs().toStringAsFixed(1)}°！'
                        : '角度变化了 ${diff.abs().toStringAsFixed(1)}°。',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComparePanel extends StatelessWidget {
  const _ComparePanel({
    required this.item,
    required this.dateFormat,
    required this.label,
  });

  final MeasurementModel item;
  final DateFormat dateFormat;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(
          dateFormat.format(item.createdAt),
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 1,
            child: MeasurementThumbnail(measurement: item, fit: BoxFit.contain),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${item.angleValue.toStringAsFixed(1)}°',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}
