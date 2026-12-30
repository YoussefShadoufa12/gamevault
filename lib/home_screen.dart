import 'extras.dart';
import 'library_screens.dart';
import 'categories_screen.dart';
import 'details_screen.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<dynamic>> _games = _loadGames();

  Future<List<dynamic>> _loadGames() async {
    final response = await http.get(
      Uri.parse('https://www.freetogame.com/api/games?sort-by=popularity'),
    );
    if (response.statusCode != 200) {
      throw Exception('Could not load games');
    }
    return jsonDecode(response.body) as List<dynamic>;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GameVault'), actions: [IconButton(icon: const Icon(Icons.favorite), onPressed: () => openScreen(context, const SavedGamesScreen(title: 'Wishlist', collection: 'wishlist'))), IconButton(icon: const Icon(Icons.star), onPressed: () => openScreen(context, const SavedGamesScreen(title: 'My Ratings', collection: 'ratings'))), IconButton(icon: const Icon(Icons.person), onPressed: () => openScreen(context, const ProfileScreen())), IconButton(icon: const Icon(Icons.category), onPressed: () => openScreen(context, const CategoriesScreen())), IconButton(icon: const Icon(Icons.filter_list), onPressed: () => openScreen(context, const PlatformFilterScreen()))]),
      body: FutureBuilder<List<dynamic>>(
        future: _games,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: FilledButton(
                onPressed: () => setState(() {
                  _games = _loadGames();
                }),
                child: const Text('Try again'),
              ),
            );
          }
          final games = snapshot.data!;
          return ListView.builder(
            itemCount: games.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) return const GameOfWeek(); final game = games[i - 1];
              return ListTile(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsScreen(id: game['id']))),
                leading: Image.network(
                  game['thumbnail'],
                  width: 90,
                  fit: BoxFit.cover,
                ),
                title: Text(game['title']),
                subtitle: Text('${game['genre']} · ${game['platform']}'),
              );
            },
          );
        },
      ),
      bottomNavigationBar: const SafeArea(child: AttributionLink()),
    );
  }
}