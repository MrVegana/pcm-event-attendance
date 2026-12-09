# PCM Event Attendance — Backend REST API

REST API untuk aplikasi **PCM Event Attendance** (Sistem Absensi & Manajemen
Kehadiran Event Public Campus Ministry).

Stack: **Python FastAPI + Uvicorn + SQLAlchemy + SQLite + Pydantic**

## Instalasi

```bash
cd backend
python -m venv venv

# Windows
venv\Scripts\activate
# macOS / Linux
source venv/bin/activate

pip install -r requirements.txt
```

## Menjalankan Server

```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Server: **http://127.0.0.1:8000**
Swagger UI: **http://127.0.0.1:8000/docs**

Tabel `attendances` dibuat otomatis saat startup. Jika tabel masih kosong,
backend mengisi otomatis **4 data dummy realistis** (Matana University, UMN,
UPH, Binus) sehingga aplikasi langsung siap diuji.

Database tersimpan pada file `pcm_attendance.db`. Hapus file tersebut untuk
memicu ulang auto-seeding.

## Endpoint

| Method | Endpoint | Sukses | Keterangan |
| --- | --- | --- | --- |
| `GET` | `/` | 200 | Health check |
| `GET` | `/attendances` | 200 | Semua data, urut terbaru |
| `GET` | `/attendances/{id}` | 200 | Satu data / 404 jika tidak ada |
| `POST` | `/attendances` | 201 | Tambah data baru |
| `PUT` | `/attendances/{id}` | 200 | Perbarui data / 404 |
| `DELETE` | `/attendances/{id}` | 200 | Hapus data / 404 |

### Contoh: tambah data

```bash
curl -X POST http://127.0.0.1:8000/attendances \
  -H "Content-Type: application/json" \
  -d '{
    "participant_name": "Steven Wijaya",
    "university": "Untar",
    "whatsapp_number": "081377788899",
    "event_name": "Gathering PCM",
    "attendance_status": "Hadir",
    "notes": "Peserta baru dari Untar",
    "photo_path": null
  }'
```

### Contoh: hapus data

```bash
curl -X DELETE http://127.0.0.1:8000/attendances/1
# {"message":"Data kehadiran id 1 berhasil dihapus.","id":1}
```

## Skema Tabel `attendances`

| Kolom | Tipe | Aturan |
| --- | --- | --- |
| `id` | Integer | Primary Key, Auto Increment |
| `participant_name` | String | Wajib |
| `university` | String | Wajib |
| `whatsapp_number` | String | Wajib |
| `event_name` | String | Wajib |
| `attendance_status` | String | Wajib (`Hadir` / `Izin` / `Terlambat`) |
| `notes` | String | Opsional (nullable) |
| `photo_path` | String | Opsional (nullable) |
| `created_at` | String | Otomatis ISO timestamp saat dibuat |

## CORS

`CORSMiddleware` dikonfigurasi `allow_origins=["*"]`, `allow_methods=["*"]`,
`allow_headers=["*"]` sehingga dapat diakses dari:

* **Flutter Web** → `http://localhost:<port>`
* **Android Emulator** → `http://10.0.2.2:8000`
* **Desktop / iOS Simulator** → `http://127.0.0.1:8000`
