import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class FullAnalyticsDashboard extends StatefulWidget {
  const FullAnalyticsDashboard({super.key});

  @override
  State<FullAnalyticsDashboard> createState() => _FullAnalyticsDashboardState();
}

class _FullAnalyticsDashboardState extends State<FullAnalyticsDashboard> {
  final userId = FirebaseAuth.instance.currentUser!.uid;

  String searchQuery = "";
  String selectedGoal = "All";

  List<String> goals = ["All"];

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  // Load goals from video collection
  Future<void> _loadGoals() async {
    final snap = await FirebaseFirestore.instance
        .collection("videos")
        .where("userId", isEqualTo: userId)
        .get();

    final Set<String> set = {"All"};

    for (var d in snap.docs) {
      final goal = d.data()['goal'];
      if (goal != null && goal is String && goal.isNotEmpty) {
        set.add(goal);
      }
    }

    setState(() {
      goals = set.toList();
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Creator Dashboard"),
        backgroundColor: Colors.purple,
      ),

      body: Column(
        children: [
          // SEARCH BAR
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Search videos...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (v) => setState(() => searchQuery = v.toLowerCase()),
            ),
          ),

          //  FILTER DROPDOWN
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonFormField<String>(
              initialValue: selectedGoal,
              decoration: InputDecoration(
                labelText: "Filter by Goal",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: goals.map((g) {
                return DropdownMenuItem(value: g, child: Text(g));
              }).toList(),
              onChanged: (v) => setState(() => selectedGoal = v!),
            ),
          ),

          const SizedBox(height: 10),

          Expanded(
            child: _buildDashboard(),
          ),
        ],
      ),
    );
  }

  //  MAIN DASHBOARD

  Widget _buildDashboard() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("videos")
          .where("userId", isEqualTo: userId)
          .snapshots(),

      builder: (_, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snap.data!.docs;

        // Apply search + filter
        final filtered = docs.where((d) {
          final data = d.data() as Map<String, dynamic>;

          final title = (data['title'] ?? "").toString().toLowerCase();
          final goal = data['goal'] ?? "";

          final matchSearch = title.contains(searchQuery);
          final matchGoal = selectedGoal == "All" || selectedGoal == goal;

          return matchSearch && matchGoal;
        }).toList();


        if (filtered.isEmpty) {
          return const Center(child: Text("No videos found"));
        }

        return _dashboardUI(filtered);
      },
    );
  }


  //UI SECTIONS: CARDS + CHARTS + LIST

  Widget _dashboardUI(List<QueryDocumentSnapshot> videos) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _earningsCard(videos),
        const SizedBox(height: 20),

        _viewsBarChart(videos),
        const SizedBox(height: 20),

        _earningsLineChart(videos),
        const SizedBox(height: 20),

        _earningsPieChart(videos),
        const SizedBox(height: 20),

        const Text("Video Performance", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),

        ...videos.map((v) => _videoTile(v.id, v.data() as Map)),
      ],
    );
  }


  // EARNINGS SUMMARY

  Widget _earningsCard(List<QueryDocumentSnapshot> videos) {
    return FutureBuilder(
      future: _calculateEarnings(videos),
      builder: (_, snap) {
        if (!snap.hasData) {
          return _cardLoading();
        }

        final data = snap.data as Map;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: _box(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Earnings Overview",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _stat("Total Earnings", "₹${data["total"]}", Icons.currency_rupee),
                  _stat("Total Purchases", "${data["purchases"]}", Icons.shopping_cart),
                  _stat("Total Views", "${data["views"]}", Icons.visibility),
                ],
              ),
            ],
          ),
        );
      },
    );
  }


  //  CALCULATE

  Future<Map> _calculateEarnings(List<QueryDocumentSnapshot> videos) async {
    int totalViews = 0;
    int totalPurchases = 0;
    int totalEarnings = 0;

    for (var v in videos) {
      final videoId = v.id;
      final price = (v["price"] as num?)?.toInt() ?? 0;

      // Fetch views
      final viewsDoc = await FirebaseFirestore.instance
          .collection("videoViews")
          .doc(videoId)
          .get();

      int views = 0;
      if (viewsDoc.exists) {
        views = ((viewsDoc.data()!["count"] as num?) ?? 0).toInt();
      }

      totalViews += views;

      // Fetch purchases
      final purchaseDoc = await FirebaseFirestore.instance
          .collection("purchases")
          .doc(userId)
          .collection("userPurchases")
          .doc(videoId)
          .get();

      if (purchaseDoc.exists) {
        totalPurchases++;
        totalEarnings += price;
      }
    }

    return {
      "total": totalEarnings,
      "purchases": totalPurchases,
      "views": totalViews,
    };
  }



  //  VIEWS BAR CHART

  Widget _viewsBarChart(List<QueryDocumentSnapshot> videos) {
    return FutureBuilder(
      future: _loadViewCounts(videos),
      builder: (_, snap) {
        if (!snap.hasData) return _cardLoading();

        final map = snap.data as Map<String, int>;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: _box(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Views per Video", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),

              SizedBox(
                height: 220,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (double value, _) {
                            final index = value.toInt();
                            if (index < 0 || index >= map.keys.length) return Container();
                            return Text(map.keys.elementAt(index),
                                style: const TextStyle(fontSize: 10));
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(map.length, (i) {
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: map.values.elementAt(i).toDouble(),
                            color: Colors.purple,
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<Map<String, int>> _loadViewCounts(
      List<QueryDocumentSnapshot> videos) async {

    final Map<String, int> result = {};

    for (final v in videos) {
      final data = v.data() as Map<String, dynamic>?;

      if (data == null) continue;

      final title = (data['title'] ?? 'Untitled').toString();
      final videoId = v.id;

      final snap = await FirebaseFirestore.instance
          .collection("videoViews")
          .doc(videoId)
          .get();

      final count = (snap.data()?['count'] as num?)?.toInt() ?? 0;

      result[title] = count;
    }

    return result;
  }



  // EARNINGS LINE CHART

  Widget _earningsLineChart(List<QueryDocumentSnapshot> videos) {
    return FutureBuilder(
      future: _loadMonthlyEarnings(videos),
      builder: (_, snap) {
        if (!snap.hasData) return _cardLoading();

        final data = snap.data as List<double>;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: _box(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Monthly Earnings",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),

              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(show: true),
                    lineBarsData: [
                      LineChartBarData(
                        spots: List.generate(
                          data.length,
                              (i) => FlSpot(i.toDouble(), data[i]),
                        ),
                        isCurved: true,
                        color: Colors.green,
                        barWidth: 3,
                      )
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<List<double>> _loadMonthlyEarnings(List<QueryDocumentSnapshot> videos) async {
    // Fake monthly data (extend if needed)
    final months = List<double>.filled(12, 0.0);

    for (var v in videos) {
      final price = v["price"];

      // Optional: assign random month for demo
      final monthIndex = (DateTime.now().month - 1);

      months[monthIndex] += price;
    }

    return months;
  }


  //  EARNINGS PIE CHART

  Widget _earningsPieChart(List<QueryDocumentSnapshot> videos) {
    return FutureBuilder(
      future: _loadGoalEarnings(videos),
      builder: (_, snap) {
        if (!snap.hasData) return _cardLoading();

        final map = snap.data as Map<String, double>;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: _box(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Earnings by Goal",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),

              SizedBox(
                height: 200,
                child: PieChart(
                  PieChartData(
                    sections: map.entries.map((e) {
                      return PieChartSectionData(
                        value: e.value,
                        title: "${e.key}\n₹${e.value.toInt()}",
                        titleStyle: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                            fontWeight: FontWeight.bold),
                        color: Colors.primaries[map.keys.toList().indexOf(e.key) % Colors.primaries.length],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<Map<String, double>> _loadGoalEarnings(List<QueryDocumentSnapshot> videos) async {
    final map = <String, double>{};

    for (var v in videos) {
      final data = v.data() as Map<String, dynamic>;
      final goal = data['goal'] ?? "Unknown";
      final price = (data['price'] as num?)?.toDouble() ?? 0;

      map[goal] = (map[goal] ?? 0) + price;
    }

    return map;
  }



  //  VIDEO TILE LIST

  Widget _videoTile(String videoId, Map data) {

    final title = (data["title"] ?? "Untitled").toString();
    final goal = (data["goal"] ?? "Unknown").toString();
    final subtitle = (data["subtitle"] ?? "").toString();

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: _box(),
      child: Row(
        children: [
          // Thumbnail placeholder
          Container(
            height: 70,
            width: 110,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: Colors.black,
            ),
            child: const Center(
              child: Icon(
                Icons.play_circle_fill,
                color: Colors.white,
                size: 36,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  "$goal → $subtitle",
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }



  //  HELPERS

  Widget _cardLoading() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _box(),
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  BoxDecoration _box() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))
      ],
    );
  }

  Widget _stat(String title, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.purple, size: 28),
        const SizedBox(height: 4),
        Text(title),
        Text(
          value,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
        ),
      ],
    );
  }
}
