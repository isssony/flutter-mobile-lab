
import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class FinalLabController extends GetxController {
  final isLoading = false.obs;
  final status = 'Ожидание первого запроса'.obs;
  final lastUpdate = 'Ещё не обновлялось'.obs;
  final requestCount = 0.obs;
  final savedCounter = 0.obs;
  final titles = <String>[].obs;

  final SharedPreferencesAsync preferences =
      SharedPreferencesAsync();

  Timer? timer;

  @override
  void onInit() {
    super.onInit();

    loadCounter();
    fetchData();

    // Автоматический HTTP-запрос каждые 20 секунд.
    timer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => fetchData(),
    );
  }

  Future<void> fetchData() async {
    if (isLoading.value) return;

    isLoading.value = true;
    status.value = 'Отправляем HTTP-запрос...';

    try {
      final response = await http
          .get(Uri.parse('https://httpbin.org/json'))
          .timeout(const Duration(seconds: 12));

      requestCount.value++;

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final json = jsonDecode(response.body)
          as Map<String, dynamic>;

      final slideshow =
          json['slideshow'] as Map<String, dynamic>;

      final slides = slideshow['slides'] as List<dynamic>;

      titles.assignAll(
        slides.map((item) {
          final slide = item as Map<String, dynamic>;
          return slide['title'].toString();
        }),
      );

      status.value = 'HTTP 200 — данные получены';

      final now = DateTime.now();
      lastUpdate.value =
          '${now.hour.toString().padLeft(2, '0')}:'
          '${now.minute.toString().padLeft(2, '0')}:'
          '${now.second.toString().padLeft(2, '0')}';
    } catch (error) {
      status.value = 'Ошибка: $error';
    } finally {
      isLoading.value = false;
    }
  }

  // SharedPreferences — локальное хранение данных.
  Future<void> loadCounter() async {
    savedCounter.value =
        await preferences.getInt('final_lab_counter') ?? 0;
  }

  Future<void> incrementCounter() async {
    savedCounter.value++;
    await preferences.setInt(
      'final_lab_counter',
      savedCounter.value,
    );
  }

  Future<void> resetCounter() async {
    savedCounter.value = 0;
    await preferences.setInt('final_lab_counter', 0);
  }

  @override
  void onClose() {
    timer?.cancel();
    super.onClose();
  }
}
