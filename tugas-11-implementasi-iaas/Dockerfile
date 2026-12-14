# Simulasi "VM Linux kustom" - pakai base image OS penuh, BUKAN slim/alpine,
# supaya mendekati pengalaman provisioning VM (banyak tool tersedia).
FROM ubuntu:22.04

# TODO 1: install tool yang dibutuhkan script otomasi kalian.
# - rsync      : menyalin/membuat snapshot backup
# - cron       : menjadwalkan backup berkala
# - util-linux : menyediakan flock (kunci agar backup tidak berjalan ganda)
RUN apt-get update \
    && apt-get install -y --no-install-recommends rsync cron util-linux \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/provision

COPY provision.sh .
# Hapus karakter CR (line ending Windows) agar script tetap bisa dieksekusi
# walaupun file di-checkout/diedit di Windows, lalu beri izin eksekusi.
RUN sed -i 's/\r$//' provision.sh && chmod +x provision.sh

# TODO 2: tentukan entrypoint yang menjalankan provision.sh saat container start
# (simulasi user-data script yang jalan otomatis saat VM cloud pertama kali menyala).
ENTRYPOINT ["./provision.sh"]
