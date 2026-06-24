import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/video_frame_capture.dart';

class VideoFrameView extends StatefulWidget {
  const VideoFrameView({super.key, required this.videoPath});

  final String videoPath;

  @override
  State<VideoFrameView> createState() => _VideoFrameViewState();
}

class _VideoFrameViewState extends State<VideoFrameView> {
  final _captureKey = GlobalKey();
  VideoPlayerController? _controller;
  bool _isExtracting = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    _controller = VideoPlayerController.file(File(widget.videoPath));
    await _controller!.initialize();
    _controller!.addListener(() {
      if (mounted) setState(() {});
    });
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _extractFrame() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    setState(() => _isExtracting = true);
    try {
      await _controller!.pause();
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final thumbPath = await VideoFrameCapture.captureFromRepaintBoundary(
        _captureKey,
      );
      if (!mounted) return;
      if (thumbPath != null) {
        Navigator.of(context).pop(thumbPath);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('截帧失败，请重试')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('截帧失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExtracting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final duration = controller.value.duration;
    final position = controller.value.position;
    final maxMs = duration.inMilliseconds.toDouble().clamp(1.0, double.infinity);

    return Scaffold(
      appBar: AppBar(
        title: const Text('选择视频帧'),
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        leadingWidth: 72,
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: RepaintBoundary(
                key: _captureKey,
                child: AspectRatio(
                  aspectRatio: controller.value.aspectRatio,
                  child: VideoPlayer(controller),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (controller.value.isPlaying) {
                      controller.pause();
                    } else {
                      controller.play();
                    }
                    setState(() {});
                  },
                  icon: Icon(
                    controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: position.inMilliseconds.toDouble().clamp(0.0, maxMs),
                    max: maxMs,
                    onChanged: (value) async {
                      await controller.seekTo(
                        Duration(milliseconds: value.toInt()),
                      );
                      setState(() {});
                    },
                  ),
                ),
                Text(_formatDuration(position)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton(
              onPressed: _isExtracting ? null : _extractFrame,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.video,
              ),
              child: _isExtracting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('就选这一帧，进入标记'),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
