#!/bin/bash
# Tugas 11 - Script Otomasi: Backup otomatis dengan rsync
set -euo pipefail

# ---------- Konfigurasi ----------
LOG_FILE="/opt/provision/provision.log"
SOURCE_DIR="/data/penting"
BACKUP_DIR="/data/backup"
LATEST_LINK="$BACKUP_DIR/latest"
LOCK_FILE="/tmp/provision-backup.lock"
RETENTION=5   # jumlah snapshot yang disimpan

# ---------- Logging ----------
mkdir -p "$(dirname "$LOG_FILE")"

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

# ---------- Penanganan error ----------
on_error() {
    log "ERROR: script gagal di baris $1 (exit code $2)"
}
trap 'on_error "$LINENO" "$?"' ERR

log "Provisioning dimulai - simulasi VM baru menyala"

# ---------- Pre-check ----------
if ! command -v rsync >/dev/null 2>&1; then
    log "ERROR: rsync tidak ditemukan. Install dulu (apt-get install -y rsync)"
    exit 1
fi

# Cegah dua proses backup berjalan bersamaan
exec 200>"$LOCK_FILE"
if ! flock -n 200; then
    log "PERINGATAN: backup lain sedang berjalan, keluar"
    exit 1
fi

# ---------- Siapkan direktori ----------
mkdir -p "$SOURCE_DIR" "$BACKUP_DIR"
log "Direktori siap: sumber=$SOURCE_DIR, tujuan=$BACKUP_DIR"

# Data contoh (hanya dibuat jika belum ada, supaya idempotent)
if [ -z "$(ls -A "$SOURCE_DIR")" ]; then
    echo "Laporan keuangan Q4"  > "$SOURCE_DIR/laporan.txt"
    echo "Daftar pelanggan"     > "$SOURCE_DIR/pelanggan.txt"
    log "Folder sumber kosong, data contoh dibuat"
fi

# ---------- Proses backup ----------
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
DEST="$BACKUP_DIR/backup-$TIMESTAMP"
TMP_DEST="$DEST.partial"

RSYNC_OPTS=(-a --delete)
if [ -d "$LATEST_LINK" ]; then
    # File yang tidak berubah di-hardlink ke snapshot sebelumnya (hemat ruang)
    RSYNC_OPTS+=(--link-dest="$(readlink -f "$LATEST_LINK")")
fi

log "Memulai backup ke $DEST"
rsync "${RSYNC_OPTS[@]}" "$SOURCE_DIR"/ "$TMP_DEST"/

# Pindahkan hanya jika rsync sukses (backup setengah jadi tidak dianggap valid)
mv "$TMP_DEST" "$DEST"
ln -sfn "$DEST" "$LATEST_LINK"
log "Backup selesai: $DEST ($(find "$DEST" -type f | wc -l) file)"

# ---------- Rotasi snapshot lama ----------
find "$BACKUP_DIR" -maxdepth 1 -type d -name 'backup-*' ! -name '*.partial' \
    | sort | head -n -"$RETENTION" | xargs -r rm -rf
log "Rotasi selesai, maksimal $RETENTION snapshot disimpan"

log "Provisioning selesai"
# ----------- Rotasi snapshot lama -----------
find "$BACKUP_DIR" -maxdepth 1 -type d -name 'backup-*' ! -name '*.partial' \
  | sort | head -n -"$RETENTION" | xargs -r rm -rf
log "Rotasi selesai, maksimal $RETENTION snapshot disimpan"

log "Provisioning selesai"

# ----------- Jadwalkan backup otomatis dengan cron -----------
if [ ! -f /etc/cron.d/auto-backup ]; then
  echo "* * * * * root /opt/provision/provision.sh >> /opt/provision/cron.log 2>&1" > /etc/cron.d/auto-backup
  chmod 0644 /etc/cron.d/auto-backup
fi
service cron start
log "Cron terjadwal aktif (interval 1 menit)"

flock -u 200
# Jaga container tetap hidup agar bisa diamati
tail -f /dev/null
