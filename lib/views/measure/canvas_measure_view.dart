import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/app_config.dart';
import '../../core/services/customer_service.dart';
import '../../core/services/joint_tag_service.dart';
import '../../core/services/measurement_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/angle_calculator.dart';
import '../../core/utils/coordinate_helper.dart';
import '../../models/measurement_model.dart';
import '../../widgets/measurement_canvas_painter.dart';
import '../../widgets/workflow_step_bar.dart';

class CanvasMeasureView extends StatefulWidget {
  const CanvasMeasureView({
    super.key,
    this.localImagePath,
    this.imageUrl,
    this.initialCustomerName,
    this.initialJointTag,
    this.editingMeasurement,
  }) : assert(
          localImagePath != null || imageUrl != null,
          '必须提供 localImagePath 或 imageUrl',
        );

  final String? localImagePath;
  final String? imageUrl;
  final String? initialCustomerName;
  final String? initialJointTag;
  final MeasurementModel? editingMeasurement;

  bool get isEditing => editingMeasurement != null;

  @override
  State<CanvasMeasureView> createState() => _CanvasMeasureViewState();
}

class _CanvasMeasureViewState extends State<CanvasMeasureView> {
  final _customerController = TextEditingController();
  final _jointController = TextEditingController();
  final _remarkController = TextEditingController();

  List<Offset> _normalizedPoints = [];
  List<String> _customerNames = [];
  ImageDisplayRect? _display;
  ui.Image? _image;
  int? _draggingIndex;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _customerController.text = widget.initialCustomerName ?? '';
    _jointController.text = widget.initialJointTag ?? '';

    final editing = widget.editingMeasurement;
    if (editing != null) {
      _customerController.text = editing.customerName;
      _jointController.text = editing.jointTag;
      _remarkController.text = editing.remark;
      _normalizedPoints = [
        Offset(editing.pointStartX, editing.pointStartY),
        Offset(editing.pointCenterX, editing.pointCenterY),
        Offset(editing.pointEndX, editing.pointEndY),
      ];
    }

    _loadCustomerNames();
    _loadImage();
  }

  Future<void> _loadCustomerNames() async {
    final names = await CustomerService.instance.getNamesForAutocomplete();
    if (mounted) setState(() => _customerNames = names);
  }

  @override
  void dispose() {
    _customerController.dispose();
    _jointController.dispose();
    _remarkController.dispose();
    super.dispose();
  }

  Future<void> _loadImage() async {
    late List<int> bytes;
    if (widget.localImagePath != null) {
      bytes = await File(widget.localImagePath!).readAsBytes();
    } else {
      final response = await http.get(Uri.parse(widget.imageUrl!));
      if (response.statusCode != 200) return;
      bytes = response.bodyBytes;
    }

    final codec = await ui.instantiateImageCodec(Uint8List.fromList(bytes));
    final frame = await codec.getNextFrame();
    if (mounted) setState(() => _image = frame.image);
  }

  double? get _currentAngle {
    if (_normalizedPoints.length < 3 || _display == null) return null;
    final pts = _normalizedPoints
        .map((p) => CoordinateHelper.normalizedToScreen(p, _display!))
        .toList();
    return AngleCalculator.calculateAngle(pts[0], pts[1], pts[2]);
  }

  void _onTapDown(TapDownDetails details) {
    if (_display == null || _normalizedPoints.length >= 3) return;
    final normalized = CoordinateHelper.screenToNormalized(
      details.localPosition,
      _display!,
    );
    if (normalized == null) return;
    setState(() => _normalizedPoints = [..._normalizedPoints, normalized]);
  }

  void _onPanStart(DragStartDetails details) {
    if (_display == null || _normalizedPoints.isEmpty) return;
    final index = _findNearestPointIndex(details.localPosition);
    if (index != null) setState(() => _draggingIndex = index);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_draggingIndex == null || _display == null) return;
    final normalized = CoordinateHelper.screenToNormalized(
      details.localPosition,
      _display!,
    );
    if (normalized == null) return;
    setState(() {
      _normalizedPoints = List.from(_normalizedPoints)
        ..[_draggingIndex!] = normalized;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() => _draggingIndex = null);
  }

  int? _findNearestPointIndex(Offset position) {
    if (_display == null) return null;
    const threshold = 25.0;
    for (var i = 0; i < _normalizedPoints.length; i++) {
      final screen = CoordinateHelper.normalizedToScreen(
        _normalizedPoints[i],
        _display!,
      );
      if ((screen - position).distance < threshold) return i;
    }
    return null;
  }

  void _clearPoints() {
    setState(() => _normalizedPoints = []);
  }

  Future<void> _showJointPicker() async {
    final tags = JointTagService.instance.getTagNames();
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '选择关节预设',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            ...tags.map(
              (tag) => ListTile(
                title: Text(tag),
                onTap: () => Navigator.pop(ctx, tag),
              ),
            ),
          ],
        ),
      ),
    );
    if (selected != null) {
      setState(() => _jointController.text = selected);
    }
  }

  Future<void> _save() async {
    if (_normalizedPoints.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先完成 3 个点的标记')),
      );
      return;
    }
    if (_customerController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写客户姓名')),
      );
      return;
    }
    if (_jointController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写关节标签')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final angle = _currentAngle ?? 0;
      await CustomerService.instance.ensureCustomerExists(
        _customerController.text,
      );

      final angleValue = double.parse(angle.toStringAsFixed(1));
      final startX = _normalizedPoints[0].dx;
      final startY = _normalizedPoints[0].dy;
      final centerX = _normalizedPoints[1].dx;
      final centerY = _normalizedPoints[1].dy;
      final endX = _normalizedPoints[2].dx;
      final endY = _normalizedPoints[2].dy;

      if (widget.isEditing) {
        await MeasurementService.instance.update(
          existing: widget.editingMeasurement!,
          customerName: _customerController.text,
          jointTag: _jointController.text,
          angleValue: angleValue,
          pointStartX: startX,
          pointStartY: startY,
          pointCenterX: centerX,
          pointCenterY: centerY,
          pointEndX: endX,
          pointEndY: endY,
          remark: _remarkController.text,
          newLocalImagePath: widget.localImagePath,
        );
      } else {
        await MeasurementService.instance.save(
          tempImagePath: widget.localImagePath!,
          customerName: _customerController.text,
          jointTag: _jointController.text,
          angleValue: angleValue,
          pointStartX: startX,
          pointStartY: startY,
          pointCenterX: centerX,
          pointCenterY: centerY,
          pointEndX: endX,
          pointEndY: endY,
          remark: _remarkController.text,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('保存失败：$e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildImageWidget() {
    if (widget.localImagePath != null) {
      return Image.file(
        File(widget.localImagePath!),
        fit: BoxFit.contain,
      );
    }
    return Image.network(
      widget.imageUrl!,
      fit: BoxFit.contain,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(child: CircularProgressIndicator());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final completedSteps = _normalizedPoints.length.clamp(0, 3);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? '编辑测量' : '角度测量'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: WorkflowStepBar(completedSteps: completedSteps),
          ),
          if (_normalizedPoints.length == 3)
            Container(
              width: double.infinity,
              color: AppColors.success.withValues(alpha: 0.15),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.success, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '角度已测量！${_currentAngle?.toStringAsFixed(1) ?? ''}° 填写详情并保存。',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (_image == null) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  _display = CoordinateHelper.computeDisplayRect(
                    containerSize: Size(constraints.maxWidth, constraints.maxHeight),
                    imageWidth: _image!.width.toDouble(),
                    imageHeight: _image!.height.toDouble(),
                  );

                  return GestureDetector(
                    onTapDown: _onTapDown,
                    onPanStart: _onPanStart,
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _buildImageWidget(),
                        ),
                        CustomPaint(
                          painter: MeasurementCanvasPainter(
                            display: _display!,
                            normalizedPoints: _normalizedPoints,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text('点: ${_normalizedPoints.length}/3'),
                const Spacer(),
                TextButton.icon(
                  onPressed: _clearPoints,
                  icon: const Icon(Icons.replay, size: 18),
                  label: const Text('清除点'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Autocomplete<String>(
              initialValue: TextEditingValue(text: _customerController.text),
              optionsBuilder: (value) {
                if (value.text.isEmpty) return _customerNames;
                return _customerNames.where(
                  (n) => n.toLowerCase().contains(value.text.toLowerCase()),
                );
              },
              onSelected: (v) => _customerController.text = v,
              fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                if (controller.text.isEmpty && _customerController.text.isNotEmpty) {
                  controller.text = _customerController.text;
                }
                controller.addListener(() {
                  _customerController.text = controller.text;
                });
                return TextField(
                  controller: controller,
                  focusNode: focusNode,
                  decoration: const InputDecoration(
                    labelText: '人员',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _jointController,
                    decoration: const InputDecoration(
                      labelText: '关节',
                      prefixIcon: Icon(Icons.accessibility_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _showJointPicker,
                  child: const Text('预设'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _remarkController,
              decoration: const InputDecoration(
                labelText: '备注',
                hintText: '输入客户当前对抗或疼痛表现...',
              ),
              maxLines: 2,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                AppConfig.cloudSyncEnabled ? '保存至云端' : '保存',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
