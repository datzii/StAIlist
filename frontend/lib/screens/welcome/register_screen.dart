import 'package:flutter/material.dart';
import '../../services/auth_api.dart';
import 'register_avatar_screen.dart';
import '../../services/local_auth_storage.dart';  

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
        styles: _selectedStyles.toList()
      );

      await LocalAuthStorage.saveSession(
        userId: result["id"],
        accessToken: '',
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
          const SnackBar(
            content: Text('Failed to register user'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      setState(() => _loading = false);
    }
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
          ],
        ),
      ),
    );
  }
}
