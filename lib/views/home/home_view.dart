import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/services/measurement_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/measurement_model.dart';
import '../../widgets/action_button_card.dart';
import '../camera/camera_view.dart';
import '../measure/canvas_measure_view.dart';
import '../video/video_frame_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key, this.onMeasurementSaved});

  final VoidCallback? onMeasurementSaved;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _picker = ImagePicker();
  MeasurementModel? _latest;

  @override
  void initState() {
    super.initState();
    _loadLatest();
  }

  Future<void> _loadLatest() async {
    final latest =
        await MeasurementService.instance.fetchLatestForCurrentTherapist();
    if (mounted) {
      setState(() => _latest = latest);
    }
  }

  Future<void> _openMeasureWithImage(
    String imagePath, {
    String? customerName,
    String? jointTag,
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CanvasMeasureView(
          localImagePath: imagePath,
          initialCustomerName: customerName,
          initialJointTag: jointTag,
        ),
      ),
    );
    if (saved == true) {
      await _loadLatest();
      widget.onMeasurementSaved?.call();
    }
  }

  Future<void> _pickPhoto() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    await _openMeasureWithImage(file.path);
  }

  Future<void> _openCamera() async {
    final path = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const CameraView()),
    );
    if (path != null && mounted) {
      await _openMeasureWithImage(path);
    }
  }

  Future<void> _pickVideo() async {
    final file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null || !mounted) return;

    final framePath = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => VideoFrameView(videoPath: file.path),
      ),
    );
    if (framePath != null && mounted) {
      await _openMeasureWithImage(framePath);
    }
  }

  void _repeatLast() {
    final latest = _latest;
    if (latest == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('暂无历史记录可重复')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已预填：${latest.customerName} - ${latest.jointTag}，请选择图像来源'),
      ),
    );
    _showRepeatSourcePicker(latest.customerName, latest.jointTag);
  }

  void _showRepeatSourcePicker(String customerName, String jointTag) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
              title: const Text('拍照进行测量'),
              onTap: () async {
                Navigator.pop(ctx);
                final path = await Navigator.of(context).push<String>(
                  MaterialPageRoute(builder: (_) => const CameraView()),
                );
                if (path != null && mounted) {
                  await _openMeasureWithImage(
                    path,
                    customerName: customerName,
                    jointTag: jointTag,
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.image_outlined, color: AppColors.success),
              title: const Text('选择照片进行测量'),
              onTap: () async {
                Navigator.pop(ctx);
                final file = await _picker.pickImage(source: ImageSource.gallery);
                if (file != null && mounted) {
                  await _openMeasureWithImage(
                    file.path,
                    customerName: customerName,
                    jointTag: jointTag,
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam_outlined, color: AppColors.video),
              title: const Text('从视频中选择'),
              onTap: () async {
                Navigator.pop(ctx);
                final file = await _picker.pickVideo(source: ImageSource.gallery);
                if (file == null || !mounted) return;
                final framePath = await Navigator.of(context).push<String>(
                  MaterialPageRoute(
                    builder: (_) => VideoFrameView(videoPath: file.path),
                  ),
                );
                if (framePath != null && mounted) {
                  await _openMeasureWithImage(
                    framePath,
                    customerName: customerName,
                    jointTag: jointTag,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final latest = _latest;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              const Icon(Icons.accessibility_new, size: 40, color: AppColors.primary),
              const Text(
                '测量',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const Text(
                '角度测量',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '从照片测量关节角度',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              ActionButtonCard(
                label: '拍照进行测量',
                color: AppColors.primary,
                icon: Icons.camera_alt_outlined,
                onTap: _openCamera,
              ),
              ActionButtonCard(
                label: '选择照片进行测量',
                color: AppColors.success,
                icon: Icons.image_outlined,
                onTap: _pickPhoto,
              ),
              ActionButtonCard(
                label: '从视频中选择',
                color: AppColors.video,
                icon: Icons.videocam_outlined,
                onTap: _pickVideo,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _GuideStep(number: '1', label: '获取照片'),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward, size: 16, color: AppColors.textSecondary),
                  ),
                  _GuideStep(number: '2', label: '标记点'),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward, size: 16, color: AppColors.textSecondary),
                  ),
                  _GuideStep(number: '3', label: '获取结果'),
                ],
              ),
              const SizedBox(height: 24),
              const Row(
                children: [
                  Icon(Icons.bolt_outlined, size: 18, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text(
                    '快速测量',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Material(
                color: AppColors.quickCardBg,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: _repeatLast,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.replay, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: latest != null
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '重复上次',
                                      style: TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      '人物：${latest.customerName}  关节：${latest.jointTag}',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                )
                              : const Text(
                                  '重复上次',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  const _GuideStep({required this.number, required this.label});

  final String number;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.primary.withValues(alpha: 0.15),
          child: Text(
            number,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }
}
