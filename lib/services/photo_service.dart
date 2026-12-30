// Langkah 3 — Service Foto
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class PhotoService {
  PhotoService({ImagePicker? picker, this.directoryProvider})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  final Future<Directory> Function()? directoryProvider;

  // Folder permanen: <dokumen aplikasi>/photos
  Future<Directory> _photoDir() async {
    final provider = directoryProvider;
    final docs = provider != null
        ? await provider()
        : await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'photos'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Menyalin satu [XFile] dari folder cache ke folder dokumen permanen.
  Future<File> _copyToPermanentDir(
    XFile picked,
    Directory dir, {
    required int timestamp,
    int? index,
  }) async {
    final rawExt = p.extension(picked.path);
    final ext = rawExt.isEmpty ? '.jpg' : rawExt;
    final suffix = index == null ? '' : '_${index.toString().padLeft(3, '0')}';

    var candidate = File(p.join(dir.path, 'foto_$timestamp$suffix$ext'));
    var collisionCounter = 1;
    while (await candidate.exists()) {
      candidate = File(
        p.join(dir.path, 'foto_$timestamp${suffix}_$collisionCounter$ext'),
      );
      collisionCounter++;
    }
    return File(picked.path).copy(candidate.path);
  }

  /// Menyalin sekumpulan [XFile] ke folder permanen dengan urutan nama unik.
  Future<List<File>> _copyAllToPermanentDir(List<XFile> pickedFiles) async {
    if (pickedFiles.isEmpty) return [];
    final dir = await _photoDir();
    final baseTimestamp = DateTime.now().millisecondsSinceEpoch;
    final savedFiles = <File>[];

    for (var i = 0; i < pickedFiles.length; i++) {
      final saved = await _copyToPermanentDir(
        pickedFiles[i],
        dir,
        timestamp: baseTimestamp,
        index: i + 1,
      );
      savedFiles.add(saved);
    }
    return savedFiles;
  }

  /// Ambil foto dari kamera atau galeri, lalu salin ke folder permanen.
  Future<File?> addPhoto(ImageSource source) async {
    final XFile? picked = await _picker.pickImage(
      source: source,
      maxWidth: 1080, // perkecil agar file tidak terlalu besar
      imageQuality: 80, // kompresi 0-100
    );
    if (picked == null) return null; // pengguna membatalkan

    final dir = await _photoDir();
    return _copyToPermanentDir(
      picked,
      dir,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Pilih banyak foto dari galeri lalu salin semuanya ke folder permanen.
  Future<List<File>> addMultiplePhotos() async {
    final List<XFile> pickedList = await _picker.pickMultiImage(
      maxWidth: 1080,
      imageQuality: 80,
    );
    return _copyAllToPermanentDir(pickedList);
  }

  /// Pulihkan foto jika Android menutup Activity saat kamera/galeri terbuka.
  Future<List<File>> recoverLostPhotos() async {
    try {
      final response = await _picker.retrieveLostData();
      if (response.isEmpty) return [];
      if (response.exception != null) {
        throw response.exception!;
      }
      if (response.type == RetrieveType.video) {
        return [];
      }

      final files = response.files;
      if (files != null && files.isNotEmpty) {
        return await _copyAllToPermanentDir(files);
      }
      final singleFile = response.file;
      if (singleFile != null) {
        return await _copyAllToPermanentDir([singleFile]);
      }
      return [];
    } on UnimplementedError {
      // retrieveLostData hanya didukung di Android.
      return [];
    } on MissingPluginException {
      return [];
    }
  }

  // Baca semua foto, yang terbaru di depan
  Future<List<File>> loadPhotos() async {
    final dir = await _photoDir();
    final files = dir.listSync().whereType<File>().toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  Future<void> deletePhoto(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
  }
}
