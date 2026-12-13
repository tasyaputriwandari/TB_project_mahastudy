# Mahastudy — Smart Campus & Study Companion App

**Mahastudy** adalah aplikasi mobile berbasis Android (*Offline-First*) yang membantu mahasiswa mengelola jadwal perkuliahan, ujian, kegiatan organisasi, tugas kuliah, serta sesi belajar fokus dalam satu aplikasi terpadu.

---

## Anggota Kelompok 7 (PMOB B)

| Nama | NIM | Tanggung Jawab Modul |
| :--- | :--- | :--- |
| **Dinda Nathasya Putri** | `2411523032` | Modul 1: *Academic & Campus Schedule*, Peta Lokasi Kampus, & *Smart Daily Agenda* |
| **Zizi Salsabila** | `2411523034` | Modul 2: *Task & Submission Management*, Upload Bukti Kamera/Galeri, & *Deadline Risk Alert* |
| **Tasya Putri Wandari** | `2411523027` | Modul 3: *Study & Productivity*, Focus Timer, Notifikasi Lokal/FCM, Profil, & *Weekly Productivity Recap* |

---

## Fitur Utama

### 1. Tiga Modul Terintegrasi
- **Modul 1 — Academic & Campus Schedule:** CRUD Jadwal Kuliah (Senin–Sabtu), Jadwal Ujian, Kegiatan Organisasi, dan Mata Kuliah; deteksi bentrok jam kuliah/kegiatan; validasi jam selesai; serta sinkronisasi otomatis mata kuliah ke seluruh dropdown.
- **Modul 2 — Task & Submission Management:** CRUD Tugas Kuliah, pencarian & filter prioritas, serta upload foto bukti penyelesaian tugas.
- **Modul 3 — Study & Productivity:** Rencana Belajar, Focus Study Timer (Pomodoro), Autentikasi & Sesi Login, Edit Profil, Foto Profil, Ubah Kata Sandi, Bantuan/FAQ, serta Pengaturan Notifikasi.

### 2. *Hero Features*
- **Smart Daily Agenda (FR-19):** Linimasa harian real-time lintas modul (Kuliah, Tugas, Ujian, Organisasi, Belajar).
- **Deadline Risk Alert (FR-20):** Peringatan otomatis di Beranda untuk semua tugas dengan sisa waktu < 24 jam.
- **Weekly Productivity Recap (FR-21):** Grafik jam belajar mingguan dan persentase ketuntasan tugas.

### 3. *Device Features*
- **Peta & Google Maps:** Peta interaktif OpenStreetMap (`flutter_map`) untuk menandai koordinat gedung serta integrasi `url_launcher` ke aplikasi Google Maps asli.
- **Kamera & Galeri:** `image_picker` untuk upload bukti tugas (dengan preview full-screen & zoom) serta foto profil.
- **Notifikasi:** `flutter_local_notifications` (pengingat H-1 kuliah, deadline tugas, alarm timer) & Firebase Cloud Messaging (`firebase_messaging`).

---

## Tech Stack

- **Framework:** Flutter & Dart
- **Database Lokal (*Offline-First*):** SQLite (`sqflite`, `path_provider`, `path`)
- **Penyimpanan Sesi:** `shared_preferences`
- **Peta & Lokasi:** `flutter_map`, `latlong2`, `url_launcher`
- **Media:** `image_picker`
- **Notifikasi:** `flutter_local_notifications`, `timezone`, `firebase_core`, `firebase_messaging`
- **Pengujian:** `flutter_test` (34 automated unit, widget, & Black Box E2E tests)

---

## Cara Menjalankan Aplikasi

```bash
git clone https://github.com/tasyaputriwandari/TB_project_mahastudy.git
cd TB_project_mahastudy
flutter pub get
flutter run
```

Untuk menjalankan pengujian otomatis:
```bash
flutter test
```
