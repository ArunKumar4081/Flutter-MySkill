import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'full_video_page.dart';

class CourseVideosPage extends StatelessWidget {
  final String courseId;
  final String courseTitle;

  const CourseVideosPage({
    super.key,
    required this.courseId,
    required this.courseTitle,
  });

  //  SAFE STRING HELPER
  String safe(dynamic v) {
    if (v == null) return '';
    return v.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(courseTitle),
        backgroundColor: Colors.purple,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('videos')
            .where('courseId', isEqualTo: courseId)
            .where('isPublished', isEqualTo: true)
            .orderBy('order')
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snap.hasData || snap.data!.docs.isEmpty) {
            return const Center(child: Text("No videos yet"));
          }

          final docs = snap.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              // FIRESTORE MAP
              final v =
              Map<String, dynamic>.from(docs[index].data() as Map);

              final title = safe(v['title']);
              final duration = safe(v['duration']);
              final videoUrl = safe(v['mainVideoUrl']);

              final hasVideo = videoUrl.startsWith("http");

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: Icon(
                    hasVideo ? Icons.play_circle : Icons.lock,
                    color: hasVideo ? Colors.purple : Colors.grey,
                    size: 32,
                  ),
                  title: Text(
                    title.isEmpty ? "Untitled Lesson" : title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    "Duration: ${duration.isEmpty ? '--' : duration}",
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    if (!hasVideo) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Video not available"),
                        ),
                      );
                      return;
                    }

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FullVideoPage(
                          videoUrl: videoUrl,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
