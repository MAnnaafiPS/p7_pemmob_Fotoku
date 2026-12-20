# PemrogramanMobile-P7-Starter: FotoKu

Starter project for **Praktikum 7: Camera and Gallery**. FotoKu takes photos from the camera or gallery and keeps them permanently on the phone.

The code for steps 1–6 of the module is **already written**, together with the SQLite notes app from Praktikum 2 (needed for Task 1). Your job is to complete the **Praktikum 7 tasks**. Every part you need to change is marked with a `// TODO(...)` comment.

| Technology | Package | Purpose |
|---|---|---|
| Camera and gallery | `image_picker` | Takes or picks photos |
| App folders | `path_provider`, `path` | Permanent storage for photos |
| Database | `sqflite` | Notes |

## Getting started

```bash
git clone https://github.com/MuhammadIbnuA/PemrogramanMobile-P7-Starter.git
cd PemrogramanMobile-P7-Starter
flutter pub get
flutter run
```

Use a real Android phone with USB debugging; the emulator camera only shows a virtual room. This starter includes the Android platform only.

To submit, create a new **public** repository on your own GitHub account:

```bash
git remote set-url origin https://github.com/<your-username>/<repo-name>.git
git push -u origin main
```

## Project structure

```
lib/
|- main.dart
|- services/photo_service.dart    # pick, copy, list, delete photos
|- pages/gallery_page.dart        # photo grid
|- pages/photo_detail_page.dart   # zoom and delete
|- models/note.dart               # Praktikum 2
|- db/database_helper.dart        # Praktikum 2
`- screens/                       # Praktikum 2: note list and form
```

Open the notes from the note icon at the top of the gallery.

## Tasks

Search the project for `TODO(Tugas`.

1. **Notes with a picture (required).** Add an `image_path` column to `notes` (raise the database `version` and add `onUpgrade`, or reinstall the app). Store the photo's **file path**, not its content. Show a thumbnail in the note list.
2. **Confirmation and photo info (required).** On the detail page, ask for confirmation before deleting and show the photo's date (`file.lastModifiedSync()`).
3. **Pick many photos (required).** Add "Galeri (banyak foto)" using `pickMultiImage()` and copy every selected photo.

**Bonus:** recover a lost photo with `retrieveLostData()`, or add a restaurant photo to KulinerHunt (Praktikum 5).

## Report

Title and objectives; why photos must be copied out of the cache folder; why the database stores the photo path; screenshots (gallery, detail, note with picture) and a short demo video; your public GitHub link; conclusion. Submit through e-learning.
