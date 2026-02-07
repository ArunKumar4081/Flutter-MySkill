// lib/pages/video_detail_page.dart
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../widgets/video_preview_chewie.dart';

Future<void> downloadFile(String url, String fileName) async {
  if (kIsWeb) throw "Download not supported on Web";

  final dir = await getApplicationDocumentsDirectory();
  final savePath = "${dir.path}/$fileName";

  await Dio().download(url, savePath);
}

class VideoDetailPage extends StatefulWidget {
  final Map<String, dynamic> videoData;

  const VideoDetailPage({super.key, required this.videoData});

  @override
  State<VideoDetailPage> createState() => _VideoDetailPageState();
}

class _VideoDetailPageState extends State<VideoDetailPage> {
  final String userId = FirebaseAuth.instance.currentUser!.uid;

  bool loading = true;
  bool isPurchased = false;
  bool isExpired = false;
  bool isOwner = false;
  DateTime? expiryDate;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final uploaderId = widget.videoData["userId"];
    isOwner = uploaderId == userId;

    if (isOwner) {
      isPurchased = true;
      loading = false;
      setState(() {});
      return;
    }

    await _loadPurchaseStatus();
    loading = false;
    setState(() {});
  }

  Future<void> _loadPurchaseStatus() async {
    final videoId = widget.videoData["id"];

    final doc = await FirebaseFirestore.instance
        .collection("purchases")
        .doc(userId)
        .collection("userPurchases")
        .doc(videoId)
        .get();

    if (!doc.exists) return;

    isPurchased = true;
    expiryDate = (doc["expiryDate"] as Timestamp).toDate();
    isExpired = DateTime.now().isAfter(expiryDate!);
  }

  Future<void> _buyVideo() async {
    final duration = widget.videoData["duration"];
    int days = duration == "12 Months"
        ? 365
        : duration == "6 Months"
        ? 180
        : 90;

    expiryDate = DateTime.now().add(Duration(days: days));

    await FirebaseFirestore.instance
        .collection("purchases")
        .doc(userId)
        .collection("userPurchases")
        .doc(widget.videoData["id"])
        .set({
      "expiryDate": expiryDate,
      "purchasedAt": Timestamp.now(),
      "duration": duration,
    });

    isPurchased = true;
    isExpired = false;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.videoData;

    return Scaffold(
      appBar: AppBar(title: Text(data["title"])),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : isExpired
          ? _expiredView()
          : _content(data),
    );
  }

  Widget _content(Map<String, dynamic> data) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data["title"],
              style:
              const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          _videoSection(data),

          if (isPurchased || isOwner)
            ElevatedButton.icon(
              icon: const Icon(Icons.download),
              label: const Text("Download"),
              onPressed: () async {
                await downloadFile(
                  data["mainVideoUrl"],
                  "${data["title"]}.mp4",
                );
              },
            ),

          const SizedBox(height: 20),
          _demoSection(data),
        ],
      ),
    );
  }

  Widget _videoSection(Map<String, dynamic> data) {
    if (!isPurchased && !isOwner) {
      return Column(
        children: [
          _lockedVideo(),
          ElevatedButton(
            onPressed: _buyVideo,
            child: const Text("Buy Full Video"),
          ),
        ],
      );
    }

    return VideoPreviewChewie(
      videoUrl: (data["mainVideoUrl"] ?? "").toString(),
    );

  }

  Widget _lockedVideo() {
    return Container(
      height: 220,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.black12,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.lock, size: 70),
    );
  }

  Widget _demoSection(Map<String, dynamic> data) {
    final List demos = data["demoVideos"] ?? [];
    if (demos.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: demos
          .map(
            (url) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: VideoPreviewChewie(videoUrl: url),
        ),
      )
          .toList(),
    );
  }

  Widget _expiredView() {
    return Center(
      child: ElevatedButton(
        onPressed: _buyVideo,
        child: const Text("Renew Access"),
      ),
    );
  }
}
