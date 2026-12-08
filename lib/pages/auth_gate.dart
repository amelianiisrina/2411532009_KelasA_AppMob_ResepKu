import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:resepku/data/firestore_favorite_store.dart';
import 'package:resepku/pages/home_page.dart';
import 'package:resepku/pages/login_page.dart';
import 'package:resepku/providers/favorite_provider.dart';
import 'package:resepku/services/auth_service.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Stream<String?> _authStream;

  @override
  void initState() {
    super.initState();
    _authStream = context.read<AuthService>().authStateChanges();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: _authStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final email = snapshot.data;

        if (email == null) {
          return const LoginPage();
        }

        // Gunakan FavoriteProvider yang sudah disediakan,
        // misalnya oleh widget test.
        final existingProvider = context.read<FavoriteProvider?>();

        if (existingProvider != null) {
          return const HomePage();
        }

        final uid = context.read<AuthService>().currentUid;

        if (uid == null) {
          return const LoginPage();
        }

        return ChangeNotifierProvider(
          key: ValueKey(uid),
          create: (_) {
            final provider = FavoriteProvider(
              FirestoreFavoriteStore(uid: uid),
            );

            provider.load();
            return provider;
          },
          child: const HomePage(),
        );
      },
    );
  }
}