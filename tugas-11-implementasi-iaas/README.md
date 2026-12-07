# Tugas 11 (Pekan 11) — Implementasi IaaS

**Materi terkait:** Infrastructure as a Service (IaaS).

## Studi Kasus

Sebuah perusahaan butuh **server Linux kustom** untuk menjalankan script otomasi internal (mis. backup rutin, pembersihan log, health check) dengan **biaya minimal**.

## Kenapa Docker, Bukan AWS/Azure Free Tier?

Materi IaaS biasanya diajarkan dengan provisioning VM sungguhan di AWS EC2/Azure Free Tier. Di kelas ini, kita **sengaja mengganti dengan Docker container** sebagai simulasi VM, supaya:
- Tidak ada risiko tidak sengaja kena biaya (VM cloud tetap bisa menagih walau "free tier" jika lupa dimatikan, kena data transfer, dsb).
- Tidak perlu kartu kredit/verifikasi identitas untuk daftar akun cloud.
- Semua bisa dikerjakan offline di laptop, kapan saja, tanpa kuota internet besar.

**Konsekuensi yang harus kalian sadari dan analisis** (bagian penting dari penilaian tugas ini): container Docker **bukan virtualisasi penuh** seperti VM sungguhan — container berbagi kernel dengan host, sedangkan VM (baik on-premise via VirtualBox maupun di cloud) punya kernel sendiri yang terisolasi penuh lewat hypervisor. Ini akan kalian bahas di bagian analisis.

## Tugas Kelompok

1. Buat `Dockerfile` yang mensimulasikan "VM Linux kustom" — mulai dari base image OS penuh (bukan `-slim`/`-alpine`), lalu install tools yang dibutuhkan skrip otomasi kalian (mis. `cron`, `rsync`, `curl`).
2. Tulis `provision.sh` — script Bash otomasi **perusahaan** yang benar-benar berguna, pilih salah satu skenario (atau buat versi kalian sendiri, jelaskan di README):
   - **Backup otomatis**: mem-backup sebuah folder ke folder lain terjadwal (pakai `cron`).
   - **Log rotation & cleanup**: menghapus/mengompres log lebih dari N hari.
   - **Health check**: mengecek periodik apakah sebuah service (mis. port tertentu) masih hidup, dan mencatat ke file log jika mati.
3. `Dockerfile` harus meng-copy `provision.sh` ke dalam image dan menjalankannya sebagai bagian dari startup container (simulasi: begitu "VM" menyala, otomasi langsung aktif — seperti *user data script* di EC2).
4. Buktikan otomasi benar-benar berjalan di dalam container (mis. tunjukkan file backup baru muncul, atau log rotation terjadi, atau health check mendeteksi service mati) — screenshot/log di `bukti/`.

## Cara Menjalankan

```bash
docker build -t foodgo-custom-vm .
docker run --rm -it foodgo-custom-vm
```

## Analisis yang Wajib Ditulis di `README.md`

1. Jelaskan mengapa skenario ini termasuk **IaaS** (bukan PaaS/SaaS) — kaitkan dengan siapa yang bertanggung jawab mengelola apa (OS, runtime, aplikasi) di model IaaS.
2. Jelaskan **perbedaan Docker container vs VM sungguhan** (isolasi kernel, overhead, use case mana yang lebih cocok untuk container vs VM) — dan kapan simulasi Docker ini **tidak cukup** merepresentasikan IaaS asli (mis. jika perusahaan butuh kernel Linux custom atau OS berbeda dari host).
3. Estimasi kasar: jika ini benar-benar di-deploy ke VM cloud (mis. AWS EC2 t2.micro Free Tier), instance seperti apa yang dibutuhkan dan berapa biayanya jika keluar dari batas free tier?

## Analisis No. 2: Docker Container vs VM Sungguhan

### Perbedaan utama

| Aspek | Docker Container | VM Sungguhan (IaaS) |
|---|---|---|
| Isolasi kernel | Berbagi kernel dengan host. Isolasi hanya lewat namespace dan cgroups. | Setiap VM punya kernel sendiri di atas hypervisor (KVM, VMware, Hyper-V). |
| Kekuatan isolasi | Lebih lemah. Celah kernel host dapat berdampak ke semua container. | Lebih kuat. Kerusakan atau kompromi satu VM tidak langsung menyentuh VM lain. |
| Overhead | Kecil. Tidak ada guest OS, start dalam hitungan detik, ukuran image puluhan MB. | Besar. Ada guest OS penuh, proses boot, RAM/CPU dialokasikan, ukuran disk GB. |
| Kepadatan | Ratusan container dalam satu host. | Puluhan VM dalam satu host dengan spesifikasi yang sama. |
| Penyimpanan | Filesystem berlapis dan sementara kecuali memakai volume. | Disk virtual persisten. |
| Init system | Biasanya satu proses utama (PID 1), tanpa systemd penuh. | Boot lengkap dengan systemd, cron, dan layanan lain berjalan normal. |

### Use case yang lebih cocok

- **Container** cocok untuk microservices, CI/CD, lingkungan dev/test yang konsisten, aplikasi stateless, dan scaling cepat.
- **VM** cocok untuk beban kerja yang butuh isolasi kuat (multi-tenant, compliance), OS atau kernel berbeda, aplikasi legacy yang butuh OS penuh, dan sistem stateful dengan disk persisten.

### Kapan simulasi Docker ini tidak cukup mewakili IaaS asli

1. **Kernel Linux custom.** Container memakai kernel host, sehingga tidak bisa memuat kernel sendiri, modul kernel khusus, atau parameter boot khusus. Perusahaan yang butuh itu (misalnya kernel dengan patch keamanan atau driver tertentu) harus memakai VM.
2. **OS berbeda dari host.** Container Linux tidak bisa menjalankan Windows atau FreeBSD. Pada Docker Desktop di Windows/macOS pun yang berjalan sebenarnya adalah VM Linux kecil, jadi kernelnya tetap Linux.
3. **Isolasi dan keamanan.** Skenario multi-tenant atau regulasi ketat membutuhkan batas isolasi sekuat hypervisor.
4. **Siklus hidup VM yang sebenarnya.** Simulasi "VM menyala" di script ini tidak melalui BIOS, bootloader, dan init system. Fitur IaaS seperti live migration, snapshot disk, resize, dan virtual hardware tidak tersedia di container.
5. **Persistensi data.** Data di container hilang saat container dihapus kecuali memakai volume. Pada VM, disk bertahan antar reboot.
6. **Layanan sistem bawaan.** Di VM asli, `cron` dan `systemd` berjalan otomatis. Di container, kami harus menginstal dan menyalakan `cron` secara manual dari `provision.sh`.

### Kaitan dengan skenario backup kami

Backup ke `/data/backup` di dalam container yang sama dengan sumbernya hanya simulasi. Pada infrastruktur nyata, backup harus disimpan di disk, server, atau lokasi berbeda agar data tetap aman saat satu mesin rusak. Di Docker, hal ini bisa didekati dengan volume atau bind mount terpisah, tetapi tetap belum setara dengan penyimpanan terpisah di IaaS.

### Kesimpulan

Docker memadai untuk mensimulasikan otomasi tingkat aplikasi seperti script backup, log, dan cron karena ringan dan cepat. Namun Docker tidak menggantikan VM saat dibutuhkan kernel custom, OS berbeda, isolasi kuat, atau persistensi penuh seperti pada IaaS sungguhan.

## Struktur Submission

```
tugas-11-implementasi-iaas/
├── README.md      # Analisis IaaS + perbedaan Docker vs VM
├── JURNAL.md
├── Dockerfile
├── provision.sh
└── bukti/          # Bukti otomasi berjalan (log, screenshot)
```

## Rubrik Penilaian (Tugas 11)

| Komponen | Bobot | Kriteria |
|---|---|---|
| `Dockerfile` valid & ter-build | 20% | Image berhasil dibangun dari base OS penuh |
| Script otomasi benar-benar berfungsi | 35% | Bukti nyata (log/screenshot) otomasi berjalan sesuai skenario dipilih |
| Analisis IaaS & keterbatasan simulasi Docker | 30% | Paham perbedaan container vs VM, bukan sekadar definisi |
| Proses & kontribusi kelompok | 15% | `JURNAL.md`, commit history |

## Batasan Penggunaan AI (Level 2)

Kebijakan **Level 2 (AI Assisted Idea Generation & Structuring)** berlaku — lihat [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Boleh bertanya opsi skenario otomasi apa saja yang umum dipakai; **tidak boleh** meminta AI menuliskan isi `provision.sh` atau `Dockerfile` secara lengkap. Catat pemakaian AI di "Log Penggunaan AI" pada `JURNAL.md`.

- `JURNAL.md` wajib menjelaskan fungsi tiap bagian `provision.sh` yang kalian tulis, termasuk apa yang terjadi jika salah satu baris dihapus (coba sendiri dan catat hasilnya).
