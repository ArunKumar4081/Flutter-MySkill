import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DownloadsPage extends StatefulWidget {
  const DownloadsPage({super.key});

  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends State<DownloadsPage> {
  final userId = FirebaseAuth.instance.currentUser!.uid;

  List<Map<String, dynamic>> downloads = [];

  @override
  void initState() {
    super.initState();
    loadDownloads();
  }


  // LOAD DOWNLOADS FROM LOCAL STORAGE

  Future<void> loadDownloads() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList("downloads_$userId") ?? [];

    // Decode JSON safely
    downloads = list.map((e) {
      return jsonDecode(e) as Map<String, dynamic>;
    }).toList();

    await _removeExpiredDownloads();
    setState(() {});
  }


  // REMOVE EXPIRED VIDEOS AUTOMATICALLY

  Future<void> _removeExpiredDownloads() async {
    final prefs = await SharedPreferences.getInstance();

    downloads.removeWhere((item) {
      if (item["expiryDate"] == null) return false;
      final expiry = DateTime.parse(item["expiryDate"]);
      return DateTime.now().isAfter(expiry);
    });

    // Save updated list
    prefs.setStringList(
      "downloads_$userId",
      downloads.map((d) => jsonEncode(d)).toList(),
    );
  }


  // PLAY DOWNLOADED VIDEO

  void _playDownloadedVideo(String path, String title) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OfflinePlayer(
          filePath: path,
          title: title,
        ),
      ),
    );
  }


  // DELETE DOWNLOAD

  Future<void> _deleteDownload(int index) async {
    final prefs = await SharedPreferences.getInstance();

    final file = File(downloads[index]["filePath"]);
    if (file.existsSync()) file.deleteSync();

    downloads.removeAt(index);

    prefs.setStringList(
      "downloads_$userId",
      downloads.map((e) => jsonEncode(e)).toList(),
    );

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Downloads"),
        backgroundColor: Colors.purple,
      ),
      body: downloads.isEmpty
          ? const Center(
        child: Text(
          "No Downloads Available",
          style: TextStyle(fontSize: 18),
        ),
      )
          : ListView.builder(
        itemCount: downloads.length,
        itemBuilder: (_, i) {
          final item = downloads[i];

          return Card(
            margin:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: ListTile(
              leading: const Icon(Icons.play_circle_fill,
                  color: Colors.purple, size: 40),
              title: Text(item["title"]),
              subtitle: item["expiryDate"] != null
                  ? Text("Expires on: ${item["expiryDate"]}")
                  : const Text("Free Video"),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _deleteDownload(i),
              ),
              onTap: () =>
                  _playDownloadedVideo(item["filePath"], item["title"]),
            ),
          );
        },
      ),
    );
  }
}


//  OFFLINE VIDEO PLAYER


class OfflinePlayer extends StatefulWidget {
  final String filePath;
  final String title;

  const OfflinePlayer({super.key, required this.filePath, required this.title});

  @override
  State<OfflinePlayer> createState() => _OfflinePlayerState();
}

class _OfflinePlayerState extends State<OfflinePlayer> {
  VideoPlayerController? controller;
  ChewieController? chewie;

  @override
  void initState() {
    super.initState();
    _loadVideo();
  }

  Future<void> _loadVideo() async {
    controller = VideoPlayerController.file(File(widget.filePath));
    await controller!.initialize();

    chewie = ChewieController(
      videoPlayerController: controller!,
      autoPlay: true,
      looping: false,
    );

    setState(() {});
  }

  @override
  void dispose() {
    controller?.dispose();
    chewie?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.purple,
      ),
      body: chewie == null
          ? const Center(child: CircularProgressIndicator())
          : Chewie(controller: chewie!),
    );
  }
}
