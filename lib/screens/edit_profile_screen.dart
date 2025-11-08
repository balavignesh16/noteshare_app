// lib/screens/edit_profile_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:noteshare_app/data/course_data.dart';
import 'package:noteshare_app/screens/upload_screen.dart'; // Re-using the CourseSearchDelegate

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({Key? key}) : super(key: key);

  @override
  _EditProfileScreenState createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  List<String> _subscribedCourses = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSubscribedCourses();
  }

  Future<void> _loadSubscribedCourses() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (mounted) {
        setState(() {
          _subscribedCourses = List<String>.from(userDoc.data()?['subscribedCourses'] ?? []);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectCourseToAdd() async {
    final Course? selected = await showSearch<Course?>(
      context: context,
      delegate: CourseSearchDelegate(),
    );

    if (selected != null && !_subscribedCourses.contains(selected.displayValue)) {
      setState(() {
        _subscribedCourses.add(selected.displayValue);
        _subscribedCourses.sort(); // Keep the list sorted
      });
    }
  }

  void _removeCourse(String course) {
    setState(() {
      _subscribedCourses.remove(course);
    });
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
          'subscribedCourses': _subscribedCourses,
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Subscriptions updated successfully!'), backgroundColor: Colors.green),
          );
          Navigator.of(context).pop();
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save changes: ${e.toString()}')),
        );
      } finally {
        if (mounted) {
          setState(() => _isSaving = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Subscriptions'),
        actions: [
          _isSaving 
          ? const Padding(padding: EdgeInsets.all(16.0), child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator()))
          : IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveChanges,
            tooltip: 'Save Changes',
          )
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              Text(
                'Your Courses',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _subscribedCourses.isEmpty
              ? const Text('You have no subscribed courses.')
              : Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: _subscribedCourses.map((course) => Chip(
                    label: Text(course.split(' - ')[1]),
                    onDeleted: () => _removeCourse(course),
                    deleteIcon: const Icon(Icons.cancel, size: 18),
                  )).toList(),
                ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: _selectCourseToAdd,
                icon: const Icon(Icons.add),
                label: const Text('Add a Course'),
              ),
            ],
          ),
    );
  }
}