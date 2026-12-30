import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'details_screen.dart';
import 'home_screen.dart';

class GameOfWeek extends StatefulWidget {
  const GameOfWeek({super.key});

  @override
  State<GameOfWeek> createState() => _GameOfWeekState();
}

class _GameOfWeekState extends State<GameOfWeek> {
  late final Future<Map<String, dynamic>> _game = _load();

  Future<Map<String, dynamic>> _load() async {
    final config = FirebaseRemoteConfig.instance;
    await config.setDefaults({'game_of_the_week': '540'});
    try {
      await config.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(minutes: 5),
      ));
      await config.fetchAndActivate();
    } catch (_) {}
    final id = config.getString('game_of_the_week');
    final response = await http.get(
      Uri.parse('https://www.freetogame.com/api/game?id=$id'),
    );
    if (response.statusCode != 200) {
      throw Exception('Could not load the game');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _game,
      builder: (context, snapshot) {
        final game = snapshot.data;
        if (game == null) return const SizedBox.shrink();
        return Card(
          margin: const EdgeInsets.all(8),
          child: ListTile(
            leading: Image.network(game['thumbnail'], width: 90),
            title: const Text('Game of the week'),
            subtitle: Text(game['title']),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DetailsScreen(id: game['id'])),
            ),
          ),
        );
      },
    );
  }
}

class AttributionLink extends StatelessWidget {
  const AttributionLink({super.key});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => launchUrl(
        Uri.parse('https://www.freetogame.com'),
        mode: LaunchMode.externalApplication,
      ),
      child: const Text('Data from FreeToGame.com'),
    );
  }
}

class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key});

  static bool _ready = false;

  Future<void> _signIn(BuildContext context) async {
    try {
      if (!_ready) {
        await GoogleSignIn.instance.initialize();
        _ready = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
      final result =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final user = result.user!;
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {'name': user.displayName, 'email': user.email},
        SetOptions(merge: true),
      );
      if (!context.mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Google sign-in failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => _signIn(context),
      icon: const Icon(Icons.login),
      label: const Text('Continue with Google'),
    );
  }
}