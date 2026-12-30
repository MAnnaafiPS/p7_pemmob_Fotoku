// Dari Praktikum 2
class Note {
  final int? id;
  final String title;
  final String content;
  final String? imagePath;

  Note({
    this.id,
    required this.title,
    required this.content,
    this.imagePath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'image_path': imagePath,
    };
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'] as int?,
      title: map['title'] as String,
      content: map['content'] as String,
      imagePath: map['image_path'] as String?,
    );
  }
}
