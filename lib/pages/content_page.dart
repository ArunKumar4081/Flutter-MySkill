import 'dart:io' show Directory;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import 'video_detail_page.dart';

class ContentPage extends StatefulWidget {
  const ContentPage({super.key});

  @override
  State<ContentPage> createState() => _ContentPageState();
}

class _ContentPageState extends State<ContentPage> {
  int selectedIndex = 0;
  final tabs = ["Videos", "Shorts", "Live"];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Account"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              "Channel content",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),

          //  TABS
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: List.generate(tabs.length, (index) {
                final selected = selectedIndex == index;

                return GestureDetector(
                  onTap: () => setState(() => selectedIndex = index),
                  child: Container(
                    margin: const EdgeInsets.only(right: 24),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 3,
                          color: selected ? Colors.black : Colors.transparent,
                        ),
                      ),
                    ),
                    child: Text(
                      tabs[index],
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                        selected ? FontWeight.bold : FontWeight.w500,
                        color: selected ? Colors.black : Colors.grey,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),

          const Divider(height: 1),

          Expanded(
            child: selectedIndex == 0
                ? _userVideos()
                : const Center(
              child: Text(
                "Coming soon",
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ),
        ],
      ),
    );
  }


  //  VIDEOS TAB

  Widget _userVideos() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      return const Center(child: Text("Please login"));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("videos")
          .where("userId", isEqualTo: userId)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snap.hasData || snap.data!.docs.isEmpty) {
          return const Center(child: Text("No videos uploaded yet"));
        }


        final docs = snap.data!.docs;

        if (docs.isEmpty) {
          return const Center(child: Text("No videos uploaded yet"));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final data = docs[i].data() as Map<String, dynamic>;
            data["id"] = docs[i].id;

            return _storageAwareTile(data);
          },
        );
      },
    );
  }


  // HIDE VIDEO IF STORAGE FILE DOES NOT EXIST

  Widget _storageAwareTile(Map<String, dynamic> data) {
    final url = data["mainVideoUrl"];

    if (url == null || !url.toString().startsWith("http")) {
      return const SizedBox.shrink();
    }

    return FutureBuilder<bool>(
      future: _storageExists(url),
      builder: (_, snap) {
        if (!snap.hasData) {
          return const SizedBox.shrink();
        }

        if (snap.data == false) {

          return const SizedBox.shrink();
        }
        return _videoTile(data);
      },
    );
  }

  //  STORAGE CHECK

  Future<bool> _storageExists(String url) async {
    try {
      await FirebaseStorage.instance.refFromURL(url).getMetadata();
      return true;
    } catch (_) {
      return false;
    }
  }
  Future<void> deleteVideo({
    required String videoId,
    required String mainVideoUrl,
    required List<String> demoUrls,
  }) async {

    // Delete Firestore document (THIS CONTROLS UI)
    await FirebaseFirestore.instance
        .collection('videos')
        .doc(videoId)
        .delete();

    //  Delete main video
    if (mainVideoUrl.isNotEmpty) {
      await FirebaseStorage.instance
          .refFromURL(mainVideoUrl)
          .delete();
    }

    //  Delete demo videos
    for (final url in demoUrls) {
      if (url.isNotEmpty) {
        await FirebaseStorage.instance
            .refFromURL(url)
            .delete();
      }
    }
  }



  //  VIDEO TILE

  Widget _videoTile(Map<String, dynamic> data) {
    final title = (data["title"] ?? "Untitled").toString();
    final price = (data["price"] as num?)?.toInt() ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => VideoDetailPage(videoData: data),
                ),
              );
            },
            child: Container(
              height: 72,
              width: 120,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.play_circle_fill,
                size: 40,
                color: Colors.white,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  price == 0 ? "FREE" : "₹$price",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: price == 0 ? Colors.green : Colors.black,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => _confirmDelete(data),
          ),
        ],
      ),
    );
  }


  // DELETE LOGIC

  Future<void> _confirmDelete(Map<String, dynamic> data) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete video"),
        content: const Text("This cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await deleteVideo(
        videoId: data["id"],
        mainVideoUrl: data["mainVideoUrl"] ?? '',
        demoUrls:
        (data["demoVideos"] as List?)?.cast<String>() ?? [],
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Video deleted")));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Delete failed: $e")));
    }

  }

  Future<void> _deleteFromStorage(String? url) async {
    if (url == null || url.isEmpty) return;
    try {
      await FirebaseStorage.instance.refFromURL(url).delete();
    } catch (_) {}
  }
}
