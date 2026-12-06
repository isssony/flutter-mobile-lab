
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

final notifications = FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await notifications.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      ),
    ),
  );

  runApp(const MobileLabApp());
}

class MobileLabApp extends StatelessWidget {
  const MobileLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mobile Lab',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.deepPurple,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        '/second': (context) => const SecondScreen(),
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<String> messageFuture;

  @override
  void initState() {
    super.initState();
    messageFuture = loadMessage();
  }

  // Future<String> возвращает строку не сразу,
  // а после завершения асинхронной операции.
  Future<String> loadMessage() async {
    await Future.delayed(const Duration(seconds: 3));

    return 'Данные успешно загружены через 3 секунды!';
  }

  void reloadMessage() {
    setState(() {
      messageFuture = loadMessage();
    });
  }

  Future<void> sendLocalNotification() async {
    try {
      // Для браузера разрешение нужно запрашивать
      // после нажатия кнопки пользователем.
      if (kIsWeb) {
        final web = notifications
            .resolvePlatformSpecificImplementation<
              WebFlutterLocalNotificationsPlugin
            >();

        if (web != null &&
            web.permissionStatus !=
                WebNotificationPermission.granted) {
          await web.requestNotificationsPermission();
        }

        if (web != null &&
            web.permissionStatus !=
                WebNotificationPermission.granted) {
          showMessage('Разрешение на уведомления не получено');
          return;
        }
      } else {
        final android = notifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();

        if (android != null) {
          final allowed =
              await android.requestNotificationsPermission();

          if (allowed == false) {
            showMessage('Разреши уведомления в настройках Android');
            return;
          }
        }
      }

      await notifications.show(
        id: 1,
        title: 'Привет из Mobile Lab!',
        body: 'Это локальное уведомление Flutter.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'mobile_lab_channel',
            'Уведомления',
            channelDescription:
                'Проверка локальных уведомлений',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );

      showMessage('Команда показа уведомления выполнена');
    } catch (error) {
      showMessage('Ошибка уведомления: $error');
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мобильная разработка'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'мяумяумяу',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'FutureBuilder · Уведомления · Навигация',
          ),
          const SizedBox(height: 24),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '1. FutureBuilder<String>',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  FutureBuilder<String>(
                    future: messageFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Column(
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 12),
                            Text('Ожидание 3 секунды...'),
                          ],
                        );
                      }

                      if (snapshot.hasError) {
                        return Text(
                          'Ошибка: ${snapshot.error}',
                        );
                      }

                      if (snapshot.hasData) {
                        return Text(
                          snapshot.data!,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.green,
                          ),
                        );
                      }

                      return const Text('Нет данных');
                    },
                  ),

                  const SizedBox(height: 18),
                  FilledButton.tonal(
                    onPressed: reloadMessage,
                    child: const Text('Повторить загрузку'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '2. Локальные уведомления',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Отправляем тестовое уведомление '
                    'на устройство или в браузер.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: sendLocalNotification,
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                    ),
                    label: const Text('Показать уведомление'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '3. Navigator.pushNamed',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Переход между экранами по имени маршрута.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, '/second');
                    },
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Открыть второй экран'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SecondScreen extends StatelessWidget {
  const SecondScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Второй экран'),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: Colors.green,
              size: 72,
            ),
            const SizedBox(height: 16),
            const Text(
              'Переход через pushNamed выполнен!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Вернуться назад'),
            ),
          ],
        ),
      ),
    );
  }
}
