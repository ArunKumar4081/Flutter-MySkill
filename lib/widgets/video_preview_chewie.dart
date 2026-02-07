// lib/widgets/video_preview_chewie.dart
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

class VideoPreviewChewie extends StatefulWidget {
  final String videoUrl;

  const VideoPreviewChewie({
    super.key,
    required this.videoUrl,
  });

  @override
  State<VideoPreviewChewie> createState() => _VideoPreviewChewieState();
}

class _VideoPreviewChewieState extends State<VideoPreviewChewie>
    with AutomaticKeepAliveClientMixin {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      _videoController = VideoPlayerController.networkUrl(
        Uri.parse(widget.videoUrl),
      );

      await _videoController!.initialize();

      if (!mounted) return;

      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: false,
        looping: false,
        allowPlaybackSpeedChanging: true,
        showControls: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: Colors.red,
          bufferedColor: Colors.grey,
          handleColor: Colors.redAccent,
        ),
      );

      setState(() {});
    } catch (e) {
      _error = true;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_error) {
      return _errorView();
    }

    if (_chewieController == null ||
        !_videoController!.value.isInitialized) {
      return const AspectRatio(
        aspectRatio: 16 / 9,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return AspectRatio(
      aspectRatio: _videoController!.value.aspectRatio,
      child: Chewie(controller: _chewieController!),
    );
  }

  Widget _errorView() {
    return const AspectRatio(
      aspectRatio: 16 / 9,
      child: Center(
        child: Icon(Icons.error, size: 40, color: Colors.red),
      ),
    );
  }
}
