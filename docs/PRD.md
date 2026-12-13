# Product Requirements Document: Kala

## 1. Project overview

### 1.1 Background and problem statement

Mahasiswa Telkom University menggunakan LMS berbasis Moodle 4.5 bernama CeLOE (`https://lms.telkomuniversity.ac.id`) dengan autentikasi Microsoft Office 365 SSO (`auth_oidc`) dan MFA. Empat masalah utama muncul saat memantau pekerjaan kuliah di CeLOE:

1. Login berulang via SSO dan Microsoft Authenticator memakan waktu hanya untuk mengecek tenggat waktu tugas.
2. Dashboard Timeline dan Calendar Export (`.ics`) CeLOE sering melewatkan tugas dan kuis bernilai. Moodle hanya menampilkan item yang punya event kalender dalam jendela waktu tertentu (2 minggu overdue di Timeline dan 60 hari ke depan pada `.ics` preset `recentupcoming`). Aktivitas tanpa tenggat waktu (`duedate` / `timeclose` kosong), maupun aktivitas dari modul seperti VPL, H5P, Lesson, Workshop, atau Forum bernilai, sering tidak muncul di Dashboard.
3. Halaman kursus mencampur materi bacaan pasif (PDF, slide, tautan, halaman, label) dengan aktivitas yang wajib dikerjakan dan berpengaruh ke nilai, sehingga tugas mudah terlewat.
4. Notifikasi bawaan LMS sering terlambat atau tertimbun email, sedangkan mahasiswa membutuhkan pengingat hitung mundur presisi seperti H-1 hari, H-3 jam, dan H-30 menit.

### 1.2 Product vision

Kala adalah aplikasi mobile offline-first berbasis Flutter (Android dan iOS, bukan web app) yang berjalan langsung di perangkat pengguna tanpa backend server perantara. Aplikasi ini menyinkronkan seluruh tugas, kuis, dan aktivitas bernilai dari CeLOE Telkom University tanpa login berulang, menyaring keluar seluruh materi pasif, menampilkan aktivitas bernilai yang tersembunyi dari Dashboard LMS (termasuk yang belum diberi tenggat waktu), lalu menjadwalkan alarm notifikasi lokal yang presisi.

### 1.3 Target audience

* Primary: Mahasiswa Telkom University pengguna CeLOE LMS (`lms.telkomuniversity.ac.id`).
* Secondary: Mahasiswa kampus lain yang memakai LMS berbasis Moodle dengan Web Services atau ekspor kalender `.ics`.

## 2. Tech stack and architecture

Kala dirancang khusus sebagai **aplikasi mobile Flutter** (fokus utama Android, siap iOS, tanpa build target Web) agar memiliki akses penuh ke Exact Alarm, SQLite lokal, dan background sync perangkat.

### 2.1 Recommended tech stack

* Framework: Flutter (Dart SDK stabil terbaru).
* Architecture: Feature-First Clean Architecture (`data`, `domain`, `presentation`).
* State management: `flutter_riverpod` (v2+ dengan `riverpod_annotation`).
* Local database: `drift` (SQLite reactive ORM untuk Dart).
* Secure storage: `flutter_secure_storage` untuk menyimpan `wstoken`, `privatetoken`, dan URL iCal cadangan secara terenkripsi.
* SSO login WebView: `webview_flutter` (atau `flutter_inappwebview`) untuk menangani alur login Microsoft Office 365 SSO satu kali via `admin/tool/mobile/launch.php`.
* Networking: `dio` untuk memanggil Moodle REST Web Services (`/webservice/rest/server.php`) dan mengunduh feed `.ics` dengan timeout dan retry.
* iCal fallback parser: Custom RFC 5545 parser atau package `icalendar_parser` dengan konversi UTC ke `Asia/Jakarta`.
* Background sync: `workmanager` (Android WorkManager / iOS BGTaskScheduler).
* Local notifications and exact alarm: `flutter_local_notifications`, `timezone`, dan `permission_handler`.

### 2.2 Folder structure blueprint

```text
lib/
├── core/
│   ├── constants/        # App colors, strings, default reminder presets, module blacklists
│   ├── database/         # Drift database setup, tables, DAOs
│   ├── services/         # MoodleApiService, NotificationService, BackgroundSyncService, SecureStorageService
│   └── utils/            # Date/Timezone helpers, Moodle token parser, iCal fallback parser
├── features/
│   ├── onboarding/       # SSO WebView login (launch.php), QR/token input, iCal fallback, permission setup
│   ├── dashboard/        # Urgent, Upcoming, Later, No Due Date, Overdue, Completed, course/type filters
│   ├── task_detail/      # Detail tugas, info nilai/status LMS, override reminder, local target deadline, mark done
│   ├── manual_task/      # Form tambah/edit tugas manual
│   └── settings/         # Kelola mata kuliah aktif, filter latihan tanpa nilai, interval sync, reminder global, battery health
└── main.dart
```

## 3. Core functional requirements

### Epic 1: Zero-repeat-login integration (CeLOE SSO and fallback)

#### FR-1.1 (Primary): One-time CeLOE SSO via Moodle Mobile Launch

* CeLOE (`lms.telkomuniversity.ac.id`) mengaktifkan `enablewebservices = 1`, `enablemobilewebservice = 1`, dan `typeoflogin = 3` (embedded browser) melalui `https://lms.telkomuniversity.ac.id/admin/tool/mobile/launch.php`.
* Aplikasi membuka WebView ke `launch.php?service=moodle_mobile_app&passport=<random_string>&urlscheme=moodlemobile`.
* Pengguna login satu kali menggunakan akun SSO Microsoft Office 365 (`auth_oidc`) dan menyelesaikan MFA di Microsoft Authenticator.
* Saat server mengalihkan ke `moodlemobile://token=<base64_payload>`, WebView mencegat URL sebelum ditangani OS, mendekode payload Base64 berpemisah `:::` (`signature:::token:::privatetoken`), memverifikasi `signature == md5(site_url + passport)`, lalu menyimpan `wstoken` dan `privatetoken` di `flutter_secure_storage`.
* Sediakan juga opsi masuk alternatif berupa pemindaian QR Login Moodle (`tool_mobile_get_tokens_for_qr_login`, karena situs menggunakan `tool_mobile_qrcodetype = 2`) atau tempel token manual dari halaman Security Keys di profil CeLOE.

#### FR-1.2 (Fallback): Moodle iCal feed

* Arsitektur `DataSource` dibuat abstrak (`LmsDataSource`) dengan dua implementasi: `MoodleApiDataSource` (utama) dan `IcalDataSource` (cadangan).
* Jika pengguna memilih mode iCal, aplikasi menyediakan input URL dari `/calendar/export_execute.php` serta panduan memilih **Custom range** (bukan `Recent and next 60 days` agar acara di atas 60 hari tidak terpotong).
* Validasi URL dengan HTTP GET dan pastikan status `200 OK` serta body diawali `BEGIN:VCALENDAR`.
* UI wajib memberi tahu keterbatasan mode iCal: tidak bisa mendeteksi tugas tanpa tenggat waktu, status pengumpulan otomatis, maupun bobot nilai.

### Epic 2: Complete graded-task sync and material filtering

#### FR-2.1: Periodic and manual sync

* `workmanager` menjalankan sinkronisasi latar belakang setiap 3 jam secara default (dapat diubah di Settings: 1, 3, 6, atau 12 jam) saat perangkat terhubung internet (`NetworkType.connected`).
* Pengguna dapat memicu sinkronisasi instan lewat pull-to-refresh di Dashboard.

#### FR-2.2: Multi-endpoint Moodle aggregation

Agar tidak ada tugas bernilai yang hilang seperti pada Dashboard Timeline LMS, `MoodleApiDataSource` memanggil fungsi `moodle_mobile_app` berikut:

1. `core_webservice_get_site_info` untuk mengambil `userid`.
2. `core_enrol_get_users_courses` untuk mengambil seluruh mata kuliah yang diikuti pengguna. Mata kuliah semester lama dapat disembunyikan di Settings agar tidak memperlambat sync.
3. `gradereport_user_get_grade_items` per mata kuliah aktif untuk mengambil seluruh item pada Gradebook.
4. `core_course_get_contents` per mata kuliah aktif untuk mengambil seluruh modul kursus, daftar tanggal (`dates`), status visibilitas (`uservisible`), dan syarat prasyarat (`availabilityinfo`).
5. Endpoint status pengerjaan dan tenggat spesifik modul:
   * `mod_assign_get_assignments` dan `mod_assign_get_submission_status` untuk tugas (`assign`).
   * `mod_quiz_get_quizzes_by_courses` dan `mod_quiz_get_user_attempts` untuk kuis (`quiz`).
   * `core_completion_get_activities_completion_status` untuk melacak penyelesaian aktivitas lain (`vpl`, `h5pactivity`, `hvp`, `lesson`, `workshop`, `forum`, `scorm`, `lti`).
   * `core_calendar_get_action_events_by_courses` sebagai pelengkap tanggal jika modul tidak mengembalikan tanggal langsung di `core_course_get_contents`.

#### FR-2.3: Strict grade-impact filtering and material exclusion

* **Daftar tolak mutlak (materi pasif):** Modul `resource` (file PDF, PPT, DOCX), `folder`, `page`, `url`, `book`, `label`, `subsection`, serta `forum` pengumuman atau diskusi yang tidak masuk penilaian selalu dibuang dan tidak pernah disimpan sebagai tugas.
* **Aturan item yang ditampilkan:**
  1. Setiap aktivitas modul pada `gradereport_user_get_grade_items` dengan `itemtype == 'mod'`, `itemnumber == 0`, dan `grademax > 0` wajib masuk daftar tugas, apa pun jenis modulnya (`assign`, `quiz`, `vpl`, `h5pactivity`, `hvp`, `workshop`, `lesson`, `scorm`, `lti`, `forum`, `data`, `glossary`), meskipun aktivitas tersebut tidak muncul di Dashboard Timeline LMS dan meskipun dosen belum memasang tenggat waktu.
  2. Item penilaian manual di Gradebook (`itemtype == 'manual'`, `grademax > 0`) ditampilkan sebagai tugas bernilai kategori `manual_grade` jika belum memiliki nilai, agar komponen penilaian seperti presentasi atau tugas luring tetap terlihat.
  3. Aktivitas `assign`, `quiz`, `vpl`, dan `workshop` dengan `grademax == 0` atau tanpa entri Gradebook disembunyikan secara default agar daftar hanya berisi pekerjaan yang memengaruhi nilai. Pengguna dapat menyalakan opsi "Tampilkan latihan tanpa nilai" di Settings jika ingin melihatnya.
* Setiap tugas menyimpan `module_type`, `is_graded`, `grade_max`, `grade_raw`, `activity_url`, serta status prasyarat (`is_locked` dan ringkasan `availabilityinfo`) jika modul masih terkunci oleh aktivitas sebelumnya.

#### FR-2.4: Upsert and auto-completion logic

* Gunakan `external_uid` stabil, misalnya `moodle:<course_id>:<modname>:<instance_id>` untuk modul, `moodle:<course_id>:manual:<grade_item_id>` untuk item manual Gradebook, dan `ical:<uid>` untuk sumber `.ics`.
* Jika `external_uid` belum ada, lakukan `INSERT` lalu jadwalkan notifikasi bila `deadline` tersedia.
* Jika `external_uid` sudah ada dan `deadline` berubah (termasuk dari kosong menjadi terisi, atau diperpanjang dosen), lakukan `UPDATE`, batalkan alarm lama, dan jadwalkan alarm baru.
* Sinkronkan status selesai otomatis dari API saat LMS melaporkan tugas sudah dikumpulkan (`submitted`), kuis sudah selesai (`finished`), atau status completion bernilai selesai (`state` 1 atau 2). Saat berubah selesai, batalkan seluruh alarm tersisa untuk tugas tersebut.
* Jika pengguna menandai selesai secara manual di aplikasi (`is_completed = true`), pertahankan status tersebut pada sync berikutnya kecuali tenggat waktu diperpanjang atau status pengerjaan dibuka ulang.

### Epic 3: Precision notification and exact alarm system

#### FR-3.1: Global reminder rules

* Pengguna mengatur daftar pengingat default untuk semua tugas baru yang memiliki tenggat waktu.
* Preset default saat instalasi pertama: H-1 Hari (1440 menit), H-3 Jam (180 menit), dan H-30 Menit (30 menit).
* Pengguna dapat menambah atau menghapus aturan kustom dengan satuan Hari, Jam, atau Menit.

#### FR-3.2: Per-task reminder override and local target deadline

* Di halaman detail tugas, pengguna dapat menambah pengingat ekstra atau membisukan (`is_muted`) tugas tertentu.
* Untuk tugas LMS yang tidak diberi tenggat waktu oleh dosen (`deadline == null`), pengguna dapat menetapkan target tenggat lokal di perangkat agar mesin alarm tetap bisa mengingatkan tugas tersebut.

#### FR-3.3: Exact alarm execution

* Gunakan `AndroidScheduleMode.exactAllowWhileIdle` pada `flutter_local_notifications` agar notifikasi berbunyi tepat waktu saat Doze Mode atau aplikasi tertutup.
* Isi notifikasi wajib memuat pengingat waktu, nama mata kuliah, judul tugas, dan jam batas, misalnya: `"H-30 Menit: Tugas 2 Struktur Data (Batas: 23:59 WIB)"`.

#### FR-3.4: Auto-cancel on completion

* Menekan tombol "Tandai Selesai" di aplikasi atau di Notification Action Button langsung membatalkan seluruh `notification_id` terjadwal milik tugas tersebut.

### Epic 4: Task management, dashboard, and manual fallback

#### FR-4.1: Dashboard and filtering

* Kelompokkan tugas aktif ke dalam kategori berikut:
  * **Kritis (< 24 jam)**: aksen warna merah.
  * **Mendatang (1 sampai 3 hari)**: aksen warna oranye atau kuning.
  * **Nanti (> 3 hari)**: aksen warna hijau atau biru.
  * **Tanpa Tenggat**: untuk aktivitas bernilai dari LMS yang belum diset *due date* oleh dosen, agar tetap terlihat dan tidak terlewat.
  * **Terlewat (Overdue)** dan **Selesai (Completed)** pada tab terpisah.
* Setiap kartu tugas menampilkan nama mata kuliah, tipe aktivitas (Tugas, Kuis, VPL, H5P, Forum Bernilai, Nilai Manual), status nilai (misal `Bernilai • Maks 100` atau nilai yang sudah keluar), status terkunci prasyarat bila ada, dan live countdown untuk item yang punya tenggat waktu.
* Sediakan filter cepat berdasarkan **Mata Kuliah** dan **Jenis Aktivitas**.

#### FR-4.2: Manual task creation

* Floating Action Button (`+`) untuk menambah tugas manual (Judul, Mata Kuliah, Tanggal dan Jam Deadline, Catatan). Tugas manual memakai mesin notifikasi yang sama dengan tugas hasil sync.

## 4. Database schema (SQLite / Drift)

### Table 1: `courses`

| Column | Type | Constraints | Description |
| --- | --- | --- | --- |
| `course_id` | `INTEGER` | PK | ID mata kuliah di Moodle |
| `fullname` | `TEXT` | NOT NULL | Nama lengkap mata kuliah |
| `shortname` | `TEXT` | NOT NULL | Kode atau nama singkat mata kuliah |
| `end_date` | `DATETIME` | Nullable | Tanggal selesai mata kuliah di LMS |
| `is_hidden` | `BOOLEAN` | DEFAULT `false` | Disembunyikan oleh pengguna dari Dashboard dan sync |
| `updated_at` | `DATETIME` | NOT NULL | Timestamp terakhir disinkronkan |

### Table 2: `tasks`

| Column | Type | Constraints | Description |
| --- | --- | --- | --- |
| `id` | `INTEGER` | PK, AutoIncrement | ID lokal aplikasi |
| `external_uid` | `TEXT` | UNIQUE, Nullable | ID stabil Moodle atau `UID` `.ics` (`NULL` untuk manual) |
| `course_id` | `INTEGER` | Nullable | Referensi ke `courses.course_id` |
| `cmid` | `INTEGER` | Nullable | Course Module ID Moodle untuk tautan langsung |
| `title` | `TEXT` | NOT NULL | Judul tugas, kuis, atau item penilaian |
| `course_name` | `TEXT` | NOT NULL | Nama mata kuliah |
| `module_type` | `TEXT` | NOT NULL | `'assign'`, `'quiz'`, `'vpl'`, `'h5p'`, `'forum'`, `'workshop'`, `'lesson'`, `'lti'`, `'scorm'`, `'manual_grade'`, `'ical'`, `'custom'` |
| `description` | `TEXT` | Nullable | Deskripsi atau instruksi |
| `activity_url` | `TEXT` | Nullable | Tautan langsung ke aktivitas di CeLOE |
| `deadline` | `DATETIME` | Nullable | Waktu tenggat dari LMS (UTC/Epoch) atau `NULL` jika tanpa tenggat |
| `local_target_deadline` | `DATETIME` | Nullable | Target deadline pribadi untuk tugas LMS yang `deadline`-nya `NULL` |
| `source` | `TEXT` | NOT NULL | `'API'`, `'ICAL'`, atau `'MANUAL'` |
| `is_graded` | `BOOLEAN` | DEFAULT `true` | `true` jika terdaftar di Gradebook (`grademax > 0`) |
| `grade_max` | `REAL` | Nullable | Nilai maksimal di Gradebook |
| `grade_raw` | `REAL` | Nullable | Nilai yang sudah diperoleh mahasiswa |
| `lms_status` | `TEXT` | Nullable | `'pending'`, `'submitted'`, `'graded'`, `'locked'` |
| `lock_reason` | `TEXT` | Nullable | Keterangan syarat pembuka jika `lms_status == 'locked'` |
| `is_completed` | `BOOLEAN` | DEFAULT `false` | Status selesai (manual atau sinkron otomatis dari LMS) |
| `is_muted` | `BOOLEAN` | DEFAULT `false` | Jika `true`, notifikasi dinonaktifkan |
| `created_at` | `DATETIME` | NOT NULL | Timestamp dibuat |
| `updated_at` | `DATETIME` | NOT NULL | Timestamp terakhir diperbarui |

### Table 3: `reminder_rules`

| Column | Type | Constraints | Description |
| --- | --- | --- | --- |
| `id` | `INTEGER` | PK, AutoIncrement | ID aturan pengingat |
| `offset_minutes` | `INTEGER` | NOT NULL | Selisih menit sebelum deadline (misal `1440` untuk H-1, `30` untuk H-30m) |
| `label` | `TEXT` | NOT NULL | Label tampilan (misal `"H-1 Hari"`, `"H-30 Menit"`) |
| `is_enabled` | `BOOLEAN` | DEFAULT `true` | Status aktif atau nonaktif aturan global |

### Table 4: `scheduled_notifications`

| Column | Type | Constraints | Description |
| --- | --- | --- | --- |
| `notification_id` | `INTEGER` | PK | ID unik integer 32-bit untuk OS AlarmManager |
| `task_id` | `INTEGER` | FK -> `tasks.id` (CASCADE) | Relasi ke tugas |
| `scheduled_time` | `DATETIME` | NOT NULL | Waktu notifikasi dijadwalkan berbunyi |
| `offset_minutes` | `INTEGER` | NOT NULL | Offset menit yang dipakai |

### Table 5: `sync_logs`

| Column | Type | Constraints | Description |
| --- | --- | --- | --- |
| `id` | `INTEGER` | PK, AutoIncrement | ID log |
| `synced_at` | `DATETIME` | NOT NULL | Waktu sinkronisasi |
| `status` | `TEXT` | NOT NULL | `'SUCCESS'` atau `'FAILED'` |
| `tasks_found` | `INTEGER` | DEFAULT 0 | Jumlah aktivitas lolos filter |
| `error_message` | `TEXT` | Nullable | Pesan error jika gagal |

## 5. Android permissions and edge cases

### 5.1 Required Android manifest permissions

* `android.permission.INTERNET` untuk panggilan Moodle REST API dan feed `.ics`.
* `android.permission.POST_NOTIFICATIONS` untuk Android 13+ (API 33+).
* `android.permission.SCHEDULE_EXACT_ALARM` untuk Android 12+ agar jadwal H-x menit akurat.
* `android.permission.RECEIVE_BOOT_COMPLETED` untuk mendaftarkan ulang alarm dari SQLite setelah perangkat restart.
* `android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` (direkomendasikan) agar background sync tidak dimatikan sistem hemat daya OEM.

### 5.2 Edge cases to handle

1. **Perangkat restart:** Gunakan `BroadcastReceiver` (atau konfigurasi boot pada `flutter_local_notifications`) untuk menjadwalkan ulang seluruh baris `scheduled_notifications` yang masih di masa depan.
2. **Tenggat sudah lewat saat sync:** Jangan jadwalkan notifikasi apabila `scheduled_time <= DateTime.now()`.
3. **Tugas tanpa tenggat waktu:** Bila `deadline` dan `local_target_deadline` keduanya `NULL`, lewati penjadwalan alarm tetapi tetap tampilkan item di kelompok "Tanpa Tenggat".
4. **Token SSO kedaluwarsa atau dicabut:** Jika API mengembalikan `invalidtoken` / HTTP 401 / 403 (atau HTTP 401/403/404 pada feed iCal), catat di `sync_logs` dan tampilkan banner non-intrusif di Dashboard agar pengguna login ulang satu kali via WebView SSO atau memperbarui URL.
5. **Aktivitas terkunci prasyarat:** Jika `uservisible == false` atau `availabilityinfo` terisi pada item Gradebook bernilai, simpan dengan `lms_status = 'locked'` dan tampilkan syarat pembukanya agar mahasiswa sadar ada tugas menunggu.
6. **Batas alarm OS:** Android membatasi jumlah alarm aktif per aplikasi (umumnya 500). Jadwalkan alarm hanya untuk tugas dengan tenggat efektif dalam 30 hari ke depan; tugas yang lebih jauh akan dijadwalkan otomatis oleh background sync saat mendekati waktu.
7. **Kinerja sync multi-kursus:** Lewati kursus yang ditandai `is_hidden = true` dan batasi concurrency request per kursus (maksimal 3 paralel) dengan timeout per request.

## 6. UI and UX guidelines

* **Theme:** Bersih, mendukung Dark Mode dan Light Mode mengikuti sistem.
* **Typography:** Sans-serif terbaca jelas (`Inter` atau `Plus Jakarta Sans`) dengan tabular figures (`FontFeature.tabularFigures()`) pada angka countdown agar lebar angka stabil setiap detik.
* **Informasi padat dan bebas klise:** Kartu tugas langsung menampilkan judul, mata kuliah, jenis modul, status nilai/submission, dan sisa waktu tanpa teks pengisi generik.
* **Permission health banner:** Di Settings, tampilkan indikator status aktif/nonaktif untuk Izin Notifikasi, Izin Exact Alarm, dan Optimasi Baterai beserta pintasan ke pengaturan sistem.

## 7. Execution plan (milestones)

### Phase 1: Foundation and database

1. Inisialisasi proyek Flutter dengan struktur Feature-First Clean Architecture.
2. Konfigurasi `pubspec.yaml` dengan dependensi pada Section 2.1.
3. Implementasikan skema Drift (`courses`, `tasks`, `reminder_rules`, `scheduled_notifications`, `sync_logs`) beserta DAO.
4. Seed aturan pengingat default (H-1 Hari, H-3 Jam, H-30 Menit) saat inisialisasi database pertama.

### Phase 2: CeLOE SSO, Moodle sync engine, and iCal fallback

1. Bangun alur login SSO WebView (`launch.php`) beserta parser `moodlemobile://token=...` dan verifikasi `signature`, ditambah QR/token input dan fallback URL iCal.
2. Bangun `MoodleApiService` untuk mengambil `site_info`, `users_courses`, `grade_items`, `course_contents`, `assignments` + `submission_status`, `quizzes` + `user_attempts`, dan `completion_status`.
3. Bangun `TaskFilterEngine` untuk membuang seluruh materi pasif (`resource`, `folder`, `page`, `url`, `book`, `label`, ungraded `forum`) dan meloloskan aktivitas bernilai (`grademax > 0`) beserta item tanpa tenggat.
4. Bangun `IcalParserService` (RFC 5545 + konversi UTC ke `Asia/Jakarta`) sebagai fallback `LmsDataSource`.
5. Bangun `SyncRepository` dengan logika upsert, sinkronisasi auto-completion, dan integrasi `workmanager`.

### Phase 3: Exact notification engine

1. Bangun `NotificationService` dengan `flutter_local_notifications` dan `timezone`.
2. Implementasikan `scheduleNotificationsForTask(Task task)` menggunakan `deadline ?? local_target_deadline`, simpan ke `scheduled_notifications`, dan daftarkan Exact Alarm ke OS.
3. Implementasikan `cancelNotificationsForTask(int taskId)` dan `rescheduleAllUpcomingNotifications()`.
4. Tambahkan Notification Action Button "Tandai Selesai".

### Phase 4: UI implementation and polish

1. Bangun layar Onboarding (SSO CeLOE satu kali + opsi fallback iCal + permintaan izin).
2. Bangun layar Dashboard (Kritis, Mendatang, Nanti, Tanpa Tenggat, tab Terlewat & Selesai, filter mata kuliah/jenis modul, pull-to-refresh, live countdown).
3. Bangun layar Task Detail (info nilai, status LMS, target deadline lokal, custom reminder override, mark as done) dan Manual Task Form.
4. Bangun layar Settings (kelola daftar mata kuliah aktif, toggle latihan tanpa nilai, aturan pengingat global, interval sync, Permission Health Check).

## 8. Acceptance criteria and testing

* **Unit tests:**
  * Parser `moodlemobile://token=<base64>` berhasil mendekode payload, memverifikasi `signature = md5(siteurl + passport)`, dan mengekstrak `wstoken`.
  * `TaskFilterEngine` membuang 100% modul materi (`resource`, `folder`, `page`, `url`, `book`, `label`, `forum` tanpa penilaian) dan meloloskan seluruh item Gradebook bernilai (`assign`, `quiz`, `vpl`, `h5pactivity`, `hvp`, `forum` bernilai, `manual_grade`), termasuk item dengan `deadline == null`.
  * Parsing file `.ics` cadangan dengan `DTEND:20261215T165900Z` menghasilkan waktu lokal `2026-12-15 23:59:00 WIB`.
  * Logika upsert mendeteksi perubahan `deadline` dan menjadwalkan ulang notifikasi, serta menandai selesai otomatis dan membatalkan alarm saat status LMS menjadi `submitted` atau `finished`.
* **Integration and manual tests:**
  * Login satu kali via SSO WebView CeLOE menghasilkan `wstoken` aktif dan berhasil menarik tugas/kuis bernilai yang tidak tampil di Dashboard web CeLOE.
  * Menambahkan tugas manual dengan deadline `Now + 5 menit` dan aturan `H-2 menit`, lalu menutup aplikasi (swipe kill), tetap membunyikan notifikasi pada menit ke-3.
  * Menekan "Tandai Selesai" pada tugas membatalkan seluruh notifikasi tersisa untuk tugas tersebut.
