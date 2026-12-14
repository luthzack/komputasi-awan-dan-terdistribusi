# Jurnal Proses – Tugas 11

## Pemilihan skenario otomasi
- Skenario dipilih & alasan: **Backup otomatis terjadwal menggunakan `rsync` dan `cron`**. Skenario ini dipilih karena krusial bagi operasional server internal perusahaan untuk mencegah kehilangan data penting secara berkala, sekaligus menghemat ruang penyimpanan melalui mekanisme *incremental hardlink* (`--link-dest`) dan rotasi otomatis 5 snapshot terbaru.

## Penjelasan Fungsi Tiap `provision.sh`

| Bagian | Fungsi | Jika dihapus/diubah |
| --- | --- | --- |
| `set -euo pipefail` | Menghentikan script saat terjadi error, variabel belum didefinisikan, atau pipeline gagal. | Error bisa kelewat dan hasil backup berisiko tidak sesuai. |
| Konfigurasi variabel dan fungsi `log()` | Menentukan lokasi direktori, file log, file lock, jumlah retensi, dan mencatat aktivitas script. | Konfigurasi jadi susah dikelola dan aktivitas script tidak tercatat dengan baik. |
| `trap on_error` | Mencatat informasi error dan exit code swaktu script gagal. | Penyebab kegagalan lebih sulit diketahui. |
| Pengecekan package dan `flock` | Memastikan rsync tersedia dan mencegah backup berjalan bersamaan. | Beberapa proses backup bisa berjalan bersamaan dan saling mengganggu. |
| Persiapan direktori dan data dummy | Membuat direktori sumber, tujuan backup, dan file contoh jika folder masih kosong. | Script bisa gagal jika direktori belum tersedia. |
| Backup incremental | Melakukan backup menggunakan rsync dan hardlink untuk menghemat penyimpanan. | Jika perintah `mv` dihapus, backup tertahan di folder `.partial` dan symlink `latest` menjadi tidak valid. |
| Rotasi snapshot | Menyimpan maksimal dari 5 snapshot backup terbaru. | Backup lama bakal terus menumpuk dan memenuhi penyimpanan. |
| Pemisahan mode `--cron` | Memisahkan proses startup container dengan backup terjadwal. | Provisioning dijalankan ulang setiap menit sehingga proses menumpuk. |
| Penjadwalan cron dan pelepasan lock | Mengatur jadwal backup, melepaskan lock, dan menjaga container tetap aktif. | Backup terjadwal tidak berjalan sebagaimana mestinya. |

### Konfigurasi Cron

| Bagian | Fungsi |
| --- | --- |
| `* * * * *` | Menjalankan backup setiap menit. |
| `/etc/cron.d/auto-backup` | Menyimpan jadwal backup. |
| `--cron` | Menjalankan backup tanpa mengulang provisioning. |
| `>` | Menimpa jadwal sebelumnya agar tidak terjadi duplikasi. |
| `root` | Menentukan user yang menjalankan cron. |
| `chmod 0644` | Mengatur izin file konfigurasi cron. |
| `service cron start` | Menyalakan layanan cron dalam container. |
| `flock -u 200` | Melepaskan lock agar backup berikutnya bisa berjalan. |
| `>> ... 2>&1` | Menyimpan output dan pesan error ke file log. |
| `tail -f /dev/null` | Menjaga container tetap hidup agar cron bisa berjalan. |

## Kendala saat build/run
- Pada tahap awal pemeriksaan `Dockerfile`, baris instalasi paket masih berupa placeholder (`__ISI_PACKAGE_YANG_DIBUTUHKAN__`), sehingga disesuaikan menjadi `rsync`, `cron`, dan `util-linux` (`flock`) agar proses build berhasil dan semua perintah di `provision.sh` dapat berjalan.
- Karena container Docker tidak menjalankan `systemd` secara bawaan seperti VM penuh, service `cron` tidak aktif otomatis saat container menyala dan harus dikonfigurasi serta dijalankan secara eksplisit di dalam `provision.sh`.
- Saat pengujian awal jadwal `cron`, eksekusi backup menit berikutnya sempat terblokir (`PERINGATAN: backup lain sedang berjalan, keluar`) karena proses utama container masih menahan *file lock* (`exec 200>"$LOCK_FILE"`) ketika memasuki `tail -f /dev/null`. Kendala ini diselesaikan dengan menambahkan `flock -u 200` sebelum `tail -f /dev/null`.
- Jadwal cron awalnya memanggil `provision.sh` utuh. Saat diuji (2026-12-08), setiap eksekusi cron ikut menjalankan `service cron start` dan berhenti di `tail -f /dev/null`. Akibatnya `ps` menunjukkan proses `provision.sh` + `tail` bertambah setiap menit dan tidak pernah selesai, dan `cron.log` berisi pesan "Starting periodic command scheduler cron" berulang. Diselesaikan dengan argumen `--cron` pada jadwal; dalam mode ini script keluar setelah backup selesai.
- ADA blok "Rotasi snapshot lama" dan log "Provisioning selesai"tertulis dua kali (sisa merge), sehingga log mencetak pesan yang sama dua kali. 
- File di working tree Windows berubah menjadi line ending CRLF. Agar build tetap aman, `Dockerfile` menghapus karakter CR dari `provision.sh` saat build.

## Hasil pengujian build & startup (Infrastructure)

Diuji pada 2026-12-08 dengan Docker Desktop 29.8.1 (WSL 2):

| Pengujian | Perintah | Hasil |
|---|---|---|
| Build image | `docker build -t foodgo-custom-vm .` | Berhasil, 5 step selesai tanpa error |
| Startup container | `docker run -d --name t11-infra-test foodgo-custom-vm` | Status `Up`; log menampilkan backup awal dan `Cron terjadwal aktif (interval 1 menit)` |
| Package tersedia | `which cron rsync flock` | `/usr/sbin/cron`, `/usr/bin/rsync` (3.2.8), `/usr/bin/flock`; OS Ubuntu 22.04.5 LTS |
| Proses cron | `ps -eo pid,args` | `/usr/sbin/cron -P` berjalan di samping PID 1 (`provision.sh`) |
| Jadwal terpasang | `cat /etc/cron.d/auto-backup` | 1 baris jadwal dengan argumen `--cron` |
| Job cron tereksekusi | `cat /opt/provision/cron.log` dan `ls /data/backup` | Snapshot baru muncul pada 23:54:01 dan 23:55:01 (UTC), `latest` menunjuk snapshot terbaru |
| Tidak ada proses menggantung | `ps -eo pid,etime,args` | Setelah 2 kali eksekusi cron, hanya tersisa PID 1, `cron`, dan `tail` |
| Restart container | `docker restart t11-infra-test` | Provisioning berjalan ulang, cron aktif kembali, jadwal tetap 1 baris |

## Bukti otomasi berjalan
- Ringkasan hasil (detail lengkap di folder `bukti/`):
  1. **Inisialisasi & Data Dummy (`bukti/01-backup-awal.png`):** Container berhasil dibangun dari base image `ubuntu:22.04`. Saat pertama kali dijalankan, `provision.sh` otomatis mendeteksi direktori `/data/penting` kosong, membuat file dummy (`laporan.txt` dan `pelanggan.txt`), serta menghasilkan snapshot pertama di `/data/backup/backup-<timestamp>` yang tertaut ke `/data/backup/latest`.
  2. **Uji Perubahan File & Cron Otomatis (`bukti/02-uji-cron-dan-perubahan.png`):** Setelah menambahkan file baru (`transaksi.txt`) dan mengubah isi `laporan.txt`, jadwal `cron` setiap 1 menit otomatis mengeksekusi backup baru. Pengecekan melalui `ls -li` membuktikan file yang tidak berubah mempertahankan nomor *inode* yang sama (hardlink aktif: `1446558`, `1446534`, `1446559`), dan rotasi otomatis menjaga jumlah folder snapshot maksimal 5 versi.
  3. **Uji Penghapusan Baris Penting `provision.sh` (`bukti/03-uji-hapus-baris.png`):** Penghapusan baris `mkdir -p "$SOURCE_DIR" "$BACKUP_DIR"` menyebabkan skrip gagal saat mengakses `/data/penting` (`No such file or directory`) dan langsung dihentikan oleh mekanisme `trap on_error` pada baris 47 (`exit code 1`), sehingga mencegah terbentuknya backup yang rusak.

## Log Penggunaan AI (Level 2)

> Wajib diisi sesuai kebijakan Level 2 di [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Tulis "Tidak memakai AI" pada baris pertama jika memang tidak dipakai. Hanya untuk brainstorming ide/outline – bukan untuk kode/analisis/teks akhir.

| Tanggal | Tool AI | Prompt yang diberikan | Ringkasan saran/ide AI | Bagaimana diolah jadi tulisan/kode sendiri |
|---|---|---|---|---|
| 2026-12-07 | Gemini | Meminta bantuan menyusun skenario pengujian backup, analisis dampak penghapusan baris skrip bash, dan estimasi spesifikasi/biaya VM AWS EC2. | Memberikan kerangka skenario pengujian (data dummy, perubahan file, negative test), struktur tabel estimasi biaya EC2 `t3.micro`, dan kerangka jurnal. | Menjalankan seluruh perintah pengujian secara langsung di environment Docker, menemukan serta memperbaiki bug `flock -u 200`, memverifikasi hasil inode dan log error baris 47 aktual, serta menyusun narasi laporan sesuai hasil uji tim. |
| 2026-12-08 | chatgpt |bertanya apa perbedaan dari iaas saas paas pada implementasi langsung | menjelaskan perbedaan | unutk mengisi analisis 1 |
