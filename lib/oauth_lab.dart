
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_database/firebase_database.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'firebase_options.dart';

const callbackUrl = 'io.isssony.mobilelab://login-callback/';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await sb.Supabase.initialize(
    url: 'https://ailndpxbmmwgebuvlsix.supabase.co',
    publishableKey: 'sb_publishable_rxbWjEOQASgfB5JmUVF07A_tor84chh',
  );

debugPrint('ПРОВЕРКА: начинаем Firebase');
debugPrint('ПРОВЕРКА 1: начинаем Firebase');

try {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  ).timeout(const Duration(seconds: 15));

  debugPrint('ПРОВЕРКА 2: Firebase запущен');
} catch (e, stack) {
  debugPrint('ОШИБКА FIREBASE: $e');
  debugPrintStack(stackTrace: stack);
  rethrow;
}

debugPrint('ПРОВЕРКА 3: запускаем интерфейс');

runApp(const OAuthLab());
}

class OAuthLab extends StatelessWidget {
  const OAuthLab({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'OAuth Mobile Lab',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
      ),
      home: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Авторизация OAuth'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Supabase'),
                Tab(text: 'Firebase'),
              ],
            ),
          ),
          body: const TabBarView(
            children: [
              SupabaseScreen(),
              FirebaseScreen(),
            ],
          ),
        ),
      ),
    );
  }
}

// SUPABASE

class SupabaseScreen extends StatefulWidget {
  const SupabaseScreen({super.key});

  @override
  State<SupabaseScreen> createState() => _SupabaseScreenState();
}

class _SupabaseScreenState extends State<SupabaseScreen> {
  final client = sb.Supabase.instance.client;

  late final StreamSubscription<sb.AuthState> authSubscription;
  late final Stream<List<Map<String, dynamic>>> usersStream;

  bool loading = false;

  @override
  void initState() {
    super.initState();

    usersStream = client
        .from('directory_users')
        .stream(primaryKey: ['id']);

    authSubscription = client.auth.onAuthStateChange.listen((event) {
      if (mounted) setState(() {});
    });
  }

  Future<void> login(sb.OAuthProvider provider) async {
    setState(() => loading = true);

    try {
    await client.auth.signInWithOAuth(
      provider,
      redirectTo: 'io.isssony.mobilelab://login-callback/',
      authScreenLaunchMode: sb.LaunchMode.externalApplication,
    );
    } catch (error) {
      showMessage(error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> logout() async {
    try {
      await client.auth.signOut();
    } catch (error) {
      showMessage(error.toString());
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    authSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = client.auth.currentUser;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (user == null) ...[
          const Text(
            'Войти через Supabase',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          FilledButton(
            onPressed: loading
                ? null
                : () => login(sb.OAuthProvider.github),
            child: const Text('Войти через GitHub'),
          ),

          FilledButton(
            onPressed: loading
                ? null
                : () => login(sb.OAuthProvider.google),
            child: const Text('Войти через Google'),
          ),

          FilledButton(
            onPressed: loading
                ? null
                : () => login(
                    sb.OAuthProvider('custom:yandex'),
                  ),
            child: const Text('Войти через Яндекс'),
          ),

          if (loading)
            const Center(
              child: CircularProgressIndicator(),
            ),
        ] else ...[
          const Text(
            'Добро пожаловать!',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          Text(
            '${user.userMetadata?['full_name'] ?? user.userMetadata?['name'] ?? user.userMetadata?['user_name'] ?? user.email ?? 'Пользователь'}',
          ),

          const SizedBox(height: 24),
          const Text(
            'Пользователи из Supabase',
            style: TextStyle(fontSize: 18),
          ),

          StreamBuilder<List<Map<String, dynamic>>>(
            stream: usersStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('Ошибка: ${snapshot.error}');
              }

              if (!snapshot.hasData) {
                return const LinearProgressIndicator();
              }

              final users = snapshot.data!;

              if (users.isEmpty) {
                return const Text('Пользователей пока нет');
              }

              return Column(
                children: users.map((user) {
                  return ListTile(
                    leading: const Icon(Icons.person),
                    title: Text(user['id'].toString()),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 20),

          FilledButton(
            onPressed: logout,
            child: const Text('Выйти'),
          ),
        ],
      ],
    );
  }
}

// FIREBASE

class FirebaseScreen extends StatefulWidget {
  const FirebaseScreen({super.key});

  @override
  State<FirebaseScreen> createState() => _FirebaseScreenState();
}

class _FirebaseScreenState extends State<FirebaseScreen> {
  final auth = fb.FirebaseAuth.instance;

  late final DatabaseReference usersRef;

  bool loading = false;
  bool googleInitialized = false;

  @override
  void initState() {
    super.initState();

    usersRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: 'https://meow-c6c2c-default-rtdb.firebaseio.com',
    ).ref('public_users');
  }

  Future<void> githubLogin() async {
    await executeLogin(() async {
      await auth.signInWithProvider(
        fb.GithubAuthProvider(),
      );
    });
  }

  Future<void> googleLogin() async {
    await executeLogin(() async {
      if (!googleInitialized) {
        await GoogleSignIn.instance.initialize();
        googleInitialized = true;
      }

      final googleUser =
          await GoogleSignIn.instance.authenticate();

      final googleAuth = googleUser.authentication;

      if (googleAuth.idToken == null) {
        throw Exception('Google не вернул ID Token');
      }

      final credential = fb.GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      await auth.signInWithCredential(credential);
    });
  }

  Future<void> executeLogin(
    Future<void> Function() action,
  ) async {
    setState(() => loading = true);

    try {
      await action();
    } catch (error) {
      showMessage(error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> logout() async {
    try {
      await auth.signOut();

      if (googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (error) {
      showMessage(error.toString());
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<fb.User?>(
      stream: auth.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final user = authSnapshot.data;

        if (user == null) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Войти через Firebase',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),

              FilledButton(
                onPressed: loading ? null : githubLogin,
                child: const Text('Войти через GitHub'),
              ),

              FilledButton(
                onPressed: loading ? null : googleLogin,
                child: const Text('Войти через Google'),
              ),

              if (loading)
                const Center(
                  child: CircularProgressIndicator(),
                ),
            ],
          );
        }

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Добро пожаловать!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),
            Text(
              user.displayName ??
                  user.email ??
                  'Пользователь',
            ),

            const SizedBox(height: 24),
            const Text(
              'Пользователи из Firebase',
              style: TextStyle(fontSize: 18),
            ),

            StreamBuilder<DatabaseEvent>(
              stream: usersRef.onValue,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text('Ошибка: ${snapshot.error}');
                }

                if (!snapshot.hasData) {
                  return const LinearProgressIndicator();
                }

                final value = snapshot.data!.snapshot.value;

                if (value is! Map) {
                  return const Text('Пользователей пока нет');
                }

                final users = value.values
                    .whereType<Map>()
                    .map((item) => item['login']?.toString())
                    .whereType<String>()
                    .toList();

                return Column(
                  children: users.map((login) {
                    return ListTile(
                      leading: const Icon(Icons.person),
                      title: Text(login),
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 20),

            FilledButton(
              onPressed: logout,
              child: const Text('Выйти'),
            ),
          ],
        );
      },
    );
  }
}
