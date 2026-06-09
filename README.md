# UniVerse: University Life Simulator 🎓

UniVerse adalah sebuah aplikasi simulasi kehidupan perkuliahan berbasis _gamification_. Aplikasi ini dirancang untuk memberikan pengalaman bagaimana menyeimbangkan kehidupan akademik, finansial, dan hiburan layaknya seorang mahasiswa di dunia nyata.

## Fitur Utama ✨

- 📚 **Sistem Akademik (Curriculum & Study)**
  - Pembayaran SPP dan pengisian KRS secara otomatis.
  - Sesi belajar interaktif dengan Learning Path mulai dari Pre-Test, Pembelajaran Modul, Kuis, Review Session, Hingga Final Exam.
  - Perhitungan otomatis nilai Indeks Prestasi Semester (IPS) dan Indeks Prestasi Kumulatif (IPK).

- 💼 **Sistem Karir & Pekerjaan Sampingan (Side Jobs)**
  - Bekerja paruh waktu untuk mendapatkan uang jajan (Ojol, Jualan Online, Investasi).
  - Kelola energi dan waktu bekerja agar tidak kelelahan.

- 🎮 **Arcade & Minigames**
  - Kumpulkan _Trophies_ dan uang tambahan melalui berbagai mini-game yang seru di fitur Arcade.

- 🎯 **Misi Harian (Daily Missions)**
  - Selesaikan misi harian yang di-reset secara otomatis untuk mendapatkan hadiah (Reward) berupa Uang, Trophy, atau Energi.

- 🏆 **Global Leaderboard**
  - Bersaing dengan pemain lain secara _real-time_ di papan peringkat berdasarkan jumlah _Trophy_, Kekayaan (Money), dan Prestasi Akademik (IPK).

- 🍔 **Kantin & Buff System**
  - Pulihkan energi dengan membeli makanan.
  - Dapatkan efek _Buff_ (Bonus Reward) terbatas dari makanan tertentu.

## Teknologi yang Digunakan 💻

Aplikasi ini dibangun menggunakan framework **Flutter** dan bahasa pemrograman **Dart**, dengan arsitektur yang modern dan ringan:

- **State Management**: Provider
- **Local Storage**: Hive (Offline-First Approach)
- **Backend/Cloud**: Firebase Authentication & Cloud Firestore
- **Konektivitas**: connectivity_plus (Dukungan penuh untuk mode Offline & sinkronisasi otomatis saat Online)

## Cara Menjalankan Project (Getting Started) 🚀

Ikuti langkah-langkah di bawah ini untuk menjalankan aplikasi di komputer/laptop Anda:

### 1. Persyaratan (Prerequisites)

Pastikan Anda sudah menginstal:

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (versi 3.4.3 atau lebih baru)
- Android Studio / VS Code
- Git

### 2. Kloning Repository

```bash
git clone https://github.com/username/university_life_simulator.git
cd university_life_simulator
```

### 3. Setup Firebase API Keys

Demi keamanan, API Key tidak disertakan di dalam repository ini. Anda perlu membuat file konfigurasi secara lokal:

1. Buat file baru di dalam folder `lib/` dengan nama `firebase_keys.dart`.
2. Anda bisa menyalin format (template) yang sudah disediakan dari file `lib/firebase_keys.example.dart` dan mengisi _value_ nya menggunakan API Key milik Anda sendiri.

### 4. Instalasi Dependencies

```bash
flutter pub get
```

### 5. Jalankan Aplikasi

```bash
flutter run
```

---

_Dibuat untuk tujuan pembelajaran dan pengembangan._
