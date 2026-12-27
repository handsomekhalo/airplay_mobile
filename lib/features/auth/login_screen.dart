
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import 'auth_api.dart';
import 'auth_storage.dart';
import '../player/player_controller.dart';
import '../tracks/browse_tracks_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.player});

  final PlayerController player;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  String? error;

  Future<void> login() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final response = await AuthApi.login(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      if (response['status'] != 'success' ||
          response['token'] is! String) {
        throw Exception('Invalid login response');
      }

      await AuthStorage.saveToken(response['token'] as String);

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => BrowseTracksScreen(player: widget.player),
        ),
      );
    } on DioException catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.response?.data is Map
            ? (e.response?.data['message']?.toString() ??
                'Login failed')
            : 'Unable to connect to the server';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = 'Login failed. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        title: const Text('AirPlay Africa'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.music_note,
                size: 72,
                color: Color(0xFFFF6B35),
              ),
              const SizedBox(height: 24),
              const Text(
                'Welcome Back',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: isLoading ? null : login,
                child: isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Login'),
              ),
              if (error != null) ...[
                const SizedBox(height: 16),
                Text(
                  error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
