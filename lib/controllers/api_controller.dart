
import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiController extends GetxController {
  final clicks = 0.obs;
  final requests = 0.obs;
  final loading = false.obs;
  final error = ''.obs;
  final updatedAt = 'Ещё не обновлялось'.obs;
  final titles = <String>[].obs;

  final _prefs = SharedPreferencesAsync();
  Timer? _timer;

  @override
  void onInit() {
    super.onInit();

    restoreCounter();
    loadJson();

    // Автоматический HTTP-запрос каждые 20 секунд.
    _timer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => loadJson(),
    );
  }

  Future<void> restoreCounter() async {
    clicks.value =
        await _prefs.getInt('mobile_lab_clicks') ?? 0;
  }

  Future<void> increment() async {
    clicks.value++;
    await _prefs.setInt('mobile_lab_clicks', clicks.value);
  }

  Future<void> loadJson() async {
    if (loading.value) return;

    loading.value = true;
    error.value = '';

    try {
      final uri = Uri.https(
        'httpbin.org',
        '/json',
        {'t': DateTime.now().millisecondsSinceEpoch.toString()},
      );

      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final data =
          jsonDecode(response.body) as Map<String, dynamic>;

      final slideshow =
          data['slideshow'] as Map<String, dynamic>;

      final slides = slideshow['slides'] as List<dynamic>;

      titles.assignAll(
        slides.map((slide) {
          final item = slide as Map<String, dynamic>;
          return item['title'].toString();
        }),
      );

      requests.value++;
      updatedAt.value = DateTime.now()
          .toLocal()
          .toString()
          .substring(0, 19);
    } catch (e) {
      error.value = e.toString();
    } finally {
      loading.value = false;
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}
