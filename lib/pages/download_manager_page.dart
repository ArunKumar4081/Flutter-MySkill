// lib/pages/download_manager_page.dart
import 'dart:convert';
import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:workmanager/workmanager.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_auth/firebase_auth.dart';


/// Unified storage key prefix
String downloadsKeyFor(String uid) => "downloads_$uid";

/// Background task name (for Workmanager)
const String backgroundDownloadTask = "background_download_task";

/// Call this in main() once (see main.dart snippet below)
void initializeWorkmanager() {
  // Must be called from main() before runApp
  Workmanager().initialize(
        (taskName, inputData) async {
      // Simple background downloader using Dio. Keep it minimal.
      if (taskName == backgroundDownloadTask && inputData != null) {
        final url = inputData['url'] as String?;
        final savePath = inputData['savePath'] as String?;
        final thumbUrl = inputData['thumbnailUrl'] as String?;
        final thumbPath = inputData['thumbPath'] as String?;

        try {
          if (url != null && savePath != null) {
            final dio = Dio();
            // NOTE: on background isolate, permissions or path_provider may behave differently.
            await dio.download(url, savePath);
          }
          if (thumbUrl != null && thumbPath != null) {
            final dio = Dio();
            await dio.download(thumbUrl, thumbPath);
          }
        } catch (e) {
          // ignore - Workmanager will retry depending on config
        }
      }
      return Future.value(true);
    },
    isInDebugMode:
    false, // set true for debugging, false for production; keep false normally
  );
}

/// A single download item model
class DownloadItem {
  final String id;
  final String url;
  final String title;
  final String thumbnailUrl; // remote thumbnail (optional)
  final String? expiryIso; // optional expiry date iso string

  String filePath;
  String? thumbPath; // local thumbnail path
  double progress;
  bool completed;
  bool paused;
  CancelToken cancelToken;

  DownloadItem({
    required this.id,
    required this.url,
    required this.title,
    required this.thumbnailUrl,
    required this.filePath,
    this.thumbPath,
    this.expiryIso,
    this.progress = 0.0,
    this.completed = false,
    this.paused = false,
  }) : cancelToken = CancelToken();

  Map<String, dynamic> toJson() => {
    "id": id,
    "url": url,
    "title": title,
    "thumbnailUrl": thumbnailUrl,
    "filePath": filePath,
    "thumbPath": thumbPath,
    "expiryIso": expiryIso,
    "completed": completed,
  };

  static DownloadItem fromJson(Map<String, dynamic> m) {
    return DownloadItem(
      id: m['id'] as String,
      url: m['url'] as String,
      title: m['title'] as String,
      thumbnailUrl: m['thumbnailUrl'] as String? ?? '',
      filePath: m['filePath'] as String,
      thumbPath: m['thumbPath'] as String?,
      expiryIso: m['expiryIso'] as String?,
      progress: 1.0,
      completed: (m['completed'] as bool?) ?? true,
    );
  }
}

/// Download manager page (shows active + completed)
class DownloadManagerPage extends StatefulWidget {
  static final GlobalKey<_DownloadManagerPageState> globalKey =
  GlobalKey<_DownloadManagerPageState>();

  const DownloadManagerPage({super.key});

  @override
  State<DownloadManagerPage> createState() => _DownloadManagerPageState();
}

class _DownloadManagerPageState extends State<DownloadManagerPage> {
  final Dio _dio = Dio();
  final List<DownloadItem> _active = [];
  List<DownloadItem> _completed = [];

  String? _userId;

  @override
  void initState() {
    super.initState();
    _userId = FirebaseAuth.instance.currentUser?.uid;
    _loadSavedDownloads();
  }


  // STORAGE HELPERS

  Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  Future<void> _loadSavedDownloads() async {
    if (_userId == null) return;
    final prefs = await _prefs();
    final list = prefs.getStringList(downloadsKeyFor(_userId!)) ?? [];
    final parsed = list.map((s) {
      final m = jsonDecode(s) as Map<String, dynamic>;
      return DownloadItem.fromJson(m);
    }).toList();
    // Remove expired ones first
    final now = DateTime.now();
    final remaining = <DownloadItem>[];
    for (var item in parsed) {
      if (item.expiryIso != null) {
        final expiry = DateTime.tryParse(item.expiryIso!);
        if (expiry != null && now.isAfter(expiry)) {
          // remove file(s)
          try {
            final f = File(item.filePath);
            if (f.existsSync()) f.deleteSync();
            if (item.thumbPath != null) {
              final t = File(item.thumbPath!);
              if (t.existsSync()) t.deleteSync();
            }
          } catch (_) {}
          continue; // skip adding
        }
      }
      remaining.add(item);
    }
    setState(() => _completed = remaining);
  }

  Future<void> _saveCompletedToPrefs() async {
    if (_userId == null) return;
    final prefs = await _prefs();
    final enc = _completed.map((i) => jsonEncode(i.toJson())).toList();
    await prefs.setStringList(downloadsKeyFor(_userId!), enc);
  }


  // START DOWNLOAD (foreground or background)

  ///
  /// - url: remote video URL
  /// - title: friendly title
  /// - id: unique video id
  /// - thumbnailUrl: remote thumbnail url (optional)
  /// - expiryIso: optional expiry iso string (store if purchased)
  /// - useBackground: if true, try to register Workmanager task
  ///
  Future<void> enqueueDownload({
    required String url,
    required String title,
    required String id,
    String thumbnailUrl = '',
    String? expiryIso,
    bool useBackground = false,
  }) async {
    if (kIsWeb) {
      // Web: cannot write file system same way — skip
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Downloads are not supported on Web.")),
      );
      return;
    }

    _userId ??= FirebaseAuth.instance.currentUser?.uid;
    if (_userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You must be logged in to download.")),
      );
      return;
    }

    // Ensure storage permission on Android
    if (!kIsWeb && Platform.isAndroid) {
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Storage permission required.")),
        );
        return;
      }
    }

    // Build paths
    final dir = await getApplicationDocumentsDirectory();
    final safeTitle = title.replaceAll(RegExp(r'[<>:"\\/|?*]'), '_');
    final videoFileName = "${id}_${DateTime.now().millisecondsSinceEpoch}_$safeTitle.mp4";
    final thumbFileName = "${id}_thumb_${DateTime.now().millisecondsSinceEpoch}.jpg";
    final savePath = "${dir.path}/$videoFileName";
    final thumbPath = "${dir.path}/$thumbFileName";

    final item = DownloadItem(
      id: id,
      url: url,
      title: title,
      thumbnailUrl: thumbnailUrl,
      filePath: savePath,
      thumbPath: null,
      expiryIso: expiryIso,
    );

    // If user asked background and Workmanager available, schedule background task
    if (useBackground) {
      try {
        await Workmanager().registerOneOffTask(
          "download_${id}_${DateTime.now().millisecondsSinceEpoch}",
          backgroundDownloadTask,
          inputData: {
            "url": url,
            "savePath": savePath,
            "thumbnailUrl": thumbnailUrl,
            "thumbPath": thumbPath,
          },
        );

        // Immediately add a placeholder completed entry once background finishes then normally update prefs from background,
        // but Workmanager background isolate can't write SharedPreferences reliably in all cases.
        // Safer approach: still start foreground download now — below fallback will handle.
      } catch (e) {
        // ignore, fallback to foreground
      }
    }

    // Start foreground download (guaranteed)
    _startForegroundDownload(item, thumbPath);
  }

  Future<void> _startForegroundDownload(DownloadItem item, String thumbLocalPath) async {
    setState(() => _active.add(item));

    try {
      // download thumbnail first (if remote thumbnail provided)
      if (item.thumbnailUrl.isNotEmpty) {
        try {
          await _dio.download(item.thumbnailUrl, thumbLocalPath);
          item.thumbPath = thumbLocalPath;
        } catch (_) {
          item.thumbPath = null;
        }
      }

      // download video
      await _dio.download(
        item.url,
        item.filePath,
        cancelToken: item.cancelToken,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            item.progress = received / total;
            if (mounted) setState(() {});
          }
        },
      );

      item.completed = true;
      item.progress = 1.0;

      // remove from active and add to completed list & persist
      _active.removeWhere((x) => x.id == item.id && x.filePath == item.filePath);
      _completed.add(item);
      await _saveCompletedToPrefs();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Download complete: ${item.title}")),
        );
        setState(() {});
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        item.paused = true;
        if (mounted) setState(() {});
      } else {
        debugPrint("Dio error: ${e.message}");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Download failed: ${item.title}")),
          );
        }
      }
    } catch (e) {
      // Any other non-Dio error
      debugPrint("Unknown error: $e");
    }

  }

  // Pause = cancel token; resume = start new foreground download (simple restart)
  void pauseDownload(DownloadItem item) {
    try {
      item.cancelToken.cancel("paused");
    } catch (_) {}
    item.paused = true;
    setState(() {});
  }

  Future<void> resumeDownload(DownloadItem item) async {
    // create fresh token and restart download (this restarts from 0)
    item.cancelToken = CancelToken();
    item.paused = false;
    item.progress = 0.0;
    setState(() => _active.add(item));
    await _startForegroundDownload(item, item.thumbPath ?? "");
  }

  Future<void> cancelDownload(DownloadItem item) async {
    try {
      item.cancelToken.cancel("cancelled");
    } catch (_) {}
    // delete partial file if exists
    try {
      final f = File(item.filePath);
      if (f.existsSync()) f.deleteSync();
      if (item.thumbPath != null) {
        final t = File(item.thumbPath!);
        if (t.existsSync()) t.deleteSync();
      }
    } catch (_) {}
    _active.remove(item);
    setState(() {});
  }

  // Remove expired downloaded files
  Future<void> _cleanupExpired() async {
    final now = DateTime.now();
    final toRemove = <DownloadItem>[];
    for (var item in _completed) {
      if (item.expiryIso != null) {
        final exp = DateTime.tryParse(item.expiryIso!);
        if (exp != null && now.isAfter(exp)) {
          // delete files
          try {
            final f = File(item.filePath);
            if (f.existsSync()) f.deleteSync();
            if (item.thumbPath != null) {
              final t = File(item.thumbPath!);
              if (t.existsSync()) t.deleteSync();
            }
          } catch (_) {}
          toRemove.add(item);
        }
      }
    }
    if (toRemove.isNotEmpty) {
      _completed.removeWhere((c) => toRemove.contains(c));
      await _saveCompletedToPrefs();
      if (mounted) setState(() {});
    }
  }


  // UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Download Manager"),
        backgroundColor: Colors.purple,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadSavedDownloads();
          await _cleanupExpired();
        },
        child: ListView(
          padding: const EdgeInsets.all(8),
          children: [
            const SizedBox(height: 8),
            const Text("Active downloads", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._active.map((d) => _activeTile(d)).toList(),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            const Text("Downloaded videos", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._completed.map((d) => _completedTile(d)).toList(),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  Widget _activeTile(DownloadItem d) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: _thumbnailWidget(d),
        title: Text(d.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(value: d.progress),
            const SizedBox(height: 6),
            Text("${(d.progress * 100).toStringAsFixed(1)}%"),
          ],
        ),
        trailing: Wrap(
          spacing: 8,
          children: [
            if (!d.paused)
              IconButton(icon: const Icon(Icons.pause, color: Colors.orange), onPressed: () => pauseDownload(d))
            else
              IconButton(icon: const Icon(Icons.play_arrow, color: Colors.green), onPressed: () => resumeDownload(d)),
            IconButton(icon: const Icon(Icons.cancel, color: Colors.red), onPressed: () => cancelDownload(d)),
          ],
        ),
      ),
    );
  }

  Widget _completedTile(DownloadItem d) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: _thumbnailWidget(d),
        title: Text(d.title),
        subtitle: d.expiryIso != null ? Text("Expires: ${d.expiryIso!.split('T').first}") : const Text("No expiry"),
        trailing: Wrap(
          spacing: 8,
          children: [
            IconButton(icon: const Icon(Icons.play_arrow), onPressed: () => _openOffline(d)),
            IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _deleteCompleted(d)),
          ],
        ),
      ),
    );
  }

  Widget _thumbnailWidget(DownloadItem d) {
    if (d.thumbPath != null && File(d.thumbPath!).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.file(File(d.thumbPath!), width: 70, height: 50, fit: BoxFit.cover),
      );
    }
    // fallback placeholder
    return Container(
      width: 70,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Icon(Icons.play_circle_fill, color: Colors.purple),
    );
  }

  Future<void> _openOffline(DownloadItem d) async {
    // expiry check
    if (d.expiryIso != null) {
      final exp = DateTime.tryParse(d.expiryIso!);
      if (exp != null && DateTime.now().isAfter(exp)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Access expired — removing download.")));
        await _deleteCompleted(d);
        return;
      }
    }

    // file exists?
    final f = File(d.filePath);
    if (!f.existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("File not found")));
      // Remove entry
      _completed.removeWhere((c) => c.id == d.id && c.filePath == d.filePath);
      await _saveCompletedToPrefs();
      setState(() {});
      return;
    }

    // Open player
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OfflinePlayer(filePath: d.filePath, title: d.title)),
    );
  }

  Future<void> _deleteCompleted(DownloadItem d) async {
    try {
      final f = File(d.filePath);
      if (f.existsSync()) f.deleteSync();
      if (d.thumbPath != null) {
        final t = File(d.thumbPath!);
        if (t.existsSync()) t.deleteSync();
      }
    } catch (_) {}
    _completed.removeWhere((c) => c.id == d.id && c.filePath == d.filePath);
    await _saveCompletedToPrefs();
    setState(() {});
  }
}

/// Offline player using Chewie & video_player
class OfflinePlayer extends StatefulWidget {
  final String filePath;
  final String title;

  const OfflinePlayer({super.key, required this.filePath, required this.title});

  @override
  State<OfflinePlayer> createState() => _OfflinePlayerState();
}

class _OfflinePlayerState extends State<OfflinePlayer> {
  VideoPlayerController? _controller;
  ChewieController? _chewie;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _controller = VideoPlayerController.file(File(widget.filePath));
    await _controller!.initialize();
    _chewie = ChewieController(videoPlayerController: _controller!, autoPlay: true, looping: false);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _chewie?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), backgroundColor: Colors.purple),
      body: _chewie == null ? const Center(child: CircularProgressIndicator()) : Chewie(controller: _chewie!),
    );
  }
}
