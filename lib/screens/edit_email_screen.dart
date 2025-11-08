import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EditEmailScreen extends StatefulWidget {
  const EditEmailScreen({Key? key}) : super(key: key);

  @override
  _EditEmailScreenState createState() => _EditEmailScreenState();
}

class _EditEmailScreenState extends State<EditEmailScreen> {
  final _newEmailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _auth = FirebaseAuth.instance;
  bool _isLoading = false;
  String? _error;

  Future<void> _updateEmail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final user = _auth.currentUser;
    if (user == null) {
      setState(() {
        _error = 'No user is logged in.';
        _isLoading = false;
      });
      return;
    }

    try {
      // 1. Create a credential with the user's *current* email and the password they just entered
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: _passwordController.text,
      );

      // 2. Re-authenticate the user with this credential
      await user.reauthenticateWithCredential(credential);

      // 3. If re-authentication is successful, update the email
      await user.updateEmail(_newEmailController.text.trim());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email updated successfully! Please log in again.'),
            backgroundColor: Colors.green,
          ),
        );
        // Log out the user so they have to log in with their new email
        await _auth.signOut();
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password') {
        _error = 'The password you entered is incorrect.';
      } else if (e.code == 'email-already-in-use') {
        _error = 'This email is already in use by another account.';
      } else {
        _error = e.message;
      }
    } catch (e) {
      _error = 'An unknown error occurred.';
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _newEmailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Change Email'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'For security, please enter your current password to make this change.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _newEmailController,
              decoration: const InputDecoration(
                labelText: 'New Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(
                labelText: 'Current Password',
                prefixIcon: Icon(Icons.lock_outline),
              ),
              obscureText: true,
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 24),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : FilledButton(
                    onPressed: _updateEmail,
                    child: const Text('Save New Email', style: TextStyle(fontSize: 16)),
                  ),
          ],
        ),
      ),
    );
  }
}