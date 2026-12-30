// Langkah 4 — Halaman Galeri
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../screens/home_screen.dart';
import '../services/photo_service.dart';
import '../utils/photo_formatters.dart';
import 'photo_detail_page.dart';

class GalleryPage extends StatefulWidget {
  final PhotoService? service;

  const GalleryPage({super.key, this.service});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  late final PhotoService _service;
  List<File> _photos = [];
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? PhotoService();
    _loadPhotos();
    _recoverLostPhotos();
  }

  Future<void> _loadPhotos() async {
    final photos = await _service.loadPhotos();
    if (!mounted) return;
    setState(() => _photos = photos);
  }

  Future<void> _recoverLostPhotos() async {
    try {
      final recovered = await _service.recoverLostPhotos();
      if (!mounted || recovered.isEmpty) return;
      await _loadPhotos();
      if (!mounted) return;
      _showSnackBar('${recovered.length} foto yang tertunda berhasil dipulihkan.');
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal memulihkan foto: $e');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _runPhotoAction(Future<int> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final addedCount = await action();
      if (addedCount > 0) {
        await _loadPhotos();
        if (mounted) {
          _showSnackBar('$addedCount foto tersimpan ke galeri.');
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Gagal mengambil foto: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _addPhoto(ImageSource source) async {
    await _runPhotoAction(() async {
      final file = await _service.addPhoto(source);
      return file == null ? 0 : 1;
    });
  }

  Future<void> _addMultiplePhotos() async {
    await _runPhotoAction(() async {
      final files = await _service.addMultiplePhotos();
      return files.length;
    });
  }

  void _showSourcePicker() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Text(
                  'Tambah Foto',
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.photo_camera_outlined),
                ),
                title: const Text('Kamera'),
                subtitle: const Text('Ambil foto baru langsung dari kamera'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _addPhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.photo_library_outlined),
                ),
                title: const Text('Galeri'),
                subtitle: const Text('Pilih satu foto dari galeri'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _addPhoto(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.collections_outlined),
                ),
                title: const Text('Galeri (banyak foto)'),
                subtitle: const Text('Pilih beberapa foto sekaligus'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _addMultiplePhotos();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDetail(File file) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => PhotoDetailPage(file: file, service: _service),
      ),
    );
    if (deleted == true) _loadPhotos();
  }

  int _responsiveColumnCount(double width) {
    if (width >= 900) return 5;
    if (width >= 600) return 4;
    return 3;
  }

  Widget _buildEmptyState(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.photo_library_outlined,
                size: 48,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Belum ada foto. Tekan tombol +',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Foto yang diambil dari kamera atau galeri akan disimpan permanen di perangkat.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoGrid(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
          child: Row(
            children: [
              Chip(
                avatar: const Icon(Icons.photo_outlined, size: 16),
                label: Text('${_photos.length} foto tersimpan'),
                visualDensity: VisualDensity.compact,
              ),
              const Spacer(),
              Text(
                'Ketuk foto untuk detail',
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadPhotos,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = _responsiveColumnCount(constraints.maxWidth);
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                  itemCount: _photos.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemBuilder: (context, index) {
                    final file = _photos[index];
                    final dateLabel = file.existsSync()
                        ? formatShortDate(file.lastModifiedSync())
                        : '';
                    return _PhotoGridTile(
                      file: file,
                      dateLabel: dateLabel,
                      onTap: () => _openDetail(file),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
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
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
              await _loadPhotos();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isBusy) const LinearProgressIndicator(minHeight: 3),
          Expanded(
            child: _photos.isEmpty
                ? _buildEmptyState(context)
                : _buildPhotoGrid(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isBusy ? null : _showSourcePicker,
        icon: const Icon(Icons.add_a_photo),
        label: const Text('Tambah Foto'),
      ),
    );
  }
}

class _PhotoGridTile extends StatelessWidget {
  final File file;
  final String dateLabel;
  final VoidCallback onTap;

  const _PhotoGridTile({
    required this.file,
    required this.dateLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Hero(
                tag: file.path,
                child: Image.file(
                  file,
                  fit: BoxFit.cover,
                  cacheWidth: 500,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    Icons.broken_image_outlined,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (dateLabel.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black54, Colors.transparent],
                      ),
                    ),
                    child: Text(
                      dateLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
