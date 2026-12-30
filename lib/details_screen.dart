import 'library_screens.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class DetailsScreen extends StatefulWidget {
  final int id;
  const DetailsScreen({super.key, required this.id});

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  late final Future<Map<String, dynamic>> _game = _load();

  Future<Map<String, dynamic>> _load() async {
    final response = await http.get(
      Uri.parse('https://www.freetogame.com/api/game?id=${widget.id}'),
    );
    if (response.statusCode != 200) {
      throw Exception('Could not load the game');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Game Details')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _game,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load the game'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final game = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Image.network(game['thumbnail']),
              const SizedBox(height: 12),
              Text(game['title'], style: const TextStyle(fontSize: 26)),
              Text('Publisher: ${game['publisher']}'),
              Text('Release date: ${game['release_date']}'), GameActions(id: game['id'], title: game['title'], image: game['thumbnail']),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () =>
                    _open(ScreenshotsScreen(shots: game['screenshots'] ?? [])),
                child: const Text('Screenshots'),
              ),
              FilledButton(
                onPressed: () => _open(RequirementsScreen(
                  data: game['minimum_system_requirements'],
                )),
                child: const Text('System Requirements'),
              ),
              const SizedBox(height: 12),
              Text(game['description']),
            ],
          );
        },
      ),
    );
  }
}

class ScreenshotsScreen extends StatelessWidget {
  final List<dynamic> shots;
  const ScreenshotsScreen({super.key, required this.shots});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Screenshots')),
      body: shots.isEmpty
          ? const Center(child: Text('No screenshots'))
          : PageView.builder(
              itemCount: shots.length,
              itemBuilder: (_, i) => Image.network(shots[i]['image']),
            ),
    );
  }
}

class RequirementsScreen extends StatelessWidget {
  final Map<String, dynamic>? data;
  const RequirementsScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('System Requirements')),
      body: data == null
          ? const Center(child: Text('No requirements (browser game)'))
          : ListView(
              children: [
                for (final entry in data!.entries)
                  ListTile(
                    title: Text(entry.key.toUpperCase()),
                    subtitle: Text('${entry.value ?? '-'}'),
                  ),
              ],
            ),
    );
  }
}