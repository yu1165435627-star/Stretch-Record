import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../core/utils/coordinate_helper.dart';
import '../models/measurement_model.dart';
import 'measurement_canvas_painter.dart';

class MeasurementThumbnail extends StatefulWidget {
  const MeasurementThumbnail({
    super.key,
    required this.measurement,
    this.fit = BoxFit.cover,
  });

  final MeasurementModel measurement;
  final BoxFit fit;

  @override
  State<MeasurementThumbnail> createState() => _MeasurementThumbnailState();
}

class _MeasurementThumbnailState extends State<MeasurementThumbnail> {
  ImageStream? _imageStream;
  ImageInfo? _imageInfo;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(covariant MeasurementThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.measurement.imageUrl != widget.measurement.imageUrl) {
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    final ImageProvider provider;
    if (widget.measurement.isRemoteImage) {
      provider = NetworkImage(widget.measurement.imageUrl);
    } else {
      final file = File(widget.measurement.imageUrl);
      if (!file.existsSync()) return;
      provider = FileImage(file);
    }

    _imageStream = provider.resolve(const ImageConfiguration());
    _imageStream!.addListener(
      ImageStreamListener((info, _) {
        if (mounted) setState(() => _imageInfo = info);
      }),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  Widget _buildBrokenImage() {
    return Container(
      color: Colors.grey.shade300,
      child: const Icon(Icons.broken_image, color: Colors.grey),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.measurement;
    final normalizedPoints = [
      Offset(m.pointStartX, m.pointStartY),
      Offset(m.pointCenterX, m.pointCenterY),
      Offset(m.pointEndX, m.pointEndY),
    ];

    Widget imageWidget;
    if (m.isRemoteImage) {
      imageWidget = Image.network(
        m.imageUrl,
        fit: widget.fit,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (_, _, _) => _buildBrokenImage(),
      );
    } else {
      final file = File(m.imageUrl);
      if (!file.existsSync()) {
        return _buildBrokenImage();
      }
      imageWidget = Image.file(file, fit: widget.fit);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        ImageDisplayRect? display;
        if (_imageInfo != null) {
          display = CoordinateHelper.computeDisplayRect(
            containerSize: Size(constraints.maxWidth, constraints.maxHeight),
            imageWidth: _imageInfo!.image.width.toDouble(),
            imageHeight: _imageInfo!.image.height.toDouble(),
          );
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            imageWidget,
            if (display != null)
              CustomPaint(
                painter: MeasurementCanvasPainter(
                  display: display,
                  normalizedPoints: normalizedPoints,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 下载远程图片到临时文件，供编辑画布使用
Future<String?> downloadImageToTempFile(String imageUrl) async {
  try {
    final response = await http.get(Uri.parse(imageUrl));
    if (response.statusCode != 200) return null;

    final tempDir = Directory.systemTemp;
    final file = File(
      '${tempDir.path}/bodyflex_edit_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await file.writeAsBytes(response.bodyBytes);
    return file.path;
  } catch (_) {
    return null;
  }
}
