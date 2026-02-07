import 'dart:io';
import 'dart:typed_data';

import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:path_provider/path_provider.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'account_page.dart';

class UploadVideoPage extends StatefulWidget {
  const UploadVideoPage({super.key});

  @override
  State<UploadVideoPage> createState() => _UploadVideoPageState();
}

class _UploadVideoPageState extends State<UploadVideoPage> {
  // FORM STATE
  String? selectedGoal;
  String? selectedSubtitle;
  String? selectedDuration;
  bool isFree = false;

  final descriptionController = TextEditingController();
  final priceController = TextEditingController();

  // FILE STATE
  File? mainVideoFile;            // Mobile
  Uint8List? mainVideoBytes;      // Web
  Uint8List? thumbnailBytes;
  final List<Uint8List> demoVideoBytes = [];

  //UPLOAD STATE
  bool uploading = false;
  String stageText = "";
  double uploadProgress = 0;
  int completedFiles = 0;
  int totalFiles = 0;

  final picker = ImagePicker();

  //  CONSTANTS
  final durationOptions = ["3 Months", "6 Months", "12 Months"];

  final Map<String, List<String>> subtitleMap = { "NEET": ["Class 11", "Class 12", "Class 12+"],
    "IIT JEE": ["Class 11", "Class 12", "Class 12+"],
    "School Boards (Class 9 to 12)": ["Class 9", "Class 10", "Class 11", "Class 12"],
    "School Preparation": ["Class 3 to 8", "International Boards", "Books"],
    "Olympiad": ["Government Olympiad", "Private Olympiad"],
    "Govt Exams": ["SSC", "Banking", "Teaching", "Railway", "Nursing", "Judiciary", "State Exams"],
    "UG & PG Entrance Exam": ["MBA", "IPMAT", "IIT JAM", "CSIR NET", "CLAT", "CUET", "UGC NET"],
    "ESE, GATE & Engineering": ["ESE", "GATE", "AE/JE"],
    "Finance Courses": ["CA", "CS", "ACCA"],
    "Defence": ["NDA", "SSB", "CDS", "AFCAT"], };


  List<String> get goals => subtitleMap.keys.toList();

  Future<Uint8List?> generateThumbnail({
    required String videoPath,
  }) async {
    try {
      return await VideoThumbnail.thumbnailData(
        video: videoPath, //  ALWAYS STRING
        imageFormat: ImageFormat.JPEG,
        maxWidth: 400,
        quality: 75,
      );
    } catch (e) {
      debugPrint("Thumbnail error: $e");
      return null;
    }
  }
  Future<String> _saveBytesToTempFile(Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file =
    File('${dir.path}/${DateTime.now().millisecondsSinceEpoch}.mp4');
    await file.writeAsBytes(bytes);
    return file.path;
  }



  //  PICK MAIN VIDEO
  Future<void> pickMainVideo() async {
    if (kIsWeb) {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.video,
        withData: true,
      );
      if (res == null) return;

      mainVideoBytes = res.files.first.bytes;

      //  NO AUTO THUMBNAIL ON WEB
      thumbnailBytes = null;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              "Thumbnail generation is skipped on web."
          ),
        ),
      );
    } else {
      final picked = await picker.pickVideo(source: ImageSource.gallery);
      if (picked == null) return;

      mainVideoFile = File(picked.path);

      // AUTO THUMBNAIL ONLY ON MOBILE
      thumbnailBytes = await generateThumbnail(videoPath: picked.path);

      if (thumbnailBytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Thumbnail generation failed")),
        );
        return;
      }
    }

    setState(() {});
  }


  //  PICK DEMO VIDEOS
  Future<void> pickDemoVideos() async {
    if (demoVideoBytes.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Max 3 demo videos allowed")),
      );
      return;
    }
    // PICK THUMBNAIL

    final res = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: true,
      withData: true,
    );
    if (res == null) return;

    for (final f in res.files.take(3 - demoVideoBytes.length)) {
      if (f.bytes != null) demoVideoBytes.add(f.bytes!);
    }
    setState(() {});
  }

  // UPLOAD HELPERS
  Future<String> _uploadBytes(Uint8List data, String path) async {
    final ref = FirebaseStorage.instance.ref(path);
    await ref.putData(data);
    completedFiles++;
    setState(() => uploadProgress = completedFiles / totalFiles);
    return ref.getDownloadURL();
  }

  Future<String> _uploadFile(File file, String path) async {
    final ref = FirebaseStorage.instance.ref(path);
    await ref.putFile(file);
    completedFiles++;
    setState(() => uploadProgress = completedFiles / totalFiles);
    return ref.getDownloadURL();
  }

  //  MAIN UPLOAD
  Future<void> uploadAll() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Please login to upload")));
      return;
    }

    final hasMainVideo =
    kIsWeb ? mainVideoBytes != null : mainVideoFile != null;

    if (selectedGoal == null ||
        selectedSubtitle == null ||
        descriptionController.text.trim().isEmpty ||
        !hasMainVideo) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Fill all fields")));
      return;
    }

    if (!isFree &&
        (priceController.text.isEmpty || selectedDuration == null)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Price & duration required")));
      return;
    }

    setState(() {
      uploading = true;
      completedFiles = 0;
      uploadProgress = 0;
      stageText = "Preparing upload...";
    });

    totalFiles =
        1 + // main video
            (thumbnailBytes != null ? 1 : 0) +
            (isFree ? 0 : demoVideoBytes.length);

    try {
      //  Thumbnail (mobile only)
      String thumbUrl = "";

      if (thumbnailBytes != null) {
        stageText = "Uploading thumbnail...";
        thumbUrl = await _uploadBytes(
          thumbnailBytes!,
          "thumbnails/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg",
        );
      }


      // Main video
      stageText = "Uploading main video...";
      final mainUrl = kIsWeb
          ? await _uploadBytes(
        mainVideoBytes!,
        "videos/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.mp4",
      )
          : await _uploadFile(
        mainVideoFile!,
        "videos/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.mp4",
      );

      //  Demo videos
      final demoUrls = <String>[];
      for (final d in demoVideoBytes) {
        demoUrls.add(await _uploadBytes(
          d,
          "demo/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.mp4",
        ));
      }

      await FirebaseFirestore.instance.collection("videos").add({
        "title": "$selectedGoal - $selectedSubtitle",
        "goal": selectedGoal,
        "subtitle": selectedSubtitle,
        "duration": selectedDuration,
        "description": descriptionController.text,
        "price": isFree ? 0 : int.parse(priceController.text),
        "isFree": isFree,
        "isDeleted": false,
        "thumbnailUrl": thumbUrl, // empty on web
        "mainVideoUrl": mainUrl,
        "demoVideos": demoUrls,
        "createdAt": Timestamp.now(),
        "userId": user.uid,
      });

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AccountPage()),
      );
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Upload failed: $e")));
    } finally {
      setState(() => uploading = false);
    }
  }


  //  UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Upload Video")),
      body: uploading
          ? Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircularProgressIndicator(value: uploadProgress),
          const SizedBox(height: 10),
          Text(stageText),
          Text("${(uploadProgress * 100).toStringAsFixed(0)}%"),
        ]),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DropdownButton<String>(
            value: selectedGoal,
            hint: const Text("Select Goal"),
            isExpanded: true,
            items: goals
                .map((g) =>
                DropdownMenuItem(value: g, child: Text(g)))
                .toList(),
            onChanged: (v) {
              setState(() {
                selectedGoal = v;
                selectedSubtitle = null;
              });
            },
          ),

          if (selectedGoal != null)
            DropdownButton<String>(
              value: selectedSubtitle,
              hint: const Text("Select Class"),
              isExpanded: true,
              items: subtitleMap[selectedGoal]!
                  .map((s) =>
                  DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setState(() => selectedSubtitle = v),
            ),

          const SizedBox(height: 12),

          TextField(
            controller: descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(labelText: "Description"),
          ),

          SwitchListTile(
            title: const Text("Free Course"),
            value: isFree,
            onChanged: (v) {
              setState(() {
                isFree = v;
                demoVideoBytes.clear();
                selectedDuration = null;
                priceController.clear();
              });
            },
          ),

          if (!isFree) ...[
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Price"),
            ),
            DropdownButton<String>(
              value: selectedDuration,
              hint: const Text("Select Duration"),
              isExpanded: true,
              items: durationOptions
                  .map((d) =>
                  DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) => setState(() => selectedDuration = v),
            ),
            ElevatedButton(
              onPressed: pickDemoVideos,
              child: Text(
                  "Pick Demo Videos (${demoVideoBytes.length}/3)"),
            ),
            if (demoVideoBytes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  " ${demoVideoBytes.length} demo video(s) selected",
                  style: const TextStyle(color: Colors.green),
                ),
              ),

          ],

          const SizedBox(height: 10),

          ElevatedButton(
            onPressed: pickMainVideo,
            child: const Text("Pick Main Video"),
          ),
          if ((kIsWeb && mainVideoBytes != null) ||
              (!kIsWeb && mainVideoFile != null))
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                "Main video selected",
                style: TextStyle(color: Colors.green),
              ),
            ),


          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: uploadAll,
            child: const Text("Submit"),
          ),
        ]),
      ),
    );
  }
}
