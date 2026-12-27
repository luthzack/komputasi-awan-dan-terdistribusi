# Jurnal Proses — Tugas 12

## Platform PaaS dipilih

* Nama platform & alasan: [Tunggu info Faiz: nama platform, mis. Render / PythonAnywhere, dan alasan memilihnya]
* Konfigurasi di dashboard platform:
  * [Tunggu info Faiz: contoh — Root Directory: `tugas-12-implementasi-paas/app`, Build Command: `pip install -r requirements.txt`, Start Command: `gunicorn app:app`, Environment Variable / Python Version, dll.]

## Kendala saat deploy

* Error build/start yang ditemui dan cara mengatasinya: [Tunggu info Faiz: tulis error yang sempat muncul saat build/start dan solusinya, atau tulis "Tidak ada kendala berarti" jika langsung berhasil]

## Link aplikasi aktif

* [Tunggu info Faiz: URL publik aplikasi, mis. https://nama-app.onrender.com]

## Tabel Kontribusi Kelompok

| Nama | Branch | Peran & Tugas |
|---|---|---|
| Lutfi | `luthfi` | Melengkapi TODO `app/app.py`, setup environment & uji lokal, screenshot pengujian, Analisis 3 |
| Faiz | `faiz` | Setup akun & konfigurasi PaaS, hubungkan repo, deploy & uji URL publik, screenshot dashboard/log/live app, Analisis 1 |
| Naufal | `naufal` | Analisis 2 (Shared Responsibility PaaS vs IaaS), melengkapi `JURNAL.md` & tabel kontribusi, cek kelengkapan `bukti/`, integrasi, merge, tag & release |

## Log Penggunaan AI (Level 2)

> Wajib diisi sesuai kebijakan Level 2 di `../RUBRIK-UMUM.md`. Tulis "Tidak memakai AI" pada baris pertama jika memang tidak dipakai. Hanya untuk brainstorming ide/outline — bukan untuk kode/analisis/teks akhir.

| Tanggal | Tool AI | Prompt yang diberikan | Ringkasan saran/ide AI | Bagaimana diolah jadi tulisan/kode sendiri |
|---|---|---|---|---|
| 2026-12-14 | Gemini | Meminta kerangka poin Analisis 2 (Shared Responsibility PaaS vs IaaS Tugas 11), struktur tabel kontribusi di `JURNAL.md`, dan checklist integrasi Git | Memberikan poin aspek perbandingan teknis (OS, runtime, web server, port, TLS, kode app) serta template tabel jurnal | Poin perbandingan disusun ulang menjadi kesimpulan Shared Responsibility dengan bahasa sendiri di `README.md`, lalu tabel jurnal dilengkapi sesuai progres kelompok |
|2026-12-27| ChatGPT | Meminta panduan langkah demi langkah untuk melakukan deployment aplikasi Flask menggunakan PythonAnywhere, mulai dari pembuatan virtual environment, instalasi dependency, konfigurasi WSGI, hingga pengujian URL publik | Memberikan panduan konfigurasi PythonAnywhere, perintah instalasi Flask dan Gunicorn, pengaturan path aplikasi pada WSGI, serta langkah reload dan pengujian aplikasi | Panduan diterapkan secara langsung pada PythonAnywhere. Virtual environment dibuat, dependency diinstal menggunakan requirements.txt, konfigurasi WSGI disesuaikan dengan lokasi app.py, kemudian aplikasi diuji melalui URL publik https://paiz.pythonanywhere.com/ hingga berhasil menampilkan halaman KELOMPOK 6 dan waktu server |
