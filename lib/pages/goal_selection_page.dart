import 'package:flutter/material.dart';
import '../widgets/goal_card.dart';

class GoalSelectionPage extends StatelessWidget {
  const GoalSelectionPage({super.key});

  // 🔥 Create once (static = memory efficient)
  static final List<Map<String, dynamic>> _goals = [
    {
      "title": "NEET",
      "subtitle": "Class 11 | Class 12 | Class 12+",
      "icon": Icons.health_and_safety,
      "color": Colors.purple
    },
    {
      "title": "IIT JEE",
      "subtitle": "Class 11 | Class 12 | Class 12+",
      "icon": Icons.science,
      "color": Colors.orange
    },
    {
      "title": "School Boards (Class 9 to 12)",
      "subtitle": "Class 9 | Class 10 | Class 11 | Class 12",
      "icon": Icons.school,
      "color": Colors.blue
    },
    {
      "title": "PW OnlyIAS",
      "subtitle": "UPSC | State PSC",
      "icon": Icons.balance,
      "color": Colors.deepOrange
    },
    {
      "title": "School Preparation",
      "subtitle":
      "Class 3rd to 8th | International Boards | Teacher Training | Curriculum - Books",
      "icon": Icons.menu_book,
      "color": Colors.pink
    },
    {
      "title": "Olympiad",
      "subtitle": "Government Olympiad | Private Olympiad",
      "icon": Icons.emoji_events,
      "color": Colors.amber
    },
    {
      "title": "Govt. Exams",
      "subtitle":
      "SSC | Banking | Railway | JAIIB & CAIIB | Nursing | Judiciary | State Exams",
      "icon": Icons.account_balance,
      "color": Colors.green
    },
    {
      "title": "UG & PG Entrance Exam",
      "subtitle":
      "MBA | CLAT | CUET | NIFT | NID | UCEED | B.ARCH | NET | Pharma",
      "icon": Icons.book,
      "color": Colors.indigo
    },
    {
      "title": "ESE GATE & Engineering",
      "subtitle": "ESE | GATE | AE/JE",
      "icon": Icons.engineering,
      "color": Colors.deepPurple
    },
    {
      "title": "Finance Course",
      "subtitle":
      "CA | CS | ACCA | Financial Modeling | Taxation & Accounting Certificates",
      "icon": Icons.attach_money,
      "color": Colors.blueGrey
    },
    {
      "title": "DEFENCE",
      "subtitle": "NDA | CDS | AFCAT | Agniveer X & Y",
      "icon": Icons.shield,
      "color": Colors.redAccent
    },
    {
      "title": "MedEd – MBBS Prof & NEET-PG",
      "subtitle": "MBBS Prof | NEET-PG | INI-CET | FMGE",
      "icon": Icons.medical_services,
      "color": Colors.teal
    },
    {
      "title": "Upskilling – Job Assistance",
      "subtitle": "Software Dev | Data Science | Banking & Finance",
      "icon": Icons.upgrade,
      "color": Colors.green
    },
    {
      "title": "Study Abroad",
      "subtitle": "IELTS | TOEFL | Admission Counselling",
      "icon": Icons.public,
      "color": Colors.lightBlue
    },
    {
      "title": "Agriculture",
      "subtitle": "Agriculture Wallah",
      "icon": Icons.agriculture,
      "color": Colors.green
    },
    {
      "title": "Free Videos",
      "subtitle": "All in one",
      "icon": Icons.youtube_searched_for_rounded,
      "color": Colors.blueGrey
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF9F9FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _HeaderSection(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _goals.length,
              itemBuilder: (context, index) {
                final goal = _goals[index];
                return GoalCard(
                  title: goal["title"],
                  subtitle: goal["subtitle"],
                  icon: goal["icon"],
                  color: goal["color"],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// 🔥 Extracted as const widget (rebuild-friendly)
class _HeaderSection extends StatelessWidget {
  const _HeaderSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, Color(0xFFF3E5F5)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Select the goal you want...",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 5),
          Text(
            "Goal can be changed anytime later",
            style: TextStyle(
              fontSize: 14,
              color: Colors.black45,
            ),
          ),
          SizedBox(height: 12),
        ],
      ),
    );
  }
}
