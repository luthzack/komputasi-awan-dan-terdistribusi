# Jurnal Proses — Tugas 10

## Setup Nginx & multi-instance
- Kendala saat konfigurasi upstream: *[Diisi oleh anggota bagian Nginx/Docker Compose]*

## Hasil Load Test Horizontal (3 instance)
- Distribusi request per instance: Pengujian menggunakan 300 request dengan concurrency 30 menghasilkan distribusi yang merata, yaitu app1, app2, dan app3 masing-masing menerima 100 request. Pengujian selesai dalam 0,92 detik tanpa kegagalan.

## Hasil Setelah Scale-up (4 instance)
- Distribusi request per instance: *[Diisi oleh anggota bagian Scale-up 4 Instance]*

## Hasil Vertical Scaling (1 instance besar)
- Latensi/kegagalan dibanding horizontal: Pengujian 1 container tunggal (`ticketgo-vertical`, limit 2 CPU & 1GB RAM pada port 8000, tanpa load balancer) dengan 300 request (20 thread konkuren) menghasilkan **300/300 sukses (0 gagal)**, total waktu **1.46 detik**, rata-rata latensi **73.06 ms**, dan latensi maksimum (*tail latency*) **612.99 ms** akibat seluruh koneksi menumpuk pada satu instance/socket tunggal (pada percobaan awal saat target `localhost` tidak merespons, tercatat 0/500 sukses dan 500 gagal dalam 50.93 detik)[cite: 22, 24].

## Hasil Pengujian Instance Failure

**Penghentian app2 saat load test berlangsung**
![Instance Failure](<bukti/bukti pada saat melakukan stop app2 ditengah proses untuk instance failure.png>)

**Kondisi container setelah app2 dihentikan**
![Status Container](<bukti/bukti app2 telah exit (instance failure).png>)

## Log Penggunaan AI (Level 2)

> Wajib diisi sesuai kebijakan Level 2 di [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Tulis "Tidak memakai AI" pada baris pertama jika memang tidak dipakai. Hanya untuk brainstorming ide/outline — bukan untuk kode/analisis/teks akhir.

| Tanggal | Tool AI | Prompt yang diberikan | Ringkasan saran/ide AI | Bagaimana diolah jadi tulisan/kode sendiri |
|---|---|---|---|---|
|28/11/2026| chatgpt | apakah ada cara lain yang lebih efisien secara waktu untuk membatasi concurency? | chatgpt menyarankan menggunakan semaphore | memanggil semaphore, semaphore = threading.Semaphore(CONCURRENCY) |
| 2026-11-27 | Gemini | Diskusi alur melengkapi `INSTANCE_ID` pada `app/app.py` port 8000, cara membatasi resource CPU/RAM untuk simulasi Vertical Scaling, serta kerangka poin perbandingan Vertical vs Horizontal Scaling | Menjelaskan cara membaca `INSTANCE_ID` dari environment variable, penggunaan flag `--cpus` dan `--memory` pada Docker untuk 1 instance besar, serta garis besar poin teknis seperti antrean koneksi tunggal dan *Single Point of Failure* | Mengimplementasikan langsung `INSTANCE_ID` pada `app/app.py` di port 8000, menguji secara lokal, menjalankan load test Vertical Scaling secara mandiri, dan menyusun catatan hasil serta analisis berdasarkan angka eksperimen sendiri |
|29/11/2026 | chatgpt | pada saat melakukan percobaan Failure test apakah terdapat cara yang lebih mudah untuk melakukan testnya? karena jika melakukan dengan dua terminal bersebelahan tanganku ku untuk non aktifkan app 2 terlalu lambat  | chatgpt menyarankan melakukan dengan 1..10 | ForEach-Object { >>     Write-Host "`nPercobaan ke-$_" >>     python load_test.py >> } untuk menjalankan secara berulang hingga percobaan 10 dan segera melakukan stop pada terminal 2 sebelum percobaan selesai | tidak merubah apapun dan mengikuti tutorial dari chatgpt |

| 2026-11-29 | Gemini | "Saya mendapatkan error saat menjalankan Docker Compose dengan keterangan koneksi ke Docker Engine gagal, sementara container Nginx saya langsung mati dengan status Exited (1). Kira-kira penyebab umumnya apa saja dan langkah pengecekan awal apa yang disarankan?" | Memastikan service Docker Engine atau Docker Desktop sudah aktif berjalan, dan Memeriksa log error spesifik milik container Nginx (docker logs) untuk melihat baris konfigurasi yang menyebabkan crash saat startup. | Pada tahap integrasi awal, Docker Compose sempat gagal dijalankan karena Docker Engine belum aktif. Setelah Docker Desktop dijalankan, ketiga instance aplikasi berhasil berjalan, tetapi container Nginx mengalami kegagalan startup dengan status Exited (1). |
| 2026-11-29 | Gemini | "Setelah semua container berjalan normal, bagaimana cara sederhana untuk memverifikasi bahwa load balancing Round Robin Nginx sudah membagi trafik secara merata ke ketiga instance?" | Mengirimkan beberapa request HTTP berulang kali (misalnya 6 kali) menggunakan perintah curl ke endpoint Nginx, dan Mengamati respons identitas container yang muncul secara bergantian. | Setelah konfigurasi diperbaiki dan container dijalankan kembali, seluruh service berhasil berjalan. Pengujian enam request menggunakan curl menunjukkan bahwa Nginx mendistribusikan request secara bergantian kepada app1, app2, dan app3 menggunakan algoritma Round Robin. |

| ... | ... | ... | ... | ... |
