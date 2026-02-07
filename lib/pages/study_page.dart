import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

import '../widgets/video_card.dart';
import 'video_detail_page.dart';
import 'free_video_watch_page.dart';

class StudyPage extends StatefulWidget {
  const StudyPage({super.key});

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  String _search = "";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF9F9FF),
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            _searchBar(),
            Expanded(child: _videoList()),
          ],
        ),
      ),
    );
  }


  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Icon(Icons.menu),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Select Goal / Class",
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  Icon(Icons.arrow_forward_ios, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        decoration: InputDecoration(
          hintText: "Search videos...",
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
    );
  }


  Widget _videoList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('videos')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snap.data!.docs;

        if (docs.isEmpty) {
          return const Center(child: Text("No videos available"));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final data = docs[i].data() as Map<String, dynamic>;
            return _storageAwareVideo(data);
          },
        );
      },
    );
  }


  // STORAGE-AWARE VIDEO FILTER

  Widget _storageAwareVideo(Map<String, dynamic> data) {
    final title = (data["title"] ?? "").toString().toLowerCase();
    final teacher = (data["teacherName"] ?? "").toString().toLowerCase();
    final subtitle = (data["subtitle"] ?? "").toString().toLowerCase();

    if (!title.contains(_search) &&
        !teacher.contains(_search) &&
        !subtitle.contains(_search)) {
      return const SizedBox.shrink();
    }

    return FutureBuilder<bool>(
      future: _videoExists(data),
      builder: (_, snap) {
        if (!snap.hasData || snap.data == false) {
          return const SizedBox.shrink(); // hide ghost videos
        }

        return VideoCard(
          title: data["title"] ?? "Untitled",
          teacher: data["teacherName"] ?? "",
          description: data["description"] ?? "",
          thumbnailUrl: data["thumbnailUrl"] ?? "",
          onTap: () {
            if (data["isFree"] == true) {
              //  FREE VIDEO
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FreeVideoWatchPage(
                    title: data['title'] ?? '',
                    teacherName: data['teacherName'] ?? '',
                    description: data['description'] ?? '',
                    mainVideoUrl: data['mainVideoUrl'] ?? '',
                  ),
                ),
              );
            } else {
              //  PAID  DEMO FIRST
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => VideoDetailPage(videoData: data),
                ),
              );
            }
          },
        );

      },
    );
  }


  // STORAGE CHECK LOGIC
  Future<bool> _videoExists(Map<String, dynamic> data) async {
    final mainUrl = data['mainVideoUrl'];
    final demoUrls = List<String>.from(data['demoVideos'] ?? []);

    // FREE video → main must exist
    if (data['isFree'] == true) {
      return await _fileExists(mainUrl);
    }

    // PAID video → at least ONE demo must exist
    for (final url in demoUrls) {
      if (await _fileExists(url)) return true;
    }

    return false;
  }

  Future<bool> _fileExists(String? url) async {
    if (url == null || !url.startsWith("http")) return false;
    try {
      await FirebaseStorage.instance.refFromURL(url).getMetadata();
      return true;
    } catch (_) {
      return false;
    }
  }
}
