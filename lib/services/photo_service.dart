// Langkah 3 — Service Foto
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class PhotoService {
  final ImagePicker _picker = ImagePicker();

  // Folder permanen: <dokumen aplikasi>/photos
  Future<Directory> _photoDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'photos'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  // Ambil foto dari kamera atau galeri, lalu salin ke folder permanen
  Future<File?> addPhoto(ImageSource source) async {
    final XFile? picked = await _picker.pickImage(
      source: source,
      maxWidth: 1080, // perkecil agar file tidak terlalu besar
      imageQuality: 80, // kompresi 0-100
    );
    if (picked == null) return null; // pengguna membatalkan

    final dir = await _photoDir();
    final fileName =
        'foto_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}';
    return File(picked.path).copy(p.join(dir.path, fileName));
  }

  // TODO(Tugas 3 - wajib): Pilih banyak foto.
  // Buat method addMultiplePhotos() yang memakai _picker.pickMultiImage(),
  // lalu salin SEMUA foto yang dipilih ke folder permanen.
  // Hati-hati: beberapa foto bisa tersalin di milidetik yang sama, jadi nama
  // file harus tetap unik (tambahkan nomor urut).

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
