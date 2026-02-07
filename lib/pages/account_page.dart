import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'upload_video_page.dart';
import 'content_page.dart';
import 'downloads_page.dart';
import 'login_page.dart';
import 'downloads_page.dart';
import 'download_manager_page.dart';
import 'full_analytics_dashboard.dart';
import 'time_management_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  User? _user;

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF9F9FF),
      appBar: AppBar(
        title: const Text("Account",
            style: TextStyle(color: Colors.white, fontSize: 20)),
        backgroundColor: Colors.purple,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 30),
            CircleAvatar(
              radius: 50,
              backgroundColor: Colors.purpleAccent,
              child: const Icon(Icons.person, size: 60, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _user?.email?.split("@")[0] ?? "User Name",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.edit, size: 20, color: Colors.grey),
              ],
            ),
            const SizedBox(height: 30),

            _menuTile(Icons.upload, "Upload Video", () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => UploadVideoPage()),
              );
            }),

            _menuTile(Icons.video_collection, "Content", () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ContentPage()),
              );
            }),

            _menuTile(Icons.download, "Downloads", () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DownloadManagerPage(),
                ),
              );
            }),

            _menuTile(Icons.timer, "Time Management", () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TimeManagementPage(),
                ),
              );
            }),

            _menuTile(Icons.analytics, "Analytics", () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const FullAnalyticsDashboard(),
                ),
              );
            }),

            _menuTile(Icons.handyman, "Rent Equipment / Team", () {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text("Coming Soon"),
                  content: const Text("Rent Equipment / Team feature will be available soon!"),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("OK"),
                    ),
                  ],
                ),
              );
            }),


            const SizedBox(height: 20),

            _menuTile(
              Icons.logout,
              "Logout",
                  () async {
                await FirebaseAuth.instance.signOut();
                if (!mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                      (route) => false,
                );
              },
              color: Colors.red,
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuTile(IconData icon, String title, VoidCallback onTap,
      {Color color = Colors.black87}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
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
            Icon(icon, size: 26, color: Colors.purple),
            const SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
