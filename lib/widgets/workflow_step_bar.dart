import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class WorkflowStepBar extends StatelessWidget {
  const WorkflowStepBar({
    super.key,
    required this.completedSteps,
    this.steps = const ['起点', '中心', '终点', '完成'],
  });

  final int completedSteps;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          _StepItem(
            label: steps[i],
            isCompleted: i < completedSteps,
            isActive: i == completedSteps,
          ),
          if (i < steps.length - 1)
            Expanded(
              child: Container(
                height: 2,
                color: i < completedSteps
                    ? AppColors.success
                    : Colors.grey.shade300,
              ),
            ),
        ],
      ],
    );
  }
}

class _StepItem extends StatelessWidget {
  const _StepItem({
    required this.label,
    required this.isCompleted,
    required this.isActive,
  });

  final String label;
  final bool isCompleted;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isCompleted
        ? AppColors.success
        : isActive
            ? AppColors.primary
            : AppColors.textSecondary;

    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted ? AppColors.success : Colors.transparent,
            border: Border.all(color: color, width: 2),
          ),
          child: isCompleted
              ? const Icon(Icons.check, size: 16, color: Colors.white)
              : Center(
                  child: Text(
                    label == '完成' ? '4' : '${_stepNumber(label)}',
                    style: TextStyle(fontSize: 12, color: color),
                  ),
                ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: color),
        ),
      ],
    );
  }

  int _stepNumber(String label) {
    switch (label) {
      case '起点':
        return 1;
      case '中心':
        return 2;
      case '终点':
        return 3;
      default:
        return 4;
    }
  }
}
