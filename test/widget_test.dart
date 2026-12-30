import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foto_ku/main.dart';
import 'package:foto_ku/models/note.dart';
import 'package:foto_ku/pages/gallery_page.dart';
import 'package:foto_ku/pages/photo_detail_page.dart';
import 'package:foto_ku/screens/note_form.dart';
import 'package:foto_ku/services/photo_service.dart';
import 'package:foto_ku/utils/photo_formatters.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

// 1x1 transparent PNG bytes so Image.file renders cleanly in widget tests.
final _samplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _FakeImagePicker implements ImagePicker {
  _FakeImagePicker({
    this.singleResult,
    this.multiResult = const [],
    LostDataResponse? lostDataResult,
  }) : lostDataResult = lostDataResult ?? LostDataResponse.empty();

  XFile? singleResult;
  List<XFile> multiResult;
  LostDataResponse lostDataResult;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    return singleResult;
  }

  @override
  Future<List<XFile>> pickMultiImage({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    int? limit,
    bool requestFullMetadata = true,
  }) async {
    return multiResult;
  }

  @override
  Future<LostDataResponse> retrieveLostData() async {
    return lostDataResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ThrowingLostDataPicker implements ImagePicker {
  @override
  Future<LostDataResponse> retrieveLostData() {
    throw MissingPluginException('not available in test');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingPhotoService extends PhotoService {
  _RecordingPhotoService({super.picker, super.directoryProvider});

  final List<File> deletedFiles = [];

  @override
  Future<void> deletePhoto(File file) async {
    deletedFiles.add(file);
  }
}

File _createTempImage(Directory dir, String name) {
  final file = File(p.join(dir.path, name));
  file.writeAsBytesSync(_samplePngBytes);
  return file;
}

Future<void> _pumpWithIO(
  WidgetTester tester,
  bool Function() condition,
) async {
  for (var i = 0; i < 50; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (condition() &&
        find.byType(LinearProgressIndicator).evaluate().isEmpty) {
      break;
    }
  }
  await tester.pumpAndSettle();
}

void main() {
  group('Tugas 1 - Model Note dengan image_path', () {
    test('toMap dan fromMap menyimpan dan membaca image_path', () {
      final note = Note(
        id: 7,
        title: 'Struk Belanja',
        content: 'Foto bukti pembayaran',
        imagePath: '/data/user/0/com.example.foto_ku/app_flutter/photos/foto_1.jpg',
      );

      final map = note.toMap();
      expect(map['id'], 7);
      expect(map['title'], 'Struk Belanja');
      expect(map['content'], 'Foto bukti pembayaran');
      expect(
        map['image_path'],
        '/data/user/0/com.example.foto_ku/app_flutter/photos/foto_1.jpg',
      );

      final restored = Note.fromMap(map);
      expect(restored.id, 7);
      expect(restored.title, 'Struk Belanja');
      expect(restored.content, 'Foto bukti pembayaran');
      expect(restored.imagePath, note.imagePath);
    });

    test('fromMap mendukung catatan lama dengan image_path null', () {
      final note = Note.fromMap({
        'id': 1,
        'title': 'Catatan Lama',
        'content': 'Tanpa foto',
        'image_path': null,
      });

      expect(note.imagePath, isNull);
    });
  });

  group('Tugas 3 & Nilai Tambahan - PhotoService', () {
    late Directory tempRoot;
    late Directory cacheDir;
    late Directory docsDir;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('fotoku_test_');
      cacheDir = Directory(p.join(tempRoot.path, 'cache'))..createSync();
      docsDir = Directory(p.join(tempRoot.path, 'docs'))..createSync();
    });

    tearDown(() {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      if (tempRoot.existsSync()) {
        try {
          tempRoot.deleteSync(recursive: true);
        } on FileSystemException {
          // Di Windows, handle file sementara di temp dapat dilepas sedikit terlambat.
        }
      }
    });

    test('addPhoto menyalin satu foto dari cache ke folder permanen', () async {
      final cached = _createTempImage(cacheDir, 'single.png');
      final service = PhotoService(
        picker: _FakeImagePicker(singleResult: XFile(cached.path)),
        directoryProvider: () async => docsDir,
      );

      final saved = await service.addPhoto(ImageSource.camera);
      expect(saved, isNotNull);
      expect(saved!.existsSync(), isTrue);
      expect(p.dirname(saved.path), p.join(docsDir.path, 'photos'));
    });

    test('addMultiplePhotos menyalin semua foto dengan nama unik', () async {
      final c1 = _createTempImage(cacheDir, 'img_a.png');
      final c2 = _createTempImage(cacheDir, 'img_b.png');
      final c3 = _createTempImage(cacheDir, 'img_c.png');

      final service = PhotoService(
        picker: _FakeImagePicker(
          multiResult: [XFile(c1.path), XFile(c2.path), XFile(c3.path)],
        ),
        directoryProvider: () async => docsDir,
      );

      final saved = await service.addMultiplePhotos();
      expect(saved, hasLength(3));

      final names = saved.map((f) => p.basename(f.path)).toSet();
      expect(names, hasLength(3));
      for (final file in saved) {
        expect(file.existsSync(), isTrue);
        expect(p.dirname(file.path), p.join(docsDir.path, 'photos'));
      }

      final loaded = await service.loadPhotos();
      expect(loaded, hasLength(3));
    });

    test('recoverLostPhotos memulihkan foto tunggal yang tertunda', () async {
      final cached = _createTempImage(cacheDir, 'lost.png');
      final service = PhotoService(
        picker: _FakeImagePicker(
          lostDataResult: LostDataResponse(
            file: XFile(cached.path),
            type: RetrieveType.image,
          ),
        ),
        directoryProvider: () async => docsDir,
      );

      final recovered = await service.recoverLostPhotos();
      expect(recovered, hasLength(1));
      expect(recovered.first.existsSync(), isTrue);
    });

    test('deletePhoto menghapus file foto dari folder permanen', () async {
      final cached = _createTempImage(cacheDir, 'to_delete.png');
      final service = PhotoService(
        picker: _FakeImagePicker(singleResult: XFile(cached.path)),
        directoryProvider: () async => docsDir,
      );

      final saved = await service.addPhoto(ImageSource.gallery);
      expect(saved, isNotNull);
      expect(saved!.existsSync(), isTrue);

      await service.deletePhoto(saved);
      expect(saved.existsSync(), isFalse);
      expect(await service.loadPhotos(), isEmpty);
    });

    test('recoverLostPhotos menangani MissingPluginException tanpa error', () async {
      final failingService = PhotoService(
        picker: _ThrowingLostDataPicker(),
        directoryProvider: () async => docsDir,
      );

      expect(await failingService.recoverLostPhotos(), isEmpty);
    });
  });

  group('Formatter tanggal & ukuran file', () {
    test('formatPhotoDate dan formatShortDate menghasilkan format Indonesia', () {
      final dt = DateTime(2026, 12, 30, 9, 5);
      expect(formatPhotoDate(dt), '30 Desember 2026 • 09:05');
      expect(formatShortDate(dt), '30/12');
      expect(formatFileSize(512), '512 B');
      expect(formatFileSize(2048), '2.0 KB');
    });
  });

  group('Widget tests - GalleryPage, PhotoDetailPage, & NoteForm', () {
    late Directory tempRoot;
    late Directory cacheDir;
    late Directory docsDir;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('fotoku_widget_');
      cacheDir = Directory(p.join(tempRoot.path, 'cache'))..createSync();
      docsDir = Directory(p.join(tempRoot.path, 'docs'))..createSync();
    });

    tearDown(() {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      if (tempRoot.existsSync()) {
        try {
          tempRoot.deleteSync(recursive: true);
        } on FileSystemException {
          // Di Windows, handle file sementara di temp dapat dilepas sedikit terlambat.
        }
      }
    });

    testWidgets('Halaman utama menampilkan galeri kosong', (tester) async {
      await tester.pumpWidget(const MyApp());
      expect(find.text('Belum ada foto. Tekan tombol +'), findsOneWidget);
      expect(find.byIcon(Icons.add_a_photo), findsOneWidget);
      expect(find.byIcon(Icons.note_alt_outlined), findsOneWidget);
    });

    testWidgets(
      'Bottom sheet menampilkan Galeri (banyak foto) dan memuat foto ke grid',
      (tester) async {
        final c1 = _createTempImage(cacheDir, 'multi_1.png');
        final c2 = _createTempImage(cacheDir, 'multi_2.png');

        final service = PhotoService(
          picker: _FakeImagePicker(
            multiResult: [XFile(c1.path), XFile(c2.path)],
          ),
          directoryProvider: () async => docsDir,
        );

        await tester.pumpWidget(MaterialApp(home: GalleryPage(service: service)));
        await tester.pumpAndSettle();

        expect(find.text('Belum ada foto. Tekan tombol +'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.add_a_photo));
        await tester.pumpAndSettle();

        expect(find.text('Kamera'), findsOneWidget);
        expect(find.text('Galeri'), findsOneWidget);
        expect(find.text('Galeri (banyak foto)'), findsOneWidget);

        await tester.tap(find.text('Galeri (banyak foto)'));
        await tester.pump();

        final photosDir = Directory(p.join(docsDir.path, 'photos'));
        await _pumpWithIO(
          tester,
          () => photosDir.existsSync() && photosDir.listSync().length >= 2,
        );

        expect(find.text('2 foto tersimpan'), findsOneWidget);
        expect(find.text('Belum ada foto. Tekan tombol +'), findsNothing);
      },
    );

    testWidgets(
      'PhotoDetailPage menampilkan tanggal foto dan dialog konfirmasi hapus',
      (tester) async {
        final photo = _createTempImage(docsDir, 'detail_test.png');
        final expectedDate = formatPhotoDate(photo.lastModifiedSync());

        final service = _RecordingPhotoService(
          picker: _FakeImagePicker(),
          directoryProvider: () async => docsDir,
        );

        bool? poppedResult;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  poppedResult = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          PhotoDetailPage(file: photo, service: service),
                    ),
                  );
                },
                child: const Text('Buka Detail'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Detail'));
        await tester.pumpAndSettle();

        expect(find.text('Diambil: $expectedDate'), findsOneWidget);

        // Tekan tombol hapus -> muncul dialog konfirmasi
        await tester.tap(find.byIcon(Icons.delete_outline));
        await tester.pumpAndSettle();

        expect(find.text('Hapus Foto?'), findsOneWidget);
        expect(find.text('Batal'), findsOneWidget);
        expect(find.text('Hapus'), findsOneWidget);

        // Pilih Batal -> foto tidak dihapus dan tetap di detail
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(service.deletedFiles, isEmpty);
        expect(find.text('Detail Foto'), findsOneWidget);

        // Tekan hapus lagi lalu pilih Hapus -> deletePhoto dipanggil & halaman tertutup
        await tester.tap(find.byIcon(Icons.delete_outline));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();

        expect(service.deletedFiles, hasLength(1));
        expect(service.deletedFiles.first.path, photo.path);
        expect(poppedResult, isTrue);
      },
    );

    testWidgets(
      'NoteForm dapat memilih foto untuk pratinjau dan menghapus lampiran foto',
      (tester) async {
        final cached = _createTempImage(cacheDir, 'note_cam.png');
        final service = PhotoService(
          picker: _FakeImagePicker(singleResult: XFile(cached.path)),
          directoryProvider: () async => docsDir,
        );

        await tester.pumpWidget(
          MaterialApp(home: NoteForm(photoService: service)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belum ada foto dipilih'), findsOneWidget);
        expect(find.text('Kamera'), findsOneWidget);
        expect(find.text('Galeri'), findsOneWidget);

        await tester.tap(find.text('Kamera'));
        await tester.pump();

        final photosDir = Directory(p.join(docsDir.path, 'photos'));
        await _pumpWithIO(
          tester,
          () => photosDir.existsSync() && photosDir.listSync().isNotEmpty,
        );

        expect(find.text('Belum ada foto dipilih'), findsNothing);
        expect(find.text('Hapus'), findsOneWidget);

        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();

        expect(find.text('Belum ada foto dipilih'), findsOneWidget);
      },
    );
  });
}
