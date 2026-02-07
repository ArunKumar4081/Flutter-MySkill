import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/video_card.dart';
import 'free_video_watch_page.dart';
import 'demo_playlist_page.dart';
import 'download_manager_page.dart';
import '../services/download_service.dart';

class ClassVideosPage extends StatefulWidget {
  final String goal;
  final String subtitle;

  const ClassVideosPage({
    super.key,
    required this.goal,
    required this.subtitle,
  });

  @override
  State<ClassVideosPage> createState() => _ClassVideosPageState();
}

class _ClassVideosPageState extends State<ClassVideosPage> {
  String _search = "";
  String _uploaderNames = "";
  final TextEditingController _searchController = TextEditingController();


  // SAFE STRING
  String safe(dynamic v) {
    if (v == null) return '';
    return v.toString().trim();
  }


  void _downloadVideo(Map<String, dynamic> d, String videoId) {
    final isFree = d['isFree'] == true;

    if (!isFree) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Buy this course to download")),
      );
      return;
    }

    final url = safe(d['mainVideoUrl']);
    if (!url.startsWith("http")) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid video URL")),
      );
      return;
    }

    DownloadService.download(
      context: context,
      url: url,
      title: safe(d['title']),
      id: videoId,
      thumbnailUrl: safe(d['thumbnailUrl']),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF9F9FF),
      appBar: AppBar(
        title: Text("${widget.goal} • ${widget.subtitle}"),
        backgroundColor: Colors.purple,
      ),
      body: Column(
        children: [
          // SEARCH BAR
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search videos...",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _search = "");
                  },
                )
                    : null,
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

          const SizedBox(height: 12),

          // VIDEO LIST
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('videos')
                  .where('goal', isEqualTo: widget.goal.trim())
                  .where('subtitle', isEqualTo: widget.subtitle.trim())
                  .where('isDeleted', isEqualTo: false)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snap.hasData || snap.data!.docs.isEmpty) {
                  return const Center(child: Text("No videos available"));
                }

                final docs = snap.data!.docs;

                final creators = <String>{};

                for (final doc in docs) {
                  final d = Map<String, dynamic>.from(doc.data() as Map);

                  // userId contains gmail
                  final email = safe(d['userId']);

                  if (email.isNotEmpty) creators.add(email);
                }
                final newNames = creators.join(", ");

                if (newNames != _uploaderNames) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    setState(() {
                      _uploaderNames = newNames;
                    });
                  });
                }

                final filtered = docs.where((doc) {
                  final d =
                  Map<String, dynamic>.from(doc.data() as Map);

                  final title = safe(d['title']).toLowerCase();
                  final teacher = safe(d['teacherName']).toLowerCase();
                  final desc = safe(d['description']).toLowerCase();

                  return title.contains(_search) ||
                      teacher.contains(_search) ||
                      desc.contains(_search);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text("No videos available"),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,

                  itemBuilder: (_, i) {
                    final doc = filtered[i];
                    final d = Map<String, dynamic>.from(doc.data() as Map);

                    final hasMainVideo = safe(d['mainVideoUrl']).isNotEmpty;
                    final demoList = (d['demoVideos'] as List?)?.cast<String>() ?? [];

                    if (!hasMainVideo && demoList.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    return Stack(
                      children: [
                        VideoCard(
                          title: safe(d['title']),
                          teacher: safe(d['teacherName']),
                          description: safe(d['description']),
                          thumbnailUrl: safe(d['thumbnailUrl']),
                          onTap: () async {
                            final isFree = d['isFree'] == true;

                            if (isFree) {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FreeVideoWatchPage(
                                    title: safe(d['title']),
                                    teacherName: safe(d['teacherName']),
                                    description: safe(d['description']),
                                    mainVideoUrl: safe(d['mainVideoUrl']),
                                  ),
                                ),
                              );

                              _searchController.clear();
                              setState(() => _search = "");
                              return;
                            }

                            if (demoList.isNotEmpty) {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DemoPlaylistPage(
                                    videoId: doc.id,
                                    videoData: d,
                                  ),
                                ),
                              );

                              _searchController.clear();
                              setState(() => _search = "");
                            }
                          },
                        ),

                        // DOWNLOAD BUTTON OVERLAY
                        Positioned(
                          top: 10,
                          right: 10,
                          child: CircleAvatar(
                            backgroundColor: Colors.white,
                            child: IconButton(
                              icon: Icon(
                                Icons.download,
                                color: d['isFree'] == true
                                    ? Colors.purple
                                    : Colors.grey,
                              ),
                              onPressed: () {
                                _downloadVideo(d, doc.id);
                              },
                            ),
                          ),
                        ),
                      ],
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
