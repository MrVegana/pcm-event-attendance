# PCM Jakarta Attendance — Backend REST API

REST API absensi pelayan **Public Campus Ministry Jakarta** dengan dua peran:
**Portal Admin BPH** dan **Portal Officer**.

Stack: **Python FastAPI + Uvicorn + SQLAlchemy + SQLite + Pydantic**

## Instalasi & Menjalankan

```bash
cd backend
python -m venv venv
venv\Scripts\activate        # Windows
# source venv/bin/activate   # macOS / Linux
pip install -r requirements.txt

uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

* API: **http://127.0.0.1:8000**
* Swagger UI: **http://127.0.0.1:8000/docs**
* Database: `pcm_attendance.db`

## Migrasi & Seed Otomatis

Saat startup backend:

1. Membuat tabel `officers`, `events`, dan `attendances` bila belum ada.
2. Memigrasikan tabel `attendances` versi lama (`participant_name`,
   `university`, `whatsapp_number`, `attendance_status`) ke skema baru secara
   idempotent. Status `Terlambat` dinormalisasi menjadi `Menyusul`.
3. Mengisi **10 pelayan** lintas divisi, **4 event** PCM, dan matriks
   kehadiran demo bila datanya masih kosong.
4. Menghubungkan catatan lama ke pelayan berdasarkan nama yang sama.

Hapus `pcm_attendance.db` untuk memicu ulang migrasi + seed dari nol.

## Kode Akses Admin

Kode demo Admin BPH: **`pcmbph2026`**

## Endpoint

| Method | Endpoint | Keterangan |
| --- | --- | --- |
| `GET` | `/` | Health check |
| `POST` | `/auth/login` | Login `admin` (access_code) atau `officer` (officer_id/name + **pin**) |
| `GET` | `/officers` | Seluruh pelayan |
| `POST` | `/officers` | Tambah pelayan (PIN default: 4 digit terakhir WA) |
| `PUT` | `/officers/{id}/pin` | Ganti PIN officer atau reset oleh Admin (`reset_by_admin: true`) |
| `DELETE` | `/officers/{id}` | Hapus pelayan |
| `GET` | `/events` | Seluruh kegiatan |
| `POST` | `/events` | Tambah kegiatan |
| `PUT` | `/events/{id}` | Perbarui kegiatan |
| `DELETE` | `/events/{id}` | Hapus kegiatan |
| `GET` | `/attendances` | Semua catatan; filter `?officer_name=` / `?officer_id=` |
| `POST` | `/attendances` | Tambah catatan kehadiran |
| `PUT` | `/attendances/{id}` | Perbarui catatan kehadiran |
| `DELETE` | `/attendances/{id}` | Hapus catatan kehadiran |

### Contoh login admin

```bash
curl -X POST http://127.0.0.1:8000/auth/login \
  -H "Content-Type: application/json" \
  -d '{"role":"admin","access_code":"pcmbph2026"}'
```

### Contoh login officer

```bash
curl -X POST http://127.0.0.1:8000/auth/login \
  -H "Content-Type: application/json" \
  -d '{"role":"officer","officer_id":1,"pin":"7890"}'
```

PIN officer default adalah **4 digit terakhir nomor WhatsApp**. Jika tidak
cocok, API mengembalikan `401 {"detail":"PIN Officer salah"}`.

### Contoh ganti / reset PIN

```bash
# Ganti PIN oleh officer
curl -X PUT http://127.0.0.1:8000/officers/1/pin \
  -H "Content-Type: application/json" \
  -d '{"old_pin":"7890","new_pin":"4321"}'

# Reset PIN oleh Admin BPH (kembali ke 4 digit terakhir WA)
curl -X PUT http://127.0.0.1:8000/officers/1/pin \
  -H "Content-Type: application/json" \
  -d '{"reset_by_admin":true}'
```

### Contoh tambah kehadiran

```bash
curl -X POST http://127.0.0.1:8000/attendances \
  -H "Content-Type: application/json" \
  -d '{
    "officer_id": 1,
    "name": "Yohanes Sitorus",
    "division": "BPH",
    "campus": "Matana University",
    "whatsapp": "081234567890",
    "event_name": "Vesper Natal",
    "status": "Hadir",
    "notes": "Hadir tepat waktu.",
    "photo_path": null
  }'
```

## Skema Tabel

### `officers`
| Kolom | Tipe | Aturan |
| --- | --- | --- |
| `id` | Integer | Primary Key, Auto Increment |
| `name` | String | Wajib |
| `division` | String | `BPH`, `Internal`, `Eksternal`, `Pengmas`, `Litbang`, `Pelin`, `Komdigi`, `Merchandise` |
| `campus` | String | Wajib |
| `whatsapp` | String | Wajib |
| `pin` | String | Default 4 digit terakhir WhatsApp (fallback `1234`); tidak dikembalikan di `GET /officers` |

### `events`
| Kolom | Tipe | Aturan |
| --- | --- | --- |
| `id` | Integer | Primary Key, Auto Increment |
| `title` | String | Wajib |
| `category` | String | `Offline Service`, `Rapat`, `PCM Care Group`, `Vesper`, `PCM Sports Day`, `PCM Goes To School` |
| `event_date` | String | Wajib (`YYYY-MM-DD`) |
| `location` | String | Wajib |
| `description` | String | Opsional |

### `attendances`
| Kolom | Tipe | Aturan |
| --- | --- | --- |
| `id` | Integer | Primary Key, Auto Increment |
| `officer_id` | Integer | Opsional, relasi ke `officers.id` |
| `name` | String | Wajib |
| `division` | String | Wajib |
| `campus` | String | Wajib |
| `whatsapp` | String | Wajib |
| `event_name` | String | Wajib |
| `status` | String | `Hadir`, `Izin`, atau `Menyusul` |
| `notes` | String | Default kosong |
| `photo_path` | String | Opsional (bisa data URI base64 untuk Web & Android) |
| `created_at` | String | Timestamp ISO 8601 |

## CORS

`CORSMiddleware` memakai `allow_origins=["*"]`, `allow_methods=["*"]`, dan
`allow_headers=["*"]` sehingga dapat diakses dari Flutter Web, Android Emulator
(`http://10.0.2.2:8000`), desktop, maupun HP fisik di jaringan yang sama.
