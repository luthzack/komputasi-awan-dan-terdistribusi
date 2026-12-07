# Jurnal Proses – Tugas 11

## Pemilihan skenario otomasi
- Skenario dipilih & alasan: **Backup otomatis terjadwal menggunakan `rsync` dan `cron`**. Skenario ini dipilih karena krusial bagi operasional server internal perusahaan untuk mencegah kehilangan data penting secara berkala, sekaligus menghemat ruang penyimpanan melalui mekanisme *incremental hardlink* (`--link-dest`) dan rotasi otomatis 5 snapshot terbaru.

## Penjelasan Fungsi Tiap Bagian `provision.sh` & Dampak Penghapusan Baris

1. **`set -euo pipefail` (Baris 3):** Menghentikan skrip seketika jika terjadi perintah gagal (`-e`), variabel belum didefinisikan (`-u`), atau kegagalan dalam *pipe* (`-o pipefail`).
   - *Dampak jika dihapus:* Skrip akan terus berjalan meskipun terjadi error pada tahap persiapan direktori atau penyalinan file, yang berisiko menimpa symlink `latest` dengan direktori backup yang rusak/kosong.
2. **Konfigurasi Variabel & Fungsi `log()` (Baris 6–18):** Menentukan lokasi file log (`/opt/provision/provision.log`), direktori sumber (`/data/penting`), direktori tujuan (`/data/backup`), file *lock*, jumlah retensi (`RETENTION=5`), serta mencatat waktu setiap aktivitas.
3. **Penanganan Error `trap on_error` (Baris 21–24):** Menangkap sinyal `ERR` dan mencatat nomor baris beserta *exit code* ketika skrip gagal dieksekusi.
4. **Pre-check & Concurrency Lock `flock` (Baris 29–39):** Memastikan paket `rsync` tersedia di sistem dan mencegah dua proses backup berjalan bersamaan menggunakan *file descriptor* `200` pada `/tmp/provision-backup.lock`.
5. **Persiapan Direktori & Data Dummy Idempoten (Baris 42–50):** Membuat folder `/data/penting` dan `/data/backup` (`mkdir -p`), lalu mengisi file contoh (`laporan.txt` dan `pelanggan.txt`) hanya apabila folder sumber masih kosong.
   - *Dampak jika baris `mkdir -p "$SOURCE_DIR" "$BACKUP_DIR"` dihapus (hasil uji nyata):* Ketika container baru menyala, folder `/data/penting` belum tersedia. Perintah `ls -A "$SOURCE_DIR"` gagal dengan pesan `No such file or directory`, dan fungsi `trap on_error` langsung menghentikan skrip pada baris 47 (`exit code 1`) sebelum proses backup sempat berjalan.
6. **Proses Backup Incremental & Atomic Move (Baris 53–69):** Menyalin file ke folder sementara (`*.partial`) dengan opsi `--link-dest` (membuat *hardlink* untuk file yang tidak berubah agar hemat ruang penyimpanan), memindahkan hasil yang sudah utuh ke folder `backup-<timestamp>`, dan memperbarui symlink `latest`.
   - *Dampak jika baris `mv "$TMP_DEST" "$DEST"` dihapus:* Hasil backup tertahan pada folder berakhiran `.partial`, symlink `latest` menunjuk ke direktori yang tidak ada (*broken symlink*), dan skrip rotasi tidak akan pernah membersihkan folder `.partial` tersebut.
7. **Rotasi Snapshot Lama (Baris 72–74):** Menghapus snapshot terlama secara otomatis sehingga hanya menyisakan maksimal 5 versi backup terbaru.
8. **Penjadwalan `cron` & Pelepasan Lock (Baris 84–93):** Mendaftarkan jadwal eksekusi otomatis tiap 1 menit di `/etc/cron.d/auto-backup`, menyalakan service `cron`, melepas kunci `flock -u 200`, dan menahan container tetap aktif menggunakan `tail -f /dev/null`.

## Kendala saat build/run
- Pada tahap awal pemeriksaan `Dockerfile`, baris instalasi paket masih berupa placeholder (`__ISI_PACKAGE_YANG_DIBUTUHKAN__`), sehingga disesuaikan menjadi `rsync`, `cron`, dan `util-linux` (`flock`) agar proses build berhasil dan semua perintah di `provision.sh` dapat berjalan.
- Karena container Docker tidak menjalankan `systemd` secara bawaan seperti VM penuh, service `cron` tidak aktif otomatis saat container menyala dan harus dikonfigurasi serta dijalankan secara eksplisit di dalam `provision.sh`.
- Saat pengujian awal jadwal `cron`, eksekusi backup menit berikutnya sempat terblokir (`PERINGATAN: backup lain sedang berjalan, keluar`) karena proses utama container masih menahan *file lock* (`exec 200>"$LOCK_FILE"`) ketika memasuki `tail -f /dev/null`. Kendala ini diselesaikan dengan menambahkan `flock -u 200` sebelum `tail -f /dev/null`.

## Bukti otomasi berjalan
- Ringkasan hasil (detail lengkap di folder `bukti/`):
  1. **Inisialisasi & Data Dummy (`bukti/01-backup-awal.jpg`):** Container berhasil dibangun dari base image `ubuntu:22.04`. Saat pertama kali dijalankan, `provision.sh` otomatis mendeteksi direktori `/data/penting` kosong, membuat file dummy (`laporan.txt` dan `pelanggan.txt`), serta menghasilkan snapshot pertama di `/data/backup/backup-<timestamp>` yang tertaut ke `/data/backup/latest`.
  2. **Uji Perubahan File & Cron Otomatis (`bukti/02-uji-cron-dan-perubahan.jpg`):** Setelah menambahkan file baru (`transaksi.txt`) dan mengubah isi `laporan.txt`, jadwal `cron` setiap 1 menit otomatis mengeksekusi backup baru. Pengecekan melalui `ls -li` membuktikan file yang tidak berubah mempertahankan nomor *inode* yang sama (hardlink aktif: `1446558`, `1446534`, `1446559`), dan rotasi otomatis menjaga jumlah folder snapshot maksimal 5 versi.
  3. **Uji Penghapusan Baris Penting `provision.sh` (`bukti/03-uji-hapus-baris.jpg`):** Penghapusan baris `mkdir -p "$SOURCE_DIR" "$BACKUP_DIR"` menyebabkan skrip gagal saat mengakses `/data/penting` (`No such file or directory`) dan langsung dihentikan oleh mekanisme `trap on_error` pada baris 47 (`exit code 1`), sehingga mencegah terbentuknya backup yang rusak.

## Log Penggunaan AI (Level 2)

> Wajib diisi sesuai kebijakan Level 2 di [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Tulis "Tidak memakai AI" pada baris pertama jika memang tidak dipakai. Hanya untuk brainstorming ide/outline – bukan untuk kode/analisis/teks akhir.

| Tanggal | Tool AI | Prompt yang diberikan | Ringkasan saran/ide AI | Bagaimana diolah jadi tulisan/kode sendiri |
|---|---|---|---|---|
| 2026-12-07 | Gemini | Meminta bantuan menyusun skenario pengujian backup, analisis dampak penghapusan baris skrip bash, dan estimasi spesifikasi/biaya VM AWS EC2. | Memberikan kerangka skenario pengujian (data dummy, perubahan file, negative test), struktur tabel estimasi biaya EC2 `t3.micro`, dan kerangka jurnal. | Menjalankan seluruh perintah pengujian secara langsung di environment Docker, menemukan serta memperbaiki bug `flock -u 200`, memverifikasi hasil inode dan log error baris 47 aktual, serta menyusun narasi laporan sesuai hasil uji tim. |
