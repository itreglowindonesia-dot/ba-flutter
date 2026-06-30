# Prompt — Generate UI Aplikasi Mobile BA (Flutter)

> Salin seluruh isi blok di bawah ini sebagai prompt ke AI coding assistant (mis. Claude / Cursor / Copilot) untuk membangun UI Flutter. Prompt sudah disesuaikan dengan kontrak `api.md`.

---

Kamu adalah senior Flutter engineer. Bangun aplikasi mobile **"Reporting BA"** (Android & iOS) yang mengonsumsi REST API berikut. Fokus utama: **UI/UX yang rapi, modern, dan production-ready**, lengkap dengan integrasi API, state management, error handling, dan validasi.

## 1. Konteks Aplikasi
Aplikasi untuk **Beauty Advisor (BA)** yang bertugas di outlet. Fitur inti:
1. **Login** (khusus role `ba`, akun harus aktif).
2. **Dashboard** — ringkasan penjualan bulan ini & status absensi hari ini.
3. **Absensi** — check-in / check-out berbasis foto selfie + GPS, dengan aturan jam kerja.
4. **Pengajuan Absensi** — ajukan absensi manual / day-off bila terlewat.
5. **Laporan Penjualan** — input transaksi multi-item (produk, qty, harga) per outlet.
6. **Profil** — lihat/ubah data diri & ganti password.
7. **Notifikasi** — status pengajuan, dll.

## 2. Tech Stack & Arsitektur
- Flutter (null-safety, Material 3).
- State management: **Riverpod** (atau Bloc — pilih satu dan konsisten).
- HTTP: **Dio** dengan interceptor untuk inject `Authorization: Bearer {token}` & penanganan error global.
- Penyimpanan token: **flutter_secure_storage**.
- Routing: **go_router**.
- Struktur folder feature-first: `lib/features/<fitur>/{data,domain,presentation}`, plus `lib/core/{network,theme,widgets,utils}`.
- Buat **model class** + `fromJson`/`toJson` untuk setiap skema response.
- Sediakan layer `Repository` + `ApiService` per fitur; jangan panggil Dio langsung dari widget.

## 3. Spesifikasi API

**Base URL:** `{APP_URL}/api/v1` · **Auth:** Bearer token (Sanctum) · **Timezone:** Asia/Jakarta.

### Envelope Response (WAJIB ditangani konsisten)
- Sukses objek: `{ "success": true, "message"?: string, "data": {...} }`
- Sukses list: `{ "success": true, "data": [...], "meta": { current_page, last_page, per_page, total } }`
- Error: `{ "success": false, "message": string, "errors"?: { field: [..] } }`

Buat wrapper generic `ApiResponse<T>` untuk mem-parsing envelope ini. Tampilkan `message` error ke user via snackbar/dialog; map `errors` ke validasi per-field di form. Kode status: `401` → paksa logout & ke halaman login; `403` → tampilkan pesan akses; `422` → tampilkan validasi; `5xx` → pesan generik.

### Daftar Endpoint
| Method | Path | Auth | Fungsi |
|--------|------|------|--------|
| POST | `/auth/login` | – | Login, terima `token` + `user` |
| POST | `/auth/logout` | ✓ | Revoke token |
| GET | `/auth/me` | ✓ | Data user login |
| GET | `/dashboard` | ✓ | Ringkasan dashboard |
| GET | `/attendance/status` | ✓ | State tombol absensi hari ini |
| POST | `/attendance` | ✓ | Submit check-in/out (foto base64 + GPS) |
| GET | `/attendance` | ✓ | Riwayat absensi (paginated) |
| GET | `/attendance/{id}` | ✓ | Detail absensi |
| GET | `/attendance-requests` | ✓ | Riwayat pengajuan |
| POST | `/attendance-requests` | ✓ | Buat pengajuan (multipart) |
| GET | `/reports` | ✓ | List transaksi (grouped, paginated) |
| POST | `/reports` | ✓ | Buat laporan multi-item |
| GET | `/reports/{group_id}` | ✓ | Detail transaksi |
| PUT | `/reports/{group_id}` | ✓ | Update transaksi |
| DELETE | `/reports/{group_id}` | ✓ | Hapus transaksi |
| GET | `/me/outlets` | ✓ | Outlet milik BA |
| GET | `/me/distributor` | ✓ | Distributor BA |
| GET | `/provinces` | ✓ | Daftar provinsi |
| GET | `/provinces/{id}/cities` | ✓ | Kota per provinsi |
| GET | `/brands` | ✓ | Daftar brand |
| GET | `/brands/{id}/products` | ✓ | Produk per brand (+ HET) |
| GET | `/profile` | ✓ | Detail profil |
| PUT | `/profile` | ✓ | Update profil |
| PUT | `/profile/password` | ✓ | Ganti password |
| GET | `/notifications` | ✓ | List notifikasi (paginated) |
| POST | `/notifications/mark-as-read` | ✓ | Tandai semua terbaca |

## 4. Layar & Komponen UI

### 4.1 Auth
- **Splash** — cek token tersimpan → arahkan ke Dashboard atau Login.
- **Login** — field email & password (toggle visibility), tombol loading state. Tampilkan error API. Simpan token aman lalu ke Dashboard.

### 4.2 Bottom Navigation (Main Shell)
Tab: **Dashboard · Absensi · Laporan · Profil**. Ikon notifikasi (badge unread) di AppBar.

### 4.3 Dashboard
- Kartu greeting (`user.name`, `rbs_name`).
- Kartu metrik: `total_reports_month`, `total_sell_out_month` (format Rupiah).
- Kartu **Status Absensi Hari Ini** (sudah check-in? sudah check-out? day-off?) dengan CTA ke halaman absensi.
- List `recent_reports` (5 terakhir) → tap ke detail.

### 4.4 Absensi
- Panggil `GET /attendance/status` saat masuk. Render tombol utama sesuai `next_type` & `can_submit`. Bila `can_submit=false`, disable tombol & tampilkan `block_reason`.
- Tampilkan `attendance_window` (jam mulai–selesai) & `minimum_work_hours`.
- Form check-in: pilih **outlet** (dropdown dari `status.outlets`, **wajib saat check-in**), ambil **selfie** (kamera depan) → encode **base64 JPEG**, ambil **GPS** (`latitude`,`longitude`). Untuk check-out, outlet opsional.
- Submit `POST /attendance`. Tangani error 422 (di luar jam, belum cukup jam kerja, sudah absen, dll) sebagai snackbar.
- Tab **Riwayat** — list dari `GET /attendance` dengan filter tanggal (`from_date`,`to_date`), infinite scroll/pagination, tap → detail (foto, peta lokasi, jam, status).

### 4.5 Pengajuan Absensi
- List riwayat (`GET /attendance-requests`) dengan badge status (`pending`/`approved`/`rejected`) & `admin_note`.
- Form buat pengajuan (`multipart/form-data`):
  - `type`: pilihan `check-in` / `check-out` / `day-off`.
  - `reason` (min 10 karakter).
  - Jika `check-in`/`check-out`: wajib `date` (≤ hari ini), `time`, `outlet_id`, dan `photo` (file gambar ≤ 2MB).
  - Jika `day-off`: hanya `date` & `reason`.
  - Tampilkan/sembunyikan field secara dinamis sesuai `type`.

### 4.6 Laporan (Reports)
- **List**: `GET /reports` grouped per transaksi (kartu: tanggal, distributor, outlet, `total_items`, `total_price`). Filter: rentang tanggal & outlet. Pagination. FAB "Buat Laporan".
- **Form Buat/Edit** (multi-step atau single scroll):
  1. Header: `date`, `distributor` (dari `/me/distributor`), `account_type` (GT/MT), `channel` (Direct/Indirect), `province` → `city` (cascading dari `/provinces` & `/provinces/{id}/cities`), `outlet` (dari `/me/outlets`).
  2. **Items dinamis** (tambah/hapus baris): `brand` → `product` (cascading dari `/brands` & `/brands/{id}/products`, tampilkan HET), `quantity`, `unit_price` (input dengan format ribuan; kirim apa adanya, server membersihkan titik).
  3. Tampilkan estimasi subtotal per item & total keseluruhan.
  - Submit `POST /reports` (atau `PUT /reports/{group_id}` saat edit).
- **Detail** (`GET /reports/{group_id}`): tampilkan header + tabel item dengan `het`, `unit_price`, `discount`, `margin_formatted`, `total_price`, dan grand total. Aksi Edit & Hapus (`DELETE`, dengan konfirmasi).

### 4.7 Profil
- Tampilkan data dari `GET /profile` (foto, nama, email, role, distributor, rbs, dan `profile`: nik, phone, address, dll).
- Edit profil (`PUT /profile`: name, email, phone, address).
- Ganti password (`PUT /profile/password`: current_password, password + password_confirmation).
- Tombol **Logout** (`POST /auth/logout`, hapus token, ke Login).

### 4.8 Notifikasi
- List dari `GET /notifications` (judul/isi dari `data`, waktu relatif, indikator unread via `read_at`).
- Tombol "Tandai semua dibaca" → `POST /notifications/mark-as-read`.

## 5. Desain Visual
- Material 3, mode terang (siapkan dukungan dark mode). Tentukan **seed color** profesional (mis. biru/teal korporat) dengan `ColorScheme.fromSeed`.
- Komponen reusable: `PrimaryButton` (dengan loading), `AppTextField`, `AppCard`, `EmptyState`, `LoadingShimmer`, `StatusBadge`, `AppSnackbar`.
- Format mata uang Rupiah (`intl`, locale `id_ID`), format tanggal Indonesia.
- Setiap layar tangani 3 state: **loading**, **empty/error** (dengan tombol retry), **success**.
- Pull-to-refresh pada semua list. Skeleton/shimmer saat loading.

## 6. Yang Harus Kamu Hasilkan
1. Struktur folder lengkap.
2. `core/network` (Dio + interceptor + `ApiResponse<T>` + exception handling).
3. Model untuk: User, Distributor, Outlet, Province, City, Brand, Product, Attendance, AttendanceRequest, Report (group & detail item), Notification, DashboardSummary, AttendanceStatus.
4. Repository + provider/bloc per fitur.
5. Semua layar di atas dengan navigasi (go_router) & auth guard.
6. Widget reusable & theme terpusat.
7. `pubspec.yaml` dengan dependency yang dipakai.

Tulis kode bersih, ber-komentar seperlunya, konsisten, dan siap dijalankan. Mulai dengan struktur proyek & core, lalu lanjutkan fitur per fitur.

---

### Skema Data (referensi `fromJson`)

**User**
```json
{ "id": 1, "name": "Budi", "email": "budi@example.com", "role": "ba",
  "photo_url": "string|null", "distributor": { "id": 3, "name": "PT Distributor" },
  "rbs_name": "Andi",
  "profile": { "nik": "...", "gender": "...", "dob": "YYYY-MM-DD", "address": "...", "phone": "...", "employment_status": "...", "join_date": "YYYY-MM-DD" } }
```

**Attendance**
```json
{ "id": 10, "type": "check-in", "date": "2026-06-29", "time": "08:00:00",
  "status": "present", "late_minutes": 0, "latitude": "-6.20", "longitude": "106.81",
  "photo_url": "string|null", "outlet": { "id": 1, "name": "Toko Maju" },
  "created_at": "ISO8601" }
```

**AttendanceRequest**
```json
{ "id": 5, "type": "day-off", "date": "2026-06-30", "time": "00:00:00",
  "reason": "...", "status": "pending", "admin_note": null,
  "photo_url": "string|null", "outlet": { "id": 1, "name": "Toko Maju" }, "created_at": "ISO8601" }
```

**AttendanceStatus** (`GET /attendance/status`)
```json
{ "is_working_day": true, "is_day_off": false, "next_type": "check-in",
  "can_submit": true, "block_reason": null,
  "attendance_window": { "start": "07:00", "end": "17:00" },
  "minimum_work_hours": 8, "outlets": [ { "id": 1, "name": "Toko Maju" } ] }
```

**ReportGroup** (item list `GET /reports`)
```json
{ "group_id": "TRX-XXXX", "date": "2026-06-29", "account_type": "GT", "channel": "Direct",
  "distributor": { "id": 3, "name": "PT Distributor" }, "outlet": { "id": 1, "name": "Toko Maju" },
  "total_items": 3, "total_price": 450000.0 }
```

**ReportDetail** (`GET /reports/{group_id}`)
```json
{ "group_id": "TRX-XXXX", "date": "2026-06-29", "account_type": "GT", "channel": "Direct",
  "distributor": { "id": 3, "name": "..." }, "province": { "id": 11, "name": "..." },
  "city": { "id": 101, "name": "..." }, "outlet": { "id": 1, "name": "..." },
  "items": [ { "id": 50, "brand": {"id":2,"name":"..."}, "product": {"id":9,"name":"..."},
    "quantity": 3, "het": 50000.0, "unit_price": 50000.0, "discount": 0.0, "total_price": 150000.0,
    "margin_type": "...", "margin_formatted": "...", "margin_amount_formatted": "..." } ],
  "total_price": 450000.0 }
```

**Body `POST /reports`**
```json
{ "date": "2026-06-29", "distributor_id": 3, "account_type": "GT", "channel": "Direct",
  "province_id": 11, "city_id": 101, "outlet_id": 1,
  "items": [ { "brand_id": 2, "product_id": 9, "quantity": 3, "unit_price": "50000" } ] }
```

**Body `POST /attendance`**
```json
{ "type": "check-in", "outlet_id": 1, "latitude": "-6.20", "longitude": "106.81", "photo": "<base64 JPEG>" }
```
