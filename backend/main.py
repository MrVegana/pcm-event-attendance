"""
PCM Jakarta Attendance - REST API Backend
=========================================
Sistem absensi pelayan Public Campus Ministry Jakarta dengan dua peran:
Portal Admin BPH dan Portal Officer.

Stack  : Python FastAPI + SQLAlchemy + SQLite + Pydantic
Run    : uvicorn main:app --reload --host 0.0.0.0 --port 8000
Docs   : http://127.0.0.1:8000/docs
"""

from contextlib import asynccontextmanager
from datetime import datetime
from typing import AsyncIterator, List, Literal, Optional

from fastapi import Depends, FastAPI, HTTPException, Query, status
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field, field_validator
from sqlalchemy import Column, Integer, String, create_engine, func, inspect, text
from sqlalchemy.orm import Session, declarative_base, sessionmaker

# ---------------------------------------------------------------------------
# 1. KONFIGURASI DATABASE (SQLAlchemy + SQLite)
# ---------------------------------------------------------------------------
DATABASE_URL = "sqlite:///./pcm_attendance.db"

engine = create_engine(
    DATABASE_URL,
    connect_args={"check_same_thread": False},
)

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

ADMIN_ACCESS_CODE = "pcmbph2026"

DIVISIONS = [
    "BPH",
    "Internal",
    "Eksternal",
    "Pengmas",
    "Litbang",
    "Pelin",
    "Komdigi",
    "Merchandise",
]

EVENT_CATEGORIES = [
    "Offline Service",
    "Rapat",
    "PCM Care Group",
    "Vesper",
    "PCM Sports Day",
    "PCM Goes To School",
]

ATTENDANCE_STATUSES = ["Hadir", "Izin", "Menyusul"]

Division = Literal[
    "BPH",
    "Internal",
    "Eksternal",
    "Pengmas",
    "Litbang",
    "Pelin",
    "Komdigi",
    "Merchandise",
]
EventCategory = Literal[
    "Offline Service",
    "Rapat",
    "PCM Care Group",
    "Vesper",
    "PCM Sports Day",
    "PCM Goes To School",
]
AttendanceStatus = Literal["Hadir", "Izin", "Menyusul"]


# ---------------------------------------------------------------------------
# 2. MODEL DATABASE
# ---------------------------------------------------------------------------
class Officer(Base):
    """Pelayan PCM Jakarta yang terdaftar di direktori organisasi."""

    __tablename__ = "officers"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    name = Column(String, nullable=False)
    division = Column(String, nullable=False)
    campus = Column(String, nullable=False)
    whatsapp = Column(String, nullable=False)
    pin = Column(String, nullable=False, default="1234")


class Event(Base):
    """Kegiatan PCM Jakarta yang dijadwalkan oleh Admin BPH."""

    __tablename__ = "events"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    title = Column(String, nullable=False)
    category = Column(String, nullable=False)
    event_date = Column(String, nullable=False)
    location = Column(String, nullable=False)
    description = Column(String, nullable=True)


class Attendance(Base):
    """Catatan kehadiran seorang pelayan pada satu kegiatan."""

    __tablename__ = "attendances"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    officer_id = Column(Integer, nullable=True, index=True)
    name = Column(String, nullable=False)
    division = Column(String, nullable=False)
    campus = Column(String, nullable=False)
    whatsapp = Column(String, nullable=False)
    event_name = Column(String, nullable=False)
    status = Column(String, nullable=False)
    notes = Column(String, nullable=False, default="")
    photo_path = Column(String, nullable=True)
    created_at = Column(String, nullable=False)


# ---------------------------------------------------------------------------
# 3. SKEMA PYDANTIC (Validasi Request & Response)
# ---------------------------------------------------------------------------
class OfficerCreate(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    division: Division
    campus: str = Field(..., min_length=1, max_length=120)
    whatsapp: str = Field(..., min_length=1, max_length=30)
    pin: Optional[str] = Field(default=None, min_length=4, max_length=12)

    @field_validator("pin")
    @classmethod
    def validate_pin(cls, value: Optional[str]) -> Optional[str]:
        if value is None:
            return value
        pin = value.strip()
        if not pin.isdigit():
            raise ValueError("PIN harus berupa angka.")
        return pin


class OfficerResponse(BaseModel):
    id: int
    name: str
    division: Division
    campus: str
    whatsapp: str

    model_config = {"from_attributes": True}


class EventCreate(BaseModel):
    title: str = Field(..., min_length=2, max_length=150)
    category: EventCategory
    event_date: str = Field(..., min_length=4, max_length=30)
    location: str = Field(..., min_length=2, max_length=150)
    description: Optional[str] = None


class EventUpdate(EventCreate):
    pass


class EventResponse(EventCreate):
    id: int

    model_config = {"from_attributes": True}


class AttendanceCreate(BaseModel):
    officer_id: Optional[int] = None
    name: str = Field(..., min_length=2, max_length=120)
    division: Division
    campus: str = Field(..., min_length=1, max_length=120)
    whatsapp: str = Field(..., min_length=1, max_length=30)
    event_name: str = Field(..., min_length=2, max_length=150)
    status: AttendanceStatus
    notes: str = ""
    photo_path: Optional[str] = None


class AttendanceUpdate(AttendanceCreate):
    pass


class AttendanceResponse(AttendanceCreate):
    id: int
    created_at: str

    model_config = {"from_attributes": True}


class LoginRequest(BaseModel):
    role: Literal["admin", "officer"]
    access_code: Optional[str] = None
    officer_id: Optional[int] = None
    name: Optional[str] = None
    pin: Optional[str] = None


class LoginResponse(BaseModel):
    role: str
    message: str
    officer: Optional[OfficerResponse] = None


class PinUpdateRequest(BaseModel):
    old_pin: Optional[str] = None
    new_pin: Optional[str] = None
    reset_by_admin: bool = False


class PinUpdateResponse(BaseModel):
    message: str
    id: int
    pin: str


class MessageResponse(BaseModel):
    message: str
    id: int


# ---------------------------------------------------------------------------
# 4. MIGRASI & SEED DATA
# ---------------------------------------------------------------------------
def now_iso() -> str:
    return datetime.now().isoformat(timespec="seconds")


def default_pin_from_whatsapp(whatsapp: str) -> str:
    """PIN default = 4 digit terakhir nomor WhatsApp (fallback 1234)."""
    digits = "".join(character for character in (whatsapp or "") if character.isdigit())
    if len(digits) >= 4:
        return digits[-4:]
    return "1234"


def get_db():
    db: Session = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def prepare_database() -> None:
    """Buat tabel baru dan migrasikan tabel attendances versi lama.

    Versi sebelumnya memakai kolom participant_name/university/whatsapp_number/
    attendance_status. Tabel lama di-rename, disalin ke skema baru, lalu dihapus
    agar tidak muncul error "no such column" saat aplikasi dijalankan.

    Fungsi ini idempotent: jika proses migrasi sempat terhenti dan menyisakan
    tabel attendances_legacy, data yang belum tersalin akan disalin ulang tanpa
    membuat duplikat sebelum tabel lama dihapus.
    """
    inspector = inspect(engine)
    existing_tables = set(inspector.get_table_names())

    if "officers" in existing_tables:
        officer_columns = {
            column["name"] for column in inspector.get_columns("officers")
        }
        if "pin" not in officer_columns:
            with engine.begin() as connection:
                connection.execute(
                    text(
                        "ALTER TABLE officers "
                        "ADD COLUMN pin VARCHAR NOT NULL DEFAULT '1234'"
                    )
                )
                officers = connection.execute(
                    text("SELECT id, whatsapp FROM officers")
                ).fetchall()
                for officer_id, whatsapp in officers:
                    connection.execute(
                        text("UPDATE officers SET pin = :pin WHERE id = :id"),
                        {
                            "pin": default_pin_from_whatsapp(whatsapp),
                            "id": officer_id,
                        },
                    )
            print("[MIGRASI] Kolom pin ditambahkan dan diisi dari nomor WhatsApp.")

    if "attendances" in existing_tables:
        columns = {column["name"] for column in inspector.get_columns("attendances")}
        if "participant_name" in columns or "status" not in columns:
            with engine.begin() as connection:
                connection.execute(text("DROP TABLE IF EXISTS attendances_legacy"))
                connection.execute(
                    text("ALTER TABLE attendances RENAME TO attendances_legacy")
                )
            existing_tables.discard("attendances")
            existing_tables.add("attendances_legacy")

    Base.metadata.create_all(bind=engine)

    if "attendances_legacy" in existing_tables:
        legacy_columns = {
            column["name"]
            for column in inspector.get_columns("attendances_legacy")
        }
        with engine.begin() as connection:
            if "participant_name" in legacy_columns:
                connection.execute(
                    text(
                        """
                        INSERT INTO attendances (
                            officer_id, name, division, campus, whatsapp,
                            event_name, status, notes, photo_path, created_at
                        )
                        SELECT
                            NULL,
                            COALESCE(legacy.participant_name, 'Tanpa Nama'),
                            'Internal',
                            COALESCE(legacy.university, ''),
                            COALESCE(legacy.whatsapp_number, ''),
                            COALESCE(legacy.event_name, 'Kegiatan PCM'),
                            CASE
                                WHEN legacy.attendance_status = 'Terlambat'
                                    THEN 'Menyusul'
                                ELSE COALESCE(legacy.attendance_status, 'Hadir')
                            END,
                            COALESCE(legacy.notes, ''),
                            legacy.photo_path,
                            COALESCE(legacy.created_at, '')
                        FROM attendances_legacy AS legacy
                        WHERE NOT EXISTS (
                            SELECT 1 FROM attendances AS current
                            WHERE current.name = COALESCE(legacy.participant_name, '')
                              AND current.event_name = COALESCE(legacy.event_name, '')
                              AND current.created_at = COALESCE(legacy.created_at, '')
                        )
                        """
                    )
                )
            connection.execute(text("DROP TABLE attendances_legacy"))
        print("[MIGRASI] Tabel attendances lama berhasil dipindahkan ke skema baru.")


SEED_OFFICERS = [
    {
        "name": "Yohanes Sitorus",
        "division": "BPH",
        "campus": "Matana University",
        "whatsapp": "081234567890",
    },
    {
        "name": "Maria Christina Hutapea",
        "division": "Internal",
        "campus": "UMN",
        "whatsapp": "081298765432",
    },
    {
        "name": "Daniel Pratama Wijaya",
        "division": "Eksternal",
        "campus": "UPH",
        "whatsapp": "085712345678",
    },
    {
        "name": "Ruth Angelica Tanaya",
        "division": "Pengmas",
        "campus": "Binus",
        "whatsapp": "082112345678",
    },
    {
        "name": "Steven Wijaya",
        "division": "Litbang",
        "campus": "Untar",
        "whatsapp": "081377788899",
    },
    {
        "name": "Grace Natalia Putri",
        "division": "Pelin",
        "campus": "UPH",
        "whatsapp": "081311122233",
    },
    {
        "name": "Andreas Kurniawan",
        "division": "Komdigi",
        "campus": "Binus",
        "whatsapp": "081822233344",
    },
    {
        "name": "Deborah Sihombing",
        "division": "Merchandise",
        "campus": "UMN",
        "whatsapp": "081744455566",
    },
    {
        "name": "Samuel Hutagalung",
        "division": "Internal",
        "campus": "Matana University",
        "whatsapp": "081255566677",
    },
    {
        "name": "Naomi Simanjuntak",
        "division": "BPH",
        "campus": "Untar",
        "whatsapp": "081688899900",
    },
]


SEED_EVENTS = [
    {
        "title": "Offline Service Desember",
        "category": "Offline Service",
        "event_date": "2026-12-13",
        "location": "GKI Kwitang, Jakarta Pusat",
        "description": "Ibadah offline gabungan pelayan PCM Jakarta.",
    },
    {
        "title": "Rapat Koordinasi BPH",
        "category": "Rapat",
        "event_date": "2026-12-16",
        "location": "Sekretariat PCM Jakarta",
        "description": "Evaluasi program kerja dan persiapan pelayanan akhir tahun.",
    },
    {
        "title": "PCM Care Group",
        "category": "PCM Care Group",
        "event_date": "2026-12-19",
        "location": "Online - Zoom",
        "description": "Sharing dan doa bersama dalam kelompok kecil.",
    },
    {
        "title": "Vesper Natal",
        "category": "Vesper",
        "event_date": "2026-12-22",
        "location": "Kapel St. Yohanes, Jakarta",
        "description": "Perayaan Vesper menjelang Natal bersama mahasiswa.",
    },
]


def seed_officers() -> None:
    db: Session = SessionLocal()
    try:
        if db.query(Officer).count() > 0:
            return
        db.add_all(
            [
                Officer(
                    **officer,
                    pin=default_pin_from_whatsapp(officer["whatsapp"]),
                )
                for officer in SEED_OFFICERS
            ]
        )
        db.commit()
        print(f"[SEED] {len(SEED_OFFICERS)} pelayan PCM berhasil ditambahkan.")
    finally:
        db.close()


def seed_events() -> None:
    db: Session = SessionLocal()
    try:
        if db.query(Event).count() > 0:
            return
        db.add_all([Event(**event) for event in SEED_EVENTS])
        db.commit()
        print(f"[SEED] {len(SEED_EVENTS)} event PCM berhasil ditambahkan.")
    finally:
        db.close()


def link_legacy_attendances() -> None:
    """Hubungkan catatan lama ke officer berdasarkan nama yang sama."""
    db: Session = SessionLocal()
    try:
        officers = {officer.name.lower(): officer for officer in db.query(Officer).all()}
        updated = 0
        for attendance in (
            db.query(Attendance).filter(Attendance.officer_id.is_(None)).all()
        ):
            officer = officers.get(attendance.name.strip().lower())
            if officer is None:
                continue
            attendance.officer_id = officer.id
            attendance.division = officer.division
            attendance.campus = officer.campus
            attendance.whatsapp = officer.whatsapp
            updated += 1
        if updated:
            db.commit()
            print(f"[MIGRASI] {updated} catatan kehadiran lama terhubung ke pelayan.")
    finally:
        db.close()


def seed_attendances() -> None:
    """Isi matriks kehadiran demo untuk seluruh pelayan dan event admin."""
    db: Session = SessionLocal()
    try:
        officers = db.query(Officer).order_by(Officer.id.asc()).all()
        events = db.query(Event).order_by(Event.id.asc()).all()
        if not officers or not events:
            return

        existing_pairs = {
            (attendance.officer_id, attendance.event_name)
            for attendance in db.query(Attendance).all()
        }
        patterns = [
            ["Hadir", "Hadir", "Hadir", "Hadir"],
            ["Hadir", "Hadir", "Hadir", "Izin"],
            ["Hadir", "Hadir", "Menyusul", "Izin"],
            ["Hadir", "Izin", "Menyusul", "Hadir"],
        ]

        added = 0
        for index, officer in enumerate(officers):
            pattern = patterns[index % len(patterns)]
            for event_index, event in enumerate(events):
                if (officer.id, event.title) in existing_pairs:
                    continue
                attendance_status = pattern[event_index % len(pattern)]
                notes = ""
                if attendance_status == "Izin":
                    notes = "Izin karena agenda kampus."
                elif attendance_status == "Menyusul":
                    notes = "Menyusul setelah sesi pertama."
                db.add(
                    Attendance(
                        officer_id=officer.id,
                        name=officer.name,
                        division=officer.division,
                        campus=officer.campus,
                        whatsapp=officer.whatsapp,
                        event_name=event.title,
                        status=attendance_status,
                        notes=notes,
                        photo_path=None,
                        created_at=f"{event.event_date}T09:00:00",
                    )
                )
                added += 1

        if added:
            db.commit()
            print(f"[SEED] {added} catatan kehadiran demo berhasil ditambahkan.")
    finally:
        db.close()


# ---------------------------------------------------------------------------
# 5. LIFESPAN: MIGRASI + SEED SAAT STARTUP
# ---------------------------------------------------------------------------
@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    prepare_database()
    seed_officers()
    seed_events()
    link_legacy_attendances()
    seed_attendances()
    print("[STARTUP] PCM Jakarta Attendance API siap di http://127.0.0.1:8000")
    yield
    print("[SHUTDOWN] PCM Jakarta Attendance API berhenti.")


# ---------------------------------------------------------------------------
# 6. INISIALISASI APP + CORS
# ---------------------------------------------------------------------------
app = FastAPI(
    title="PCM Jakarta Attendance API",
    description=(
        "REST API absensi pelayan Public Campus Ministry Jakarta "
        "dengan Portal Admin BPH dan Portal Officer."
    ),
    version="2.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ---------------------------------------------------------------------------
# 7. ENDPOINT: HEALTH & AUTH
# ---------------------------------------------------------------------------
@app.get("/", tags=["Health"])
def root() -> dict:
    return {
        "app": "PCM Jakarta Attendance API",
        "version": "2.0.0",
        "docs": "/docs",
        "status": "running",
    }


@app.post(
    "/auth/login",
    response_model=LoginResponse,
    tags=["Auth"],
    summary="Login Admin BPH atau Officer",
)
def login(payload: LoginRequest, db: Session = Depends(get_db)):
    if payload.role == "admin":
        if not payload.access_code or payload.access_code.strip() != ADMIN_ACCESS_CODE:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Kode akses BPH tidak valid.",
            )
        return LoginResponse(
            role="admin",
            message="Login Admin BPH berhasil.",
        )

    officer = None
    if payload.officer_id is not None:
        officer = db.query(Officer).filter(Officer.id == payload.officer_id).first()
    if officer is None and payload.name:
        officer = (
            db.query(Officer)
            .filter(func.lower(Officer.name) == payload.name.strip().lower())
            .first()
        )
    if officer is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Pelayan tidak ditemukan. Pilih nama yang terdaftar.",
        )
    if not payload.pin or payload.pin.strip() != (officer.pin or ""):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="PIN Officer salah",
        )
    return LoginResponse(
        role="officer",
        message=f"Login Officer berhasil: {officer.name}.",
        officer=officer,
    )


# ---------------------------------------------------------------------------
# 8. ENDPOINT: OFFICERS
# ---------------------------------------------------------------------------
@app.get(
    "/officers",
    response_model=List[OfficerResponse],
    tags=["Officers"],
    summary="Ambil seluruh pelayan PCM Jakarta",
)
def get_officers(db: Session = Depends(get_db)):
    return (
        db.query(Officer)
        .order_by(Officer.division.asc(), Officer.name.asc())
        .all()
    )


@app.post(
    "/officers",
    response_model=OfficerResponse,
    status_code=status.HTTP_201_CREATED,
    tags=["Officers"],
    summary="Tambah pelayan baru",
)
def create_officer(payload: OfficerCreate, db: Session = Depends(get_db)):
    duplicate = (
        db.query(Officer)
        .filter(func.lower(Officer.name) == payload.name.strip().lower())
        .first()
    )
    if duplicate is not None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Nama pelayan sudah terdaftar.",
        )

    officer = Officer(
        name=payload.name.strip(),
        division=payload.division,
        campus=payload.campus.strip(),
        whatsapp=payload.whatsapp.strip(),
        pin=(
            payload.pin.strip()
            if payload.pin
            else default_pin_from_whatsapp(payload.whatsapp)
        ),
    )
    db.add(officer)
    db.commit()
    db.refresh(officer)
    return officer


@app.put(
    "/officers/{officer_id}/pin",
    response_model=PinUpdateResponse,
    tags=["Officers"],
    summary="Ganti PIN officer atau reset PIN oleh Admin BPH",
)
def update_officer_pin(
    officer_id: int,
    payload: PinUpdateRequest,
    db: Session = Depends(get_db),
):
    officer = db.query(Officer).filter(Officer.id == officer_id).first()
    if officer is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Pelayan dengan id {officer_id} tidak ditemukan.",
        )

    if payload.reset_by_admin:
        new_pin = default_pin_from_whatsapp(officer.whatsapp)
        officer.pin = new_pin
        db.commit()
        return PinUpdateResponse(
            message=f"PIN {officer.name} berhasil direset ke PIN default.",
            id=officer.id,
            pin=new_pin,
        )

    if not payload.old_pin or payload.old_pin.strip() != (officer.pin or ""):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="PIN lama salah.",
        )

    new_pin = (payload.new_pin or "").strip()
    if len(new_pin) < 4:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="PIN baru minimal 4 karakter.",
        )
    if not new_pin.isdigit():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="PIN baru harus berupa angka.",
        )

    officer.pin = new_pin
    db.commit()
    return PinUpdateResponse(
        message="PIN berhasil diperbarui.",
        id=officer.id,
        pin=new_pin,
    )


@app.delete(
    "/officers/{officer_id}",
    response_model=MessageResponse,
    tags=["Officers"],
    summary="Hapus pelayan berdasarkan id",
)
def delete_officer(officer_id: int, db: Session = Depends(get_db)):
    officer = db.query(Officer).filter(Officer.id == officer_id).first()
    if officer is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Pelayan dengan id {officer_id} tidak ditemukan.",
        )

    db.query(Attendance).filter(Attendance.officer_id == officer_id).update(
        {Attendance.officer_id: None}
    )
    db.delete(officer)
    db.commit()
    return MessageResponse(
        message=f"Pelayan {officer.name} berhasil dihapus.",
        id=officer_id,
    )


# ---------------------------------------------------------------------------
# 9. ENDPOINT: EVENTS
# ---------------------------------------------------------------------------
@app.get(
    "/events",
    response_model=List[EventResponse],
    tags=["Events"],
    summary="Ambil seluruh kegiatan PCM",
)
def get_events(db: Session = Depends(get_db)):
    return (
        db.query(Event)
        .order_by(Event.event_date.asc(), Event.id.asc())
        .all()
    )


@app.post(
    "/events",
    response_model=EventResponse,
    status_code=status.HTTP_201_CREATED,
    tags=["Events"],
    summary="Tambah kegiatan baru",
)
def create_event(payload: EventCreate, db: Session = Depends(get_db)):
    event = Event(
        title=payload.title.strip(),
        category=payload.category,
        event_date=payload.event_date.strip(),
        location=payload.location.strip(),
        description=payload.description.strip() if payload.description else None,
    )
    db.add(event)
    db.commit()
    db.refresh(event)
    return event


@app.put(
    "/events/{event_id}",
    response_model=EventResponse,
    tags=["Events"],
    summary="Perbarui kegiatan berdasarkan id",
)
def update_event(
    event_id: int,
    payload: EventUpdate,
    db: Session = Depends(get_db),
):
    event = db.query(Event).filter(Event.id == event_id).first()
    if event is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Kegiatan dengan id {event_id} tidak ditemukan.",
        )

    event.title = payload.title.strip()
    event.category = payload.category
    event.event_date = payload.event_date.strip()
    event.location = payload.location.strip()
    event.description = payload.description.strip() if payload.description else None
    db.commit()
    db.refresh(event)
    return event


@app.delete(
    "/events/{event_id}",
    response_model=MessageResponse,
    tags=["Events"],
    summary="Hapus kegiatan berdasarkan id",
)
def delete_event(event_id: int, db: Session = Depends(get_db)):
    event = db.query(Event).filter(Event.id == event_id).first()
    if event is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Kegiatan dengan id {event_id} tidak ditemukan.",
        )

    db.delete(event)
    db.commit()
    return MessageResponse(
        message=f"Kegiatan {event.title} berhasil dihapus.",
        id=event_id,
    )


# ---------------------------------------------------------------------------
# 10. ENDPOINT: ATTENDANCES
# ---------------------------------------------------------------------------
@app.get(
    "/attendances",
    response_model=List[AttendanceResponse],
    tags=["Attendances"],
    summary="Ambil catatan kehadiran (filter nama pelayan opsional)",
)
def get_attendances(
    officer_name: Optional[str] = Query(default=None),
    officer_id: Optional[int] = Query(default=None),
    db: Session = Depends(get_db),
):
    query = db.query(Attendance)

    if officer_name and officer_name.strip():
        keyword = f"%{officer_name.strip().lower()}%"
        query = query.filter(func.lower(Attendance.name).like(keyword))

    if officer_id is not None:
        query = query.filter(Attendance.officer_id == officer_id)

    return query.order_by(
        Attendance.created_at.desc(),
        Attendance.id.desc(),
    ).all()


@app.post(
    "/attendances",
    response_model=AttendanceResponse,
    status_code=status.HTTP_201_CREATED,
    tags=["Attendances"],
    summary="Tambah catatan kehadiran",
)
def create_attendance(
    payload: AttendanceCreate,
    db: Session = Depends(get_db),
):
    officer = None
    if payload.officer_id is not None:
        officer = db.query(Officer).filter(Officer.id == payload.officer_id).first()
        if officer is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Pelayan untuk catatan kehadiran ini tidak ditemukan.",
            )

    attendance = Attendance(
        officer_id=officer.id if officer else None,
        name=officer.name if officer else payload.name.strip(),
        division=officer.division if officer else payload.division,
        campus=officer.campus if officer else payload.campus.strip(),
        whatsapp=officer.whatsapp if officer else payload.whatsapp.strip(),
        event_name=payload.event_name.strip(),
        status=payload.status,
        notes=payload.notes.strip() if payload.notes else "",
        photo_path=payload.photo_path,
        created_at=now_iso(),
    )
    db.add(attendance)
    db.commit()
    db.refresh(attendance)
    return attendance


@app.put(
    "/attendances/{attendance_id}",
    response_model=AttendanceResponse,
    tags=["Attendances"],
    summary="Perbarui catatan kehadiran",
)
def update_attendance(
    attendance_id: int,
    payload: AttendanceUpdate,
    db: Session = Depends(get_db),
):
    attendance = db.query(Attendance).filter(Attendance.id == attendance_id).first()
    if attendance is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Catatan kehadiran id {attendance_id} tidak ditemukan.",
        )

    officer = None
    if payload.officer_id is not None:
        officer = db.query(Officer).filter(Officer.id == payload.officer_id).first()
        if officer is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Pelayan untuk catatan kehadiran ini tidak ditemukan.",
            )

    attendance.officer_id = officer.id if officer else payload.officer_id
    attendance.name = officer.name if officer else payload.name.strip()
    attendance.division = officer.division if officer else payload.division
    attendance.campus = officer.campus if officer else payload.campus.strip()
    attendance.whatsapp = officer.whatsapp if officer else payload.whatsapp.strip()
    attendance.event_name = payload.event_name.strip()
    attendance.status = payload.status
    attendance.notes = payload.notes.strip() if payload.notes else ""
    attendance.photo_path = payload.photo_path

    db.commit()
    db.refresh(attendance)
    return attendance


@app.delete(
    "/attendances/{attendance_id}",
    response_model=MessageResponse,
    tags=["Attendances"],
    summary="Hapus catatan kehadiran",
)
def delete_attendance(attendance_id: int, db: Session = Depends(get_db)):
    attendance = db.query(Attendance).filter(Attendance.id == attendance_id).first()
    if attendance is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Catatan kehadiran id {attendance_id} tidak ditemukan.",
        )

    db.delete(attendance)
    db.commit()
    return MessageResponse(
        message=f"Catatan kehadiran id {attendance_id} berhasil dihapus.",
        id=attendance_id,
    )


# ---------------------------------------------------------------------------
# 11. ENTRY POINT (opsional: `python main.py`)
# ---------------------------------------------------------------------------
if __name__ == "__main__":
    import uvicorn

    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
