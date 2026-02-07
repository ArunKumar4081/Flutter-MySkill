import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class VideoCard extends StatelessWidget {
  final String title;
  final String teacher;
  final String description;
  final String thumbnailUrl;
  final VoidCallback onTap;

  const VideoCard({
    super.key,
    required this.title,
    required this.teacher,
    required this.description,
    required this.thumbnailUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasThumb = thumbnailUrl.trim().isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasThumb)
              Image.network(
                thumbnailUrl,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(teacher,
                      style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 6),
                  Text(description, maxLines: 2),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
