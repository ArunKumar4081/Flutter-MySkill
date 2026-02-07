import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/free_video_card.dart';
import 'free_video_watch_page.dart';

class FreeVideosPage extends StatefulWidget {
  final String goalTitle;

  const FreeVideosPage({
    super.key,
    required this.goalTitle,
  });

  @override
  State<FreeVideosPage> createState() => _FreeVideosPageState();
}

class _FreeVideosPageState extends State<FreeVideosPage> {
  String _search = "";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF9F9FF),
      appBar: AppBar(
        title: Text("Free - ${widget.goalTitle}"),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Search free videos...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
              onChanged: (value) {
                setState(() => _search = value.toLowerCase());
              },
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('videos')
                  .where('goal', isEqualTo: widget.goalTitle.trim())
                  .where('isFree', isEqualTo: true)
                  .where('isDeleted', isEqualTo: false)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snap.hasData || snap.data!.docs.isEmpty) {
                  return const Center(child: Text("No free videos yet."));
                }

                final filteredDocs = snap.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;

                  final title =
                  (data['title'] ?? '').toString().toLowerCase();
                  final teacher =
                  (data['teacherName'] ?? '').toString().toLowerCase();
                  final subtitle =
                  (data['subtitle'] ?? '').toString().toLowerCase();

                  return title.contains(_search) ||
                      teacher.contains(_search) ||
                      subtitle.contains(_search);
                }).toList();

                if (filteredDocs.isEmpty) {
                  return const Center(child: Text("No matching videos."));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  itemCount: filteredDocs.length,
                  itemBuilder: (_, i) {
                    final data =
                    filteredDocs[i].data() as Map<String, dynamic>;

                    return FreeVideoCard(
                      title: data['title'] ?? '',
                      teacher: data['teacherName'] ?? '',
                      thumbnailUrl: data['thumbnailUrl'] ?? '',
                      description: data['description'] ?? '',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FreeVideoWatchPage(
                              title: data['title'] ?? '',
                              teacherName:
                              data['teacherName'] ?? '',
                              description:
                              data['description'] ?? '',
                              mainVideoUrl:
                              data['mainVideoUrl'] ?? '',
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
