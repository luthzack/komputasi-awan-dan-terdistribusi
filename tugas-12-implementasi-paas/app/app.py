"""
Tugas 12 - Aplikasi Flask sederhana untuk dideploy ke platform PaaS.
"""

import os
import datetime
from flask import Flask, jsonify

app = Flask(__name__)

NAMA_KELOMPOK = "KELOMPOK 6"


@app.route("/")
def index():
    # TODO 1: kembalikan response yang menampilkan NAMA_KELOMPOK dan
    # waktu server saat ini (datetime.datetime.now()).
    # Waktu diambil setiap ada request, jadi selalu menampilkan waktu terkini.
    waktu_server = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    return f"<h1>{NAMA_KELOMPOK}</h1><p>Waktu server: {waktu_server}</p>"


@app.route("/health")
def health():
    # TODO 2: kembalikan JSON status sehat, mis. {"status": "ok", "timestamp": ...}
    # Endpoint ini dipakai platform PaaS untuk mengecek apakah aplikasi masih hidup.
    return jsonify({
        "status": "ok",
        "timestamp": datetime.datetime.now().isoformat(),
    }), 200


if __name__ == "__main__":
    # Platform PaaS umumnya menyediakan PORT lewat environment variable.
    port = int(os.environ.get("PORT", 5000))
    app.run(host="0.0.0.0", port=port)
