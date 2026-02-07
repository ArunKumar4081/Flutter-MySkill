import 'package:flutter/material.dart';
import '../pages/download_manager_page.dart';

class DownloadService {
  static Future<void> download({
    required BuildContext context,
    required String url,
    required String title,
    required String id,
    String thumbnailUrl = '',
    String? expiryIso,
  }) async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DownloadManagerPage(
          key: DownloadManagerPage.globalKey,
        ),
      ),
    );


    await Future.delayed(const Duration(milliseconds: 400));

    final state = DownloadManagerPage.globalKey.currentState;
    if (state == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Download manager not ready")),
      );
      return;
    }

    state.enqueueDownload(
      url: url,
      title: title,
      id: id,
      thumbnailUrl: thumbnailUrl,
      expiryIso: expiryIso,
    );
  }
}
