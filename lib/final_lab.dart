
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'controllers/final_lab_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  Get.put(FinalLabController());

  runApp(
    MaterialApp(
      title: 'Final Mobile Lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.deepPurple,
      ),
      home: FinalLab(),
    ),
  );
}

class FinalLab extends StatelessWidget {
  FinalLab({super.key});

  // Вариант 1: GetXController во внешнем файле.
  final controller = Get.find<FinalLabController>();

  // Вариант 2: .obs прямо внутри виджета.
  final localCounter = 0.obs;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Final Mobile Lab'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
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
            'GetX · HTTP · Rx · SharedPreferences',
          ),
          const SizedBox(height: 20),

          // HTTP + GetX
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  const Text(
                    '1. HTTP + GetX',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  const Text(
                    'JSON загружается с httpbin.org '
                    'автоматически каждые 20 секунд.',
                  ),

                  const SizedBox(height: 12),

                  Obx(() => Text(
                        controller.status.value,
                      )),

                  const SizedBox(height: 8),

                  Obx(() => Text(
                        'Количество запросов: '
                        '${controller.requestCount.value}',
                      )),

                  Obx(() => Text(
                        'Последнее обновление: '
                        '${controller.lastUpdate.value}',
                      )),

                  const SizedBox(height: 12),

                  Obx(() {
                    if (controller.isLoading.value) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    return const SizedBox.shrink();
                  }),

                  const SizedBox(height: 12),

                  FilledButton(
                    onPressed: controller.fetchData,
                    child: const Text('Обновить вручную'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // JSON в виде списка
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  const Text(
                    '2. JSON → список',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Obx(() {
                    if (controller.titles.isEmpty) {
                      return const Text(
                        'Пока нет данных',
                      );
                    }

                    return Column(
                      children: controller.titles
                          .map(
                            (title) => ListTile(
                              leading: const Icon(
                                Icons.article_outlined,
                              ),
                              title: Text(title),
                            ),
                          )
                          .toList(),
                    );
                  }),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Картинка через HTTP
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    '3. Изображение с HTTP-сервера',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  Image.network(
                    'https://httpbin.org/image/png',
                    height: 160,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stack) {
                      return const Text(
                        'Не удалось загрузить изображение',
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // SharedPreferences
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    '4. SharedPreferences',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  const Text(
                    'счетчик сохраняется '
                    'после перезапуска приложения.',
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 16),

                  Obx(() => Text(
                        '${controller.savedCounter.value}',
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                        ),
                      )),

                  FilledButton(
                    onPressed: controller.incrementCounter,
                    child: const Text('+1 и сохранить'),
                  ),

                  TextButton(
                    onPressed: controller.resetCounter,
                    child: const Text('сбросить'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Rx без отдельного контроллера
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    '5. .obs без контроллера',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  Obx(() => Text(
                        'счетчик: ${localCounter.value}',
                        style: const TextStyle(
                          fontSize: 24,
                        ),
                      )),

                  FilledButton.tonal(
                    onPressed: () {
                      localCounter.value++;
                    },
                    child: const Text('увеличить'),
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
