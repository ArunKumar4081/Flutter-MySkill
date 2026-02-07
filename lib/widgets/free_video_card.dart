import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class FreeVideoCard extends StatelessWidget {
  final String title;
  final String teacher;
  final String description;
  final String thumbnailUrl;
  final VoidCallback onTap;

  const FreeVideoCard({
    super.key,
    required this.title,
    required this.teacher,
    required this.description,
    required this.thumbnailUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final thumb = thumbnailUrl.trim();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            //  SHOW THUMBNAIL ONLY ON MOBILE
            if (!kIsWeb && thumb.isNotEmpty)
              Image.network(
                thumb,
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
                          fontWeight: FontWeight.bold)),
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
