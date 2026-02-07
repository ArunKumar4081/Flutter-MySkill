import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

class FreeVideoWatchPage extends StatefulWidget {
  final String title;
  final String teacherName;
  final String description;
  final String mainVideoUrl;

  const FreeVideoWatchPage({
    super.key,
    required this.title,
    required this.teacherName,
    required this.description,
    required this.mainVideoUrl,
  });

  @override
  State<FreeVideoWatchPage> createState() => _FreeVideoWatchPageState();
}

class _FreeVideoWatchPageState extends State<FreeVideoWatchPage> {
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
      final url = widget.mainVideoUrl.trim();

      if (url.isEmpty || !url.startsWith("http")) {
        setState(() => _error = true);
        return;
      }

      _videoController =
          VideoPlayerController.networkUrl(Uri.parse(url));

      await _videoController!.initialize();

      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: true,
        looping: false,
        showControls: true,
        allowPlaybackSpeedChanging: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: Colors.purple,
          bufferedColor: Colors.grey,
          handleColor: Colors.purple,
          backgroundColor: Colors.black26,
        ),
      );

      setState(() {});
    } catch (e) {
      setState(() => _error = true);
    }
  }


  @override
  void dispose() {
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Video")),
      body: SingleChildScrollView(
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: _error
                  ? const Center(child: Text("Video not available"))
                  : _chewieController == null
                  ? const Center(child: CircularProgressIndicator())
                  : Chewie(controller: _chewieController!),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  Text(widget.teacherName,
                      style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  Text(widget.description),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
