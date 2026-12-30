import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'details_screen.dart';
import 'login_screen.dart';

final themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);

Future<void> loadTheme() async {
  final prefs = await SharedPreferences.getInstance();
  final dark = prefs.getBool('dark') ?? true;
  themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
}

CollectionReference<Map<String, dynamic>> userList(String name) {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection(name);
}

class GameActions extends StatelessWidget {
  final int id;
  final String title;
  final String image;
  const GameActions({
    super.key,
    required this.id,
    required this.title,
    required this.image,
  });

  Map<String, dynamic> get _info => {'id': id, 'title': title, 'image': image};

  @override
  Widget build(BuildContext context) {
    final wish = userList('wishlist').doc('$id');
    final rating = userList('ratings').doc('$id');
    return Column(
      children: [
        StreamBuilder(
          stream: wish.snapshots(),
          builder: (context, snapshot) {
            final saved = snapshot.data?.exists ?? false;
            return FilledButton.icon(
              onPressed: () => saved ? wish.delete() : wish.set(_info),
              icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
              label: Text(saved ? 'In wishlist' : 'Add to wishlist'),
            );
          },
        ),
        StreamBuilder(
          stream: rating.snapshots(),
          builder: (context, snapshot) {
            final stars = snapshot.data?.data()?['stars'] ?? 0;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => rating.set({..._info, 'stars': i}),
                    icon: Icon(
                      i <= stars ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class SavedGamesScreen extends StatelessWidget {
  final String title;
  final String collection;
  const SavedGamesScreen({
    super.key,
    required this.title,
    required this.collection,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: StreamBuilder(
        stream: userList(collection).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load your games'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('Nothing here yet'));
          }
          return ListView(
            children: [
              for (final doc in docs)
                ListTile(
                  leading: Image.network(doc['image'], width: 90),
                  title: Text(doc['title']),
                  subtitle: collection == 'ratings'
                      ? Text('★' * (doc['stars'] as int))
                      : null,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => doc.reference.delete(),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailsScreen(id: doc['id']),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _setDark(bool dark) async {
    themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark', dark);
  }

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person),
            title: Text(user?.displayName ?? 'Player'),
            subtitle: Text(user?.email ?? ''),
          ),
          ValueListenableBuilder(
            valueListenable: themeMode,
            builder: (context, mode, _) => SwitchListTile(
              title: const Text('Dark theme'),
              value: mode == ThemeMode.dark,
              onChanged: _setDark,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            onTap: () => _logout(context),
          ),
        ],
      ),
    );
  }
}