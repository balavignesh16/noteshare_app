import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:lottie/lottie.dart';
import 'dart:io';
import 'package:noteshare_app/data/course_data.dart';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:http_parser/http_parser.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({Key? key}) : super(key: key);

  @override
  _UploadScreenState createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  String? _selectedCourse;
  final _facultyController = TextEditingController();
  final _moduleController = TextEditingController();
  final _topicController = TextEditingController();
  PlatformFile? _pickedFile;
  bool _isLoading = false;
  bool _isSuccess = false;

  // --- IMPORTANT FOR TESTING ---
  // When running on an Android emulator, 'localhost' points to the emulator itself.
  // Use '10.0.2.2' to connect to your computer's localhost where `vercel dev` is running.
  // When you deploy your web app, replace this with your production Vercel URL.
  final String _uploadUrl = 'http://10.0.2.2:3000/api/upload';

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null && mounted) {
      setState(() => _pickedFile = result.files.first);
    }
  }
  
  Future<void> _selectCourse() async {
    final Course? selected = await showSearch<Course?>(
      context: context,
      delegate: CourseSearchDelegate(),
    );

    if (selected != null && mounted) {
      setState(() {
        _selectedCourse = selected.displayValue;
      });
    }
  }

  Future<void> _uploadNote() async {
    if (_pickedFile == null || _selectedCourse == null || _topicController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Course, topic, and a PDF file are required.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('You must be logged in.');

      // 1. Create a multipart request to send the file to your Vercel function
      final request = http.MultipartRequest('POST', Uri.parse(_uploadUrl));
      
      final file = File(_pickedFile!.path!);
      final stream = http.ByteStream(file.openRead());
      final length = await file.length();
      
      final mimeTypeData = lookupMimeType(file.path)?.split('/');

      final multipartFile = http.MultipartFile(
        'file', // This 'file' key MUST match your Vercel function (`/api/upload.js`)
        stream,
        length,
        filename: _pickedFile!.name,
        contentType: mimeTypeData != null ? MediaType(mimeTypeData[0], mimeTypeData[1]) : null,
      );
      
      request.files.add(multipartFile);
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode != 200) {
        throw Exception('File upload failed: ${response.body}');
      }
      
      final blobUrl = response.body; 

      await FirebaseFirestore.instance.collection('notes').add({
        'course': _selectedCourse,
        'faculty': _facultyController.text,
        'module': int.tryParse(_moduleController.text) ?? 0,
        'topic': _topicController.text,
        'fileUrl': blobUrl,
        'userId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      
      final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      await userRef.update({'points': FieldValue.increment(10)});

      if(mounted) setState(() => _isSuccess = true);

      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            _isSuccess = false;
            _pickedFile = null;
            _selectedCourse = null;
            _facultyController.clear();
            _moduleController.clear();
            _topicController.clear();
          });
        }
      });

    } catch (e) {
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: ${e.toString()}')),
        );
      }
    } finally {
       if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Note')),
      body: _isSuccess 
      ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Lottie.asset('assets/success.json', width: 200, height: 200, repeat: false),
              const SizedBox(height: 16),
              const Text('Upload Successful!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const Text('+10 Points awarded!', style: TextStyle(fontSize: 16, color: Colors.green)),
            ],
          ),
        )
      : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: _selectCourse,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Course *',
                  border: const OutlineInputBorder(),
                   contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                ),
                child: Text(
                  _selectedCourse ?? 'Tap to select a course',
                  style: TextStyle(
                    color: _selectedCourse == null ? Theme.of(context).hintColor : null,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(controller: _topicController, decoration: const InputDecoration(labelText: 'Topic *')),
            const SizedBox(height: 16),
            TextField(controller: _facultyController, decoration: const InputDecoration(labelText: 'Faculty Name')),
            const SizedBox(height: 16),
            TextField(controller: _moduleController, decoration: const InputDecoration(labelText: 'Module Number'), keyboardType: TextInputType.number),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
              icon: const Icon(Icons.attach_file),
              label: Text(_pickedFile == null ? 'Select PDF File *' : _pickedFile!.name, overflow: TextOverflow.ellipsis),
              onPressed: _pickFile,
            ),
            const SizedBox(height: 24),
            _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : FilledButton.icon(
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text('Upload Note'),
              onPressed: _uploadNote,
            )
          ],
        ),
      ),
    );
  }
}

class CourseSearchDelegate extends SearchDelegate<Course?> {
  @override
  List<Widget>? buildActions(BuildContext context) => [IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => close(context, null));

  @override
  Widget buildResults(BuildContext context) => _buildSuggestions();

  @override
  Widget buildSuggestions(BuildContext context) => _buildSuggestions();

  Widget _buildSuggestions() {
    final suggestions = query.isEmpty
        ? allCourses
        : allCourses.where((course) {
            final queryLower = query.toLowerCase();
            return course.courseCode.toLowerCase().contains(queryLower) ||
                   course.courseTitle.toLowerCase().contains(queryLower);
          }).toList();

    return ListView.builder(
      itemCount: suggestions.length,
      itemBuilder: (context, index) {
        final course = suggestions[index];
        return ListTile(
          title: Text(course.courseTitle),
          subtitle: Text(course.courseCode),
          onTap: () => close(context, course),
        );
      },
    );
  }
}