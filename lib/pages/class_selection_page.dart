import 'package:flutter/material.dart';
import 'free_videos_page.dart';   // ADD THIS IMPORT
import 'class_videos_page.dart';
class ClassSelectionPage extends StatelessWidget {
  final String goalTitle;
  final List<String> classes;

  ClassSelectionPage({
    required this.goalTitle,
    required this.classes,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF9F9FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: classes.length,
              itemBuilder: (context, index) {
                return _classCard(context, classes[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, Colors.purple.shade50],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: const Text(
        "Select the class you are in…",
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _classCard(BuildContext context, String label) {
    return GestureDetector(
      onTap: () {
        // FREE videos flow
        if (label.toLowerCase() == "free") {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FreeVideosPage(goalTitle: goalTitle),
            ),
          );
          return;
        }

        // Other classes paid subtitles flow
        // (You will connect StudyPage or filtered video page later)
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ClassVideosPage(
              goal: goalTitle,
              subtitle: label,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 8,
              offset: Offset(0, 3),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: Colors.purple.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.group, size: 26, color: Colors.purple),
            ),
            const SizedBox(width: 18),
            Text(
              label,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            )
          ],
        ),
      ),
    );
  }
}
