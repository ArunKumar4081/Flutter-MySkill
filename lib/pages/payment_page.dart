import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'my_courses_page.dart';

class PaymentPage extends StatefulWidget {
  final String videoId;        // Firestore doc id in "videos"
  final String title;
  final String courseId;   // Firestore doc id in "courses"

  final String teacherName;
  final int price;             // in rupees
  final String description;
  final String mainVideoUrl;   // full video url

  const PaymentPage({
    super.key,
    required this.videoId,
    required this.courseId,
    required this.title,
    required this.teacherName,
    required this.price,
    required this.description,
    required this.mainVideoUrl,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  late Razorpay _razorpay;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handleSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handleError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  void _openCheckout() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please login first")),
      );
      return;
    }

    final options = {
      'key': 'rzp_test_xxxxxxxxxxxxx', // replace with  Razorpay TEST key
      'amount': widget.price * 100,    // rupees to paise
      'name': widget.title,
      'description': 'Course by ${widget.teacherName}',
      'prefill': {
        'contact': '',
        'email': user.email ?? '',
      },
      'currency': 'INR',
    };

    setState(() => _processing = true);
    try {
      _razorpay.open(options);
    } catch (e) {
      setState(() => _processing = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _handleSuccess(PaymentSuccessResponse res) async {
    setState(() => _processing = false);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final uid = user.uid;
    final now = DateTime.now();
    final firestore = FirebaseFirestore.instance;

    // 1) Save order
    await firestore.collection('orders').add({
      'userId': uid,
      'courseId': widget.courseId,
      'amount': widget.price,
      'paymentId': res.paymentId,
      'orderId': res.orderId,
      'createdAt': now,
    });

    // Add course to user's enrolledCourses
    final userRef = firestore.collection('users').doc(uid);
    await userRef.set({
      'enrolledCourses': FieldValue.arrayUnion([widget.courseId]),
    }, SetOptions(merge: true));

    //  Increment course enrollment count
    final courseRef =
    firestore.collection('courses').doc(widget.courseId);
    await courseRef.update({
      'enrolledCount': FieldValue.increment(1),
    });

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("🎉 Course added to My Courses")),
    );

    // Go to MyCoursesPage
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => CourseVideosPage(
          courseId: widget.courseId,
          courseTitle: widget.title,
        ),
      ),
          (route) => false,
    );

  }


  void _handleError(PaymentFailureResponse res) {
    setState(() => _processing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Payment failed: ${res.message}")),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse res) {
    setState(() => _processing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("External wallet: ${res.walletName}")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Payment"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style:
              const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              "by ${widget.teacherName}",
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Text(
              "Amount to pay: ₹ ${widget.price}",
              style: const TextStyle(
                fontSize: 18,
                color: Colors.purple,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              "After payment, this course will be added to your 'My Courses' list.",
              style: TextStyle(fontSize: 14),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _processing ? null : _openCheckout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _processing
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                  "Pay with Razorpay",
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
