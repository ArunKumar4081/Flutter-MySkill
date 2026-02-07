import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class TimeManagementPage extends StatelessWidget {
  const TimeManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Time Management"),
        backgroundColor: Colors.purple,
      ),
      body: StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection("watchTime")
            .doc(uid)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData || !snap.data!.exists) {
            return const Center(child: Text("No study data yet"));
          }

          final data = snap.data!.data()!;
          final todaySeconds = data["todaySeconds"] ?? 0;
          final totalSeconds = data["totalSeconds"] ?? 0;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _card("Today's Study Time", _format(todaySeconds)),
              _card("Total Study Time", _format(totalSeconds)),
              _streakCard(uid),
              _productivityScore(todaySeconds),
              _reminderCard(context),
              _expirySection(uid),


            ],
          );
        },
      ),
    );
  }

  Widget _card(String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: _box(),
      child: Column(
        children: [
          Text(title, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          Text(value,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.purple)),
        ],
      ),
    );
  }
  Stream<QuerySnapshot<Map<String, dynamic>>> getExpiringVideos(String uid) {
    return FirebaseFirestore.instance
        .collection("purchases")
        .doc(uid)
        .collection("userPurchases")
        .snapshots();
  }


  Widget _streakCard(String uid) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: _box(),
      child: Column(
        children: const [
          Text("Study Streak ", style: TextStyle(fontSize: 18)),
          SizedBox(height: 8),
          Text("3 Days",
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _expirySection(String uid) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: getExpiringVideos(uid),
      builder: (_, snap) {
        if (!snap.hasData || snap.data!.docs.isEmpty) {
          return const SizedBox();
        }

        final docs = snap.data!.docs;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: _box(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Video Expiry Status ",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              ...docs.map((d) {
                final data = d.data();
                final expiry = (data["expiresAt"] as Timestamp).toDate();
                final diff = expiry.difference(DateTime.now());

                String text;
                Color color;

                if (diff.isNegative) {
                  text = "Expired ";
                  color = Colors.red;
                } else if (diff.inHours < 24) {
                  text = "Expires in ${diff.inHours} hours ⚠";
                  color = Colors.orange;
                } else {
                  text = "Expires in ${diff.inDays} days";
                  color = Colors.green;
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(data["title"] ?? "Video"),
                      Text(text, style: TextStyle(color: color)),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }



  Widget _productivityScore(int todaySeconds) {
    final score = (todaySeconds / 3600 * 25).clamp(0, 100).toInt();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: _box(),
      child: Column(
        children: [
          const Text("Productivity Score"),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: score / 100,
            color: Colors.green,
            backgroundColor: Colors.grey.shade300,
          ),
          const SizedBox(height: 6),
          Text("$score / 100"),
        ],
      ),
    );
  }

  Widget _reminderCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _box(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("Daily Study Reminder"),
          Switch(value: true, onChanged: (_) {}),
        ],
      ),
    );
  }

  String _format(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    return "$h h $m m";
  }

  BoxDecoration _box() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 6),
      ],
    );
  }
}
