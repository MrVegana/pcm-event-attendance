"""
PCM Event Attendance - REST API Backend
=======================================
Sistem Absensi & Manajemen Kehadiran Event Public Campus Ministry (PCM).

Stack  : Python FastAPI + SQLAlchemy + SQLite + Pydantic
Run    : uvicorn main:app --reload --host 0.0.0.0 --port 8000
Docs   : http://127.0.0.1:8000/docs
"""

from contextlib import asynccontextmanager
from datetime import datetime
from typing import AsyncIterator, List, Optional

from fastapi import Depends, FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from sqlalchemy import Column, Integer, String, create_engine
from sqlalchemy.orm import Session, declarative_base, sessionmaker

# ---------------------------------------------------------------------------
# 1. KONFIGURASI DATABASE (SQLAlchemy + SQLite)
# ---------------------------------------------------------------------------
DATABASE_URL = "sqlite:///./pcm_attendance.db"

# check_same_thread=False dibutuhkan SQLite agar aman dipakai multi-thread Uvicorn.
engine = create_engine(
    DATABASE_URL,
    connect_args={"check_same_thread": False},
)

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()


class Attendance(Base):
    """Tabel `attendances` - menyimpan data kehadiran peserta event PCM."""

    __tablename__ = "attendances"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    participant_name = Column(String, nullable=False)
    university = Column(String, nullable=False)
    whatsapp_number = Column(String, nullable=False)
    event_name = Column(String, nullable=False)
    attendance_status = Column(String, nullable=False)
    notes = Column(String, nullable=True)
    photo_path = Column(String, nullable=True)
    created_at = Column(String, nullable=False)


# ---------------------------------------------------------------------------
# 2. SKEMA PYDANTIC (Validasi Request & Response)
# ---------------------------------------------------------------------------
class AttendanceCreate(BaseModel):
    """Payload untuk POST /attendances."""

    participant_name: str = Field(..., min_length=1, max_length=120)
    university: str = Field(..., min_length=1, max_length=120)
    whatsapp_number: str = Field(..., min_length=1, max_length=30)
    event_name: str = Field(..., min_length=1, max_length=120)
    attendance_status: str = Field(..., min_length=1, max_length=30)
    notes: Optional[str] = None
    photo_path: Optional[str] = None


class AttendanceUpdate(BaseModel):
    """Payload untuk PUT /attendances/{id}."""

    participant_name: str = Field(..., min_length=1, max_length=120)
    university: str = Field(..., min_length=1, max_length=120)
    whatsapp_number: str = Field(..., min_length=1, max_length=30)
    event_name: str = Field(..., min_length=1, max_length=120)
    attendance_status: str = Field(..., min_length=1, max_length=30)
    notes: Optional[str] = None
    photo_path: Optional[str] = None


class AttendanceResponse(BaseModel):
    """Representasi JSON satu baris data kehadiran."""

    id: int
    participant_name: str
    university: str
    whatsapp_number: str
    event_name: str
    attendance_status: str
    notes: Optional[str] = None
    photo_path: Optional[str] = None
    created_at: str

    model_config = {"from_attributes": True}


class MessageResponse(BaseModel):
    """Response generik untuk operasi DELETE."""

    message: str
    id: int


# ---------------------------------------------------------------------------
# 3. HELPER DATABASE & AUTO-SEEDING
# ---------------------------------------------------------------------------
def now_iso() -> str:
    """Timestamp ISO 8601 waktu lokal saat ini."""
    return datetime.now().isoformat(timespec="seconds")


def get_db():
    """Dependency provider: satu session database per request."""
    db: Session = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def seed_database() -> None:
    """Isi 4 data dummy realistis jika tabel attendances masih kosong."""
    db: Session = SessionLocal()
    try:
        if db.query(Attendance).count() > 0:
            return

        dummy_data = [
            Attendance(
                participant_name="Yohanes Sitorus",
                university="Matana University",
                whatsapp_number="081234567890",
                event_name="Studi Alkitab inVerse",
                attendance_status="Hadir",
                notes="Datang lebih awal dan membantu tim logistik.",
                photo_path=None,
                created_at=now_iso(),
            ),
            Attendance(
                participant_name="Maria Christina Hutapea",
                university="UMN",
                whatsapp_number="081298765432",
                event_name="PCM Day",
                attendance_status="Terlambat",
                notes="Terjebak macet di Tol Janger, tiba 20 menit setelah acara mulai.",
                photo_path=None,
                created_at=now_iso(),
            ),
            Attendance(
                participant_name="Daniel Pratama Wijaya",
                university="UPH",
                whatsapp_number="085712345678",
                event_name="Mission Trip",
                attendance_status="Hadir",
                notes="Ikut seluruh rangkaian pelayanan dan doa pagi.",
                photo_path=None,
                created_at=now_iso(),
            ),
            Attendance(
                participant_name="Ruth Angelica Tanaya",
                university="Binus",
                whatsapp_number="082112345678",
                event_name="Pelatihan Kepemimpinan",
                attendance_status="Izin",
                notes="Izin karena jadwal ujian akhir semester di kampus.",
                photo_path=None,
                created_at=now_iso(),
            ),
        ]

        db.add_all(dummy_data)
        db.commit()
        print(f"[SEED] Berhasil menambahkan {len(dummy_data)} data dummy kehadiran.")
    finally:
        db.close()


# ---------------------------------------------------------------------------
# 4. LIFESPAN: BUAT TABEL + AUTO-SEED SAAT STARTUP
# ---------------------------------------------------------------------------
@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    Base.metadata.create_all(bind=engine)
    seed_database()
    print("[STARTUP] PCM Event Attendance API siap di http://127.0.0.1:8000")
    yield
    print("[SHUTDOWN] PCM Event Attendance API berhenti.")


# ---------------------------------------------------------------------------
# 5. INISIALISASI APP + CORS
# ---------------------------------------------------------------------------
app = FastAPI(
    title="PCM Event Attendance API",
    description=(
        "REST API Sistem Absensi & Manajemen Kehadiran Event "
        "Public Campus Ministry (PCM)."
    ),
    version="1.0.0",
    lifespan=lifespan,
)

# Allow all origins/methods/headers agar bisa diakses dari Flutter Web,
# Android Emulator (10.0.2.2), maupun Desktop (127.0.0.1).
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ---------------------------------------------------------------------------
# 6. ENDPOINT CRUD
# ---------------------------------------------------------------------------
@app.get("/", tags=["Health"])
def root() -> dict:
    """Health check sederhana."""
    return {
        "app": "PCM Event Attendance API",
        "version": "1.0.0",
        "docs": "/docs",
        "status": "running",
    }


@app.get(
    "/attendances",
    response_model=List[AttendanceResponse],
    tags=["Attendances"],
    summary="Ambil seluruh data kehadiran (terbaru lebih dulu)",
)
def get_attendances(db: Session = Depends(get_db)):
    """Mengembalikan list JSON seluruh kehadiran, diurutkan dari yang terbaru."""
    return (
        db.query(Attendance)
        .order_by(Attendance.created_at.desc(), Attendance.id.desc())
        .all()
    )


@app.get(
    "/attendances/{attendance_id}",
    response_model=AttendanceResponse,
    tags=["Attendances"],
    summary="Ambil satu data kehadiran berdasarkan id",
)
def get_attendance(attendance_id: int, db: Session = Depends(get_db)):
    """Mengembalikan 1 objek JSON, atau HTTP 404 jika tidak ditemukan."""
    data = db.query(Attendance).filter(Attendance.id == attendance_id).first()
    if data is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Data kehadiran dengan id {attendance_id} tidak ditemukan.",
        )
    return data


@app.post(
    "/attendances",
    response_model=AttendanceResponse,
    status_code=status.HTTP_201_CREATED,
    tags=["Attendances"],
    summary="Tambah data kehadiran baru",
)
def create_attendance(payload: AttendanceCreate, db: Session = Depends(get_db)):
    """Menambah data baru, mengembalikan HTTP 201 & objek JSON hasil simpan."""
    new_data = Attendance(
        participant_name=payload.participant_name.strip(),
        university=payload.university.strip(),
        whatsapp_number=payload.whatsapp_number.strip(),
        event_name=payload.event_name.strip(),
        attendance_status=payload.attendance_status.strip(),
        notes=payload.notes.strip() if payload.notes else None,
        photo_path=payload.photo_path,
        created_at=now_iso(),
    )
    db.add(new_data)
    db.commit()
    db.refresh(new_data)
    return new_data


@app.put(
    "/attendances/{attendance_id}",
    response_model=AttendanceResponse,
    tags=["Attendances"],
    summary="Perbarui data kehadiran berdasarkan id",
)
def update_attendance(
    attendance_id: int,
    payload: AttendanceUpdate,
    db: Session = Depends(get_db),
):
    """Memperbarui seluruh field data berdasarkan id, mengembalikan HTTP 200."""
    data = db.query(Attendance).filter(Attendance.id == attendance_id).first()
    if data is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Data kehadiran dengan id {attendance_id} tidak ditemukan.",
        )

    data.participant_name = payload.participant_name.strip()
    data.university = payload.university.strip()
    data.whatsapp_number = payload.whatsapp_number.strip()
    data.event_name = payload.event_name.strip()
    data.attendance_status = payload.attendance_status.strip()
    data.notes = payload.notes.strip() if payload.notes else None
    data.photo_path = payload.photo_path

    db.commit()
    db.refresh(data)
    return data


@app.delete(
    "/attendances/{attendance_id}",
    response_model=MessageResponse,
    tags=["Attendances"],
    summary="Hapus data kehadiran berdasarkan id",
)
def delete_attendance(attendance_id: int, db: Session = Depends(get_db)):
    """Menghapus data berdasarkan id, mengembalikan HTTP 200 & pesan sukses."""
    data = db.query(Attendance).filter(Attendance.id == attendance_id).first()
    if data is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Data kehadiran dengan id {attendance_id} tidak ditemukan.",
        )

    db.delete(data)
    db.commit()
    return MessageResponse(
        message=f"Data kehadiran id {attendance_id} berhasil dihapus.",
        id=attendance_id,
    )


# ---------------------------------------------------------------------------
# 7. ENTRY POINT (opsional, untuk `python main.py`)
# ---------------------------------------------------------------------------
if __name__ == "__main__":
    import uvicorn

    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
