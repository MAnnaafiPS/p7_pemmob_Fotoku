const _indonesianMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Memformat tanggal foto lengkap dengan jam, mis. "30 Desember 2026 • 14:35".
String formatPhotoDate(DateTime dateTime) {
  final day = dateTime.day;
  final month = _indonesianMonths[dateTime.month - 1];
  final year = dateTime.year;
  final hour = dateTime.hour.toString().padLeft(2, '0');
  final minute = dateTime.minute.toString().padLeft(2, '0');
  return '$day $month $year • $hour:$minute';
}

/// Memformat tanggal ringkas untuk label thumbnail, mis. "30/12".
String formatShortDate(DateTime dateTime) {
  final day = dateTime.day.toString().padLeft(2, '0');
  final month = dateTime.month.toString().padLeft(2, '0');
  return '$day/$month';
}

/// Memformat ukuran file menjadi satuan yang mudah dibaca (B, KB, MB).
String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
  final mb = kb / 1024;
  return '${mb.toStringAsFixed(2)} MB';
}
