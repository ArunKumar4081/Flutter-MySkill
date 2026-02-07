import 'package:flutter/material.dart';
import 'free_video_watch_page.dart';
import 'payment_page.dart';

class DemoPlaylistPage extends StatelessWidget {
  final String videoId;
  final Map<String, dynamic> videoData;

  const DemoPlaylistPage({
    super.key,
    required this.videoId,
    required this.videoData,
  });

  String safe(dynamic v) {
    if (v == null) return '';
    return v.toString().trim();
  }


  @override
  Widget build(BuildContext context) {

    final demos = (videoData['demoVideos'] as List?)
        ?.map((e) => safe(e))
        .where((e) => e.isNotEmpty)
        .toList() ??
        [];


    final hasMainVideo =
        (videoData['mainVideoUrl'] ?? '')
            .toString()
            .isNotEmpty;

    if (demos.isEmpty && !hasMainVideo) {
      return Scaffold(
        appBar: AppBar(title: const Text("Demo Videos")),
        body: const Center(
          child: Text("This course is no longer available"),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Demo Videos")),
      body: demos.isEmpty
          ? const Center(child: Text("No demo videos available"))
          : ListView.builder(
        itemCount: demos.length,
        itemBuilder: (_, i) {
          return ListTile(
            leading: const Icon(Icons.play_circle),
            title: Text("Demo ${i + 1}"),
            onTap: () {
              final url = safe(demos[i]);

              if (!url.startsWith("http")) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Demo video not available")),
                );
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FreeVideoWatchPage(
                    title: "Demo ${i + 1}",
                    teacherName: safe(videoData['teacherName']),
                    description: safe(videoData['description']),
                    mainVideoUrl: url,
                  ),
                ),
              );
            },


          );
        },
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: ElevatedButton(
          onPressed: hasMainVideo
              ? () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    PaymentPage(
                      videoId: videoId,
                      courseId: videoData['courseId'] ?? videoId, // or however you store it
                      title: videoData['title'] ?? '',
                      teacherName: videoData['teacherName'] ?? '',
                      price: (videoData['price'] is int)
                          ? videoData['price']
                          : int.tryParse(videoData['price']?.toString() ?? '0') ?? 0,
                      description: videoData['description'] ?? '',
                      mainVideoUrl: videoData['mainVideoUrl'] ?? '',
                    ),

              ),
            );
          }
              : null,
          child: const Text("Buy Full Course"),
        ),
      ),
    );
  }
}
