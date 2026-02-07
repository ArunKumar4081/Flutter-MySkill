import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'payment_page.dart';

class YoutubeWatchPage extends StatefulWidget {
  final String title;
  final String teacherName;
  final String description;
  final String videoUrl;
  final bool isLocked;
  final Map<String, dynamic>? videoData;
  final String? videoId;

  const YoutubeWatchPage({
    super.key,
    required this.title,
    required this.teacherName,
    required this.description,
    required this.videoUrl,
    required this.isLocked,
    this.videoData,
    this.videoId,
  });

  @override
  State<YoutubeWatchPage> createState() => _YoutubeWatchPageState();
}

class _YoutubeWatchPageState extends State<YoutubeWatchPage> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();

    if (!widget.videoUrl.startsWith("http")) return;

    _controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.videoUrl),
    )..initialize().then((_) {
      if (mounted) setState(() {});
      _controller!.play();
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            //VIDEO PLAYER
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  _controller != null && _controller!.value.isInitialized
                      ? VideoPlayer(_controller!)
                      : const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),

                  if (widget.isLocked)
                    Container(
                      color: Colors.black54,
                      child: const Icon(
                        Icons.lock,
                        color: Colors.white,
                        size: 64,
                      ),
                    ),
                ],
              ),
            ),

            if (_controller != null && _controller!.value.isInitialized)
              VideoProgressIndicator(
                _controller!,
                allowScrubbing: true,
                colors: VideoProgressColors(
                  playedColor: Colors.red,
                ),
              ),

            // ================= DETAILS =================
            Expanded(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.teacherName,
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    Text(widget.description),
                    const Spacer(),

                    // ================= BUY BUTTON =================
                    if (widget.isLocked && widget.videoData != null)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.purple,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () {
                            final data = widget.videoData!;
                            final courseId =
                            (data['courseId'] ?? widget.videoId ?? '').toString();

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PaymentPage(
                                  videoId: widget.videoId ?? '',
                                  courseId: courseId,
                                  title: (data['title'] ?? '').toString(),
                                  teacherName: (data['teacherName'] ?? '').toString(),
                                  price: (data['price'] is int)
                                      ? data['price']
                                      : int.tryParse(data['price']?.toString() ?? '0') ?? 0,
                                  description: (data['description'] ?? '').toString(),
                                  mainVideoUrl:
                                  (data['mainVideoUrl'] ?? '').toString(),
                                ),
                              ),
                            );
                          },

                          child: const Text(
                            "Buy Full Course",
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
