# Aturan kerja proyek Kala

## Sumber kebutuhan dan arsitektur

Dokumen kebutuhan produk (PRD) ada di `docs/PRD.md`. Baca bagian yang relevan di `docs/PRD.md` sebelum merancang, menulis kode, atau mengubah fitur agar implementasi sesuai dengan cakupan, arsitektur, dan stack yang ditetapkan.

## Penggunaan skills dan agents

1. Periksa daftar skill yang tersedia sebelum memulai pekerjaan, lalu baca dan ikuti skill yang relevan dengan tugas (misalnya `frontend-ui-engineering`, `test-driven-development`, `debugging-and-error-recovery`, `code-review-and-quality`, dan `security-and-hardening`).
2. Gunakan agents atau subagents yang tersedia sesuai perannya (seperti `research`, `test-engineer`, `code-reviewer`, dan `security-auditor`) untuk riset, penulisan tes, peninjauan kode, dan audit keamanan.

## Penggunaan swarm untuk tugas koding

Gunakan swarm untuk tugas koding yang mencakup beberapa modul, fitur paralel, atau tahap implementasi dan verifikasi yang dapat dipisah agar pengerjaan lebih efisien dan terjaga kualitasnya. Jika lingkungan tidak sedang menjalankan sesi `/swarm`, pecah pekerjaan menggunakan subagent paralel dengan pembagian kepemilikan file dan kriteria selesai yang jelas.

## Standar kualitas UI dan tulisan (/unslop)

Selalu terapkan skill `/unslop` (`~/.agents/skills/unslop/SKILL.md`) pada semua UI, microcopy, dokumentasi, dan tulisan agar hasilnya tidak terasa atau terlihat seperti AI slop. Gunakan bahasa yang langsung, spesifik, dan bebas klise AI, serta hindari elemen visual atau teks pengisi generik pada antarmuka.

## Kebersihan setelah testing

Setelah selesai menguji atau melakukan debugging, hapus seluruh file, kode, dan folder testing sementara atau percobaan agar tidak ada artefak pengujian yang tertinggal di repositori.

## Aturan Git dan micro-commit

1. Target repositori proyek ini adalah `https://github.com/NabilHilmi21/kala.git` (remote `origin`). Pastikan setiap perubahan didorong ke repositori tersebut sesuai alur kerja cabang yang berlaku.
2. Lakukan micro-commit setiap satu unit tugas atau sub-fitur selesai dan terverifikasi. Jangan menumpuk banyak perubahan terpisah ke dalam satu commit besar.
3. Gunakan format Conventional Commits pada seluruh pesan commit, misalnya `feat(sync): add moodle gradebook filter`, `fix(alarm): cancel pending notification on completion`, `docs: update PRD task schema`, `refactor:`, `test:`, `chore:`, atau `build:`.
4. Dilarang menyertakan jejak AI, nama agent, nama model, trailer `Co-authored-by` AI, atau penyebutan otomasi agent apa pun di dalam pesan commit maupun metadata git.


