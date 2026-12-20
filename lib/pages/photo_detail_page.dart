// Langkah 5 — Halaman Detail Foto
import 'dart:io';

import 'package:flutter/material.dart';

import '../services/photo_service.dart';

class PhotoDetailPage extends StatelessWidget {
  final File file;
  const PhotoDetailPage({super.key, required this.file});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Foto'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () async {
              // TODO(Tugas 2 - wajib): tampilkan AlertDialog konfirmasi dulu.
              // Foto hanya dihapus jika pengguna memilih "Hapus".
              await PhotoService().deletePhoto(file);
              if (context.mounted) Navigator.pop(context, true);
            },
          ),
        ],
      ),
      // TODO(Tugas 2 - wajib): tampilkan tanggal foto di bawah gambar.
      // Petunjuk: file.lastModifiedSync()
      body: Center(child: InteractiveViewer(child: Image.file(file))),
    );
  }
}
