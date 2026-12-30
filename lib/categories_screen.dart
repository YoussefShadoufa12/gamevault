import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'details_screen.dart';

void openScreen(BuildContext context, Widget screen) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  static const categories = [
    'mmorpg',
    'shooter',
    'strategy',
    'racing',
    'moba',
    'sports',
    'fighting',
    'card',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: ListView(
        children: [
          for (final c in categories)
            ListTile(
              title: Text(c.toUpperCase()),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openScreen(
                context,
                GamesListScreen(title: c, params: {'category': c}),
              ),
            ),
        ],
      ),
    );
  }
}

class PlatformFilterScreen extends StatefulWidget {
  const PlatformFilterScreen({super.key});

  @override
  State<PlatformFilterScreen> createState() => _PlatformFilterScreenState();
}

class _PlatformFilterScreenState extends State<PlatformFilterScreen> {
  String _platform = 'pc';
  String _sort = 'popularity';

  Widget _chips(
    List<String> values,
    String selected,
    void Function(String) onPick,
  ) {
    return Wrap(
      spacing: 8,
      children: [
        for (final v in values)
          ChoiceChip(
            label: Text(v),
            selected: v == selected,
            onSelected: (_) => setState(() => onPick(v)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Platform Filter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Platform'),
          _chips(['pc', 'browser', 'all'], _platform, (v) => _platform = v),
          const SizedBox(height: 16),
          const Text('Sort by'),
          _chips(
            ['popularity', 'release-date', 'alphabetical'],
            _sort,
            (v) => _sort = v,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => openScreen(
              context,
              GamesListScreen(
                title: 'Results',
                params: {'platform': _platform, 'sort-by': _sort},
              ),
            ),
            child: const Text('Show games'),
          ),
        ],
      ),
    );
  }
}

class GamesListScreen extends StatefulWidget {
  final String title;
  final Map<String, String> params;
  const GamesListScreen({super.key, required this.title, required this.params});

  @override
  State<GamesListScreen> createState() => _GamesListScreenState();
}

class _GamesListScreenState extends State<GamesListScreen> {
  late final Future<List<dynamic>> _games = _load();

  Future<List<dynamic>> _load() async {
    final response = await http.get(
      Uri.https('www.freetogame.com', '/api/games', widget.params),
    );
    if (response.statusCode != 200) {
      throw Exception('Could not load games');
    }
    final data = jsonDecode(response.body);
    return data is List ? data : [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title.toUpperCase())),
      body: FutureBuilder<List<dynamic>>(
        future: _games,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load games'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final games = snapshot.data!;
          if (games.isEmpty) {
            return const Center(child: Text('No games found'));
          }
          return ListView.builder(
            itemCount: games.length,
            itemBuilder: (context, i) {
              final game = games[i];
              return ListTile(
                leading: Image.network(game['thumbnail'], width: 90),
                title: Text(game['title']),
                subtitle: Text(game['genre']),
                onTap: () =>
                    openScreen(context, DetailsScreen(id: game['id'])),
              );
            },
          );
        },
      ),
    );
  }
}