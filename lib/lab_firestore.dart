
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const FirestoreLab());
}

class FirestoreLab extends StatelessWidget {
  const FirestoreLab({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Firestore Lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.deepPurple,
      ),
      home: const FirestorePage(),
    );
  }
}

class FirestorePage extends StatefulWidget {
  const FirestorePage({super.key});

  @override
  State<FirestorePage> createState() => _FirestorePageState();
}

class _FirestorePageState extends State<FirestorePage> {
  final textController = TextEditingController();
  final picker = ImagePicker();

  Uint8List? imageBytes;
  String? imageName;
  bool isSaving = false;

  final posts = FirebaseFirestore.instance
      .collection('lab_posts');

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> chooseImage() async {
    try {
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1400,
      );

      if (image == null) return;

      final ext = image.name.split('.').last.toLowerCase();

      if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
        showMessage('Выбери JPG, PNG или WebP');
        return;
      }

      final bytes = await image.readAsBytes();

      if (bytes.lengthInBytes >= 5 * 1024 * 1024) {
        showMessage('Изображение должно быть меньше 5 МБ');
        return;
      }

      if (!mounted) return;

      setState(() {
        imageBytes = bytes;
        imageName = image.name;
      });
    } catch (e) {
      showMessage('Ошибка выбора изображения: $e');
    }
  }

  Future<void> savePost() async {
    if (isSaving) return;

    final user = FirebaseAuth.instance.currentUser;
    final text = textController.text.trim();

    if (user == null) {
      showMessage('Сначала войди через Firebase');
      return;
    }

    if (text.isEmpty && imageBytes == null) {
      showMessage('Введи текст или выбери изображение');
      return;
    }

    if (text.length > 500) {
      showMessage('Максимум 500 символов');
      return;
    }

    setState(() => isSaving = true);

    try {
      String imageUrl = '';

      if (imageBytes != null) {
        final ext = imageName!.split('.').last.toLowerCase();

        final contentType = switch (ext) {
          'png' => 'image/png',
          'webp' => 'image/webp',
          _ => 'image/jpeg',
        };

        final timestamp =
            DateTime.now().microsecondsSinceEpoch;

        final storageRef = FirebaseStorage.instance
            .ref()
            .child('lab_images/${user.uid}/$timestamp.$ext');

        await storageRef.putData(
          imageBytes!,
          SettableMetadata(contentType: contentType),
        );

        imageUrl = await storageRef.getDownloadURL();
      }

      await posts.add({
        'text': text,
        'ownerUid': user.uid,
        'imageUrl': imageUrl,
        'createdAt': FieldValue.serverTimestamp(),
      });

      textController.clear();

      if (!mounted) return;

      setState(() {
        imageBytes = null;
        imageName = null;
      });

      showMessage('Запись сохранена в Firestore!');
    } catch (e) {
      showMessage('Ошибка сохранения: $e');
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  Future<void> deletePost(
    DocumentReference<Map<String, dynamic>> reference,
  ) async {
    try {
      await reference.delete();
      showMessage('Запись удалена');
    } catch (e) {
      showMessage('Ошибка удаления: $e');
    }
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firebase Firestore'),
        centerTitle: true,
      ),
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          final user = authSnapshot.data;

          if (user == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Сначала войдите через Firebase',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return StreamBuilder<
              QuerySnapshot<Map<String, dynamic>>>(
            stream: posts
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              final documents = snapshot.data?.docs ?? [];

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: documents.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Создать запись',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),

                        TextField(
                          controller: textController,
                          maxLines: 3,
                          maxLength: 500,
                          decoration: const InputDecoration(
                            labelText: 'Текст',
                            hintText: 'Напишите что-нибудь...',
                            border: OutlineInputBorder(),
                          ),
                        ),

                        OutlinedButton.icon(
                          onPressed: isSaving
                              ? null
                              : chooseImage,
                          icon: const Icon(Icons.image),
                          label: const Text(
                            'Выбрать изображение',
                          ),
                        ),

                        if (imageBytes != null) ...[
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius:
                                BorderRadius.circular(12),
                            child: Image.memory(
                              imageBytes!,
                              height: 160,
                              fit: BoxFit.contain,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                imageBytes = null;
                                imageName = null;
                              });
                            },
                            child: const Text(
                              'Убрать изображение',
                            ),
                          ),
                        ],

                        const SizedBox(height: 12),

                        FilledButton.icon(
                          onPressed: isSaving
                              ? null
                              : savePost,
                          icon: isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save),
                          label: Text(
                            isSaving
                                ? 'Сохранение...'
                                : 'Сохранить в Firestore',
                          ),
                        ),

                        const SizedBox(height: 24),

                        const Text(
                          'Записи из базы данных',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        if (snapshot.hasError)
                          Text(
                            'Ошибка Firestore: ${snapshot.error}',
                          )
                        else if (snapshot.connectionState ==
                                ConnectionState.waiting)
                          const Center(
                            child: CircularProgressIndicator(),
                          )
                        else if (documents.isEmpty)
                          const Text(
                            'Записей пока нет',
                          ),

                        const SizedBox(height: 8),
                      ],
                    );
                  }

                  final document = documents[index - 1];
                  final data = document.data();

                  final text =
                      (data['text'] ?? '').toString();

                  final imageUrl =
                      (data['imageUrl'] ?? '').toString();

                  final ownerUid =
                      (data['ownerUid'] ?? '').toString();

                  final isOwner = ownerUid == user.uid;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          if (text.isNotEmpty)
                            Text(
                              text,
                              style:
                                  const TextStyle(fontSize: 16),
                            ),

                          if (imageUrl.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(10),
                              child: Image.network(
                                imageUrl,
                                height: 180,
                                fit: BoxFit.contain,
                                errorBuilder:
                                    (context, error, stack) {
                                  return const Text(
                                    'Не удалось загрузить фото',
                                  );
                                },
                              ),
                            ),
                          ],

                          if (isOwner)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () =>
                                    deletePost(document.reference),
                                icon: const Icon(
                                  Icons.delete_outline,
                                ),
                                label: const Text('Удалить'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
