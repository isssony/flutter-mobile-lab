import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

// Pass the DSN at launch:
// flutter run -d chrome -t lib/glitchtip_lab.dart --dart-define=SENTRY_DSN=https://YOUR_DSN
const String glitchTipDsn = String.fromEnvironment('SENTRY_DSN');

Future<void> main() async {
  // SentryFlutter initializes the Flutter binding itself, in the same Zone as runApp.
  // Calling WidgetsFlutterBinding.ensureInitialized() before SentryFlutter.init
  // can cause an AssertionError: Zone mismatch on Flutter Web.

  // Keep the demo usable even before a GlitchTip project is created.
  if (glitchTipDsn.isEmpty) {
    runApp(const GlitchTipLab(isConfigured: false));
    return;
  }

  await SentryFlutter.init(
    (options) {
      options.dsn = glitchTipDsn;
      options.tracesSampleRate = 0.01;
      options.enableAutoSessionTracking = false;
      options.sendDefaultPii = false;
    },
    appRunner: () => runApp(const GlitchTipLab(isConfigured: true)),
  );
}

class GlitchTipLab extends StatelessWidget {
  const GlitchTipLab({super.key, required this.isConfigured});

  final bool isConfigured;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GlitchTip — Flutter Lab',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6844C1)),
        useMaterial3: true,
      ),
      home: GlitchTipHome(isConfigured: isConfigured),
    );
  }
}

class GlitchTipHome extends StatelessWidget {
  const GlitchTipHome({super.key, required this.isConfigured});

  final bool isConfigured;

  Future<void> _sendTestError(BuildContext context) async {
    try {
      throw StateError('Test GlitchTip error from Flutter Mobile Lab');
    } catch (error, stackTrace) {
      await Sentry.captureException(error, stackTrace: stackTrace);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Тестовое событие передано'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GlitchTip — мониторинг ошибок')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  isConfigured ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                  size: 60,
                ),
                const SizedBox(height: 16),
                Text(
                  isConfigured ? 'GlitchTip подключён' : 'GlitchTip пока не подключён',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  isConfigured
                      ? ''
                      : '',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: isConfigured ? () => _sendTestError(context) : null,
                  icon: const Icon(Icons.bug_report_outlined),
                  label: const Text('Отправить тестовую ошибку'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
