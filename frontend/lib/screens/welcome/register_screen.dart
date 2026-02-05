import 'package:flutter/material.dart';
import '../../services/auth_api.dart';
import '../../services/local_auth_storage.dart';
import 'register_avatar_screen.dart';

class RegisterDetailsScreen extends StatefulWidget {
  const RegisterDetailsScreen({super.key});

  @override
  State<RegisterDetailsScreen> createState() => _RegisterDetailsScreenState();
}

class _RegisterDetailsScreenState extends State<RegisterDetailsScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  bool _loading = false;
  bool _googleLoading = false;

  final List<String> _availableStyles = [
    "Casual",
    "Streetwear",
    "Formal",
    "Minimal",
    "Sporty",
    "Vintage",
    "Chic",
    "Techwear",
  ];

  final Set<String> _selectedStyles = {};

  bool get _canContinue {
    return _nameController.text.trim().isNotEmpty &&
        _emailController.text.trim().isNotEmpty &&
        _passwordController.text.trim().isNotEmpty &&
        _selectedStyles.isNotEmpty &&
        !_loading;
  }

  Future<void> _registerAndContinue() async {
    if (!_canContinue) return;

    setState(() => _loading = true);

    try {
      final result = await AuthApi.register(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        displayName: _nameController.text.trim(),
        styles: _selectedStyles.toList(),
      );

      await LocalAuthStorage.saveSession(
        userId: result["id"],
        accessToken: result["access_token"] ?? '',
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const RegisterAvatarScreen(),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to register: ${e.toString()}'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      setState(() => _loading = false);
    }
  }

  Future<void> _signUpWithGoogle() async {
    setState(() => _googleLoading = true);

    try {
      // First, authenticate with Google to get user info
      final result = await AuthApi.signInWithGoogle();
      
      // Check if this is a new user who needs to complete registration
      if (result["is_new_user"] == true) {
        // Show dialog to collect display name and styles
        if (!mounted) return;
        await _showGoogleRegistrationDialog(result);
      } else {
        // Existing user, proceed to main app
        await LocalAuthStorage.saveSession(
          userId: result["id"],
          accessToken: result["access_token"] ?? '',
        );

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const RegisterAvatarScreen(),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to sign up with Google: ${e.toString()}'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      setState(() => _googleLoading = false);
    }
  }

  Future<void> _showGoogleRegistrationDialog(Map<String, dynamic> googleData) async {
    final nameController = TextEditingController();
    final Set<String> selectedStyles = {};

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Complete Your Profile"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: "Display Name"),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Preferred Styles",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableStyles.map((style) {
                    return FilterChip(
                      label: Text(style),
                      selected: selectedStyles.contains(style),
                      onSelected: (selected) {
                        setDialogState(() {
                          selected
                              ? selectedStyles.add(style)
                              : selectedStyles.remove(style);
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: nameController.text.trim().isEmpty ||
                      selectedStyles.isEmpty
                  ? null
                  : () async {
                      try {
                        final result = await AuthApi.registerWithGoogle(
                          idToken: googleData["id_token"],
                          accessToken: googleData["access_token"],
                          email: googleData["email"],
                          displayName: nameController.text.trim(),
                          styles: selectedStyles.toList(),
                        );

                        await LocalAuthStorage.saveSession(
                          userId: result["id"],
                          accessToken: result["access_token"] ?? '',
                        );

                        if (!mounted) return;
                        Navigator.pop(context); // Close dialog
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterAvatarScreen(),
                          ),
                        );
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Registration failed: ${e.toString()}'),
                            ),
                          );
                        }
                      }
                    },
              child: const Text("Complete"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Create account")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Tell us about you",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),

            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Display name"),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: "Email"),
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(labelText: "Password"),
              obscureText: true,
              onChanged: (_) => setState(() {}),
            ),

            const SizedBox(height: 32),

            const Text(
              "Preferred styles",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _availableStyles.map((style) {
                return FilterChip(
                  label: Text(style),
                  selected: _selectedStyles.contains(style),
                  onSelected: (selected) {
                    setState(() {
                      selected
                          ? _selectedStyles.add(style)
                          : _selectedStyles.remove(style);
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 40),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _canContinue ? _registerAndContinue : null,
                child: _loading
                    ? const CircularProgressIndicator()
                    : const Text("Next"),
              ),
            ),

            const SizedBox(height: 16),

            // Divider with "OR"
            Row(
              children: const [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text("OR"),
                ),
                Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 16),

            // Google Sign-Up Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: _googleLoading ? null : _signUpWithGoogle,
                icon: _googleLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Image.asset(
                        'google_logo.png',
                        height: 24,
                        width: 24,
                      ),
                label: const Text("Sign up with Google"),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.grey),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}