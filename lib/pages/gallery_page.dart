// Langkah 4 — Halaman Galeri
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../screens/home_screen.dart';
import '../services/photo_service.dart';
import 'photo_detail_page.dart';

class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  final PhotoService _service = PhotoService();
  List<File> _photos = [];

  @override
  void initState() {
    super.initState();
    _loadPhotos();
    // TODO(Nilai tambahan): pulihkan foto yang hilang jika Android menutup
    // aplikasi saat kamera terbuka, memakai ImagePicker().retrieveLostData().
  }

  Future<void> _loadPhotos() async {
    final photos = await _service.loadPhotos();
    if (!mounted) return;
    setState(() => _photos = photos);
  }

  Future<void> _addPhoto(ImageSource source) async {
    try {
      final file = await _service.addPhoto(source);
      if (file != null) await _loadPhotos();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengambil foto: $e')));
    }
  }

  void _showSourcePicker() {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Kamera'),
              onTap: () {
                Navigator.pop(sheetContext);
                _addPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeri'),
              onTap: () {
                Navigator.pop(sheetContext);
                _addPhoto(ImageSource.gallery);
              },
            ),
            // TODO(Tugas 3 - wajib): tambahkan ListTile "Galeri (banyak foto)"
            // yang memanggil addMultiplePhotos() lalu memuat ulang grid.
          ],
        ),
      ),
    );
  }

  Future<void> _openDetail(File file) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => PhotoDetailPage(file: file)),
    );
    if (deleted == true) _loadPhotos();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FotoKu'),
        actions: [
          IconButton(
            tooltip: 'Catatan',
            icon: const Icon(Icons.note_alt_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const HomeScreen()),
            ),
          ),
        ],
      ),
      body: _photos.isEmpty
          ? const Center(child: Text('Belum ada foto. Tekan tombol +'))
          : GridView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _photos.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemBuilder: (context, index) {
                final file = _photos[index];
                return GestureDetector(
                  onTap: () => _openDetail(file),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(file, fit: BoxFit.cover),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showSourcePicker,
        child: const Icon(Icons.add_a_photo),
      ),
    );
  }
}
