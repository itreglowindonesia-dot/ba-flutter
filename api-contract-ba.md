# API Contract — Role BA (Brand Ambassador)

> Kontrak API untuk konsumsi **mobile app Flutter** oleh user dengan `role = ba`.
> Backend: Laravel + **Laravel Sanctum** (token-based auth).
> Status dokumen: **Draft v1** — acuan implementasi.

---

## 1. Konvensi Umum

### Base URL

```text
https://dev.sinergigroup.co.id/api/v1
```

### Header Wajib

```http
Authorization: Bearer {token}
Accept: application/json
Content-Type: application/json
```

> Endpoint yang meng-upload **file** (foto pengajuan absensi) memakai `Content-Type: multipart/form-data`.

### Catatan Keamanan Koneksi (HTTPS)

API disajikan via **`https://`**, sehingga seluruh trafik (password, Bearer token, foto, lokasi) **terenkripsi TLS**. Tidak diperlukan konfigurasi cleartext di aplikasi Flutter — Android & iOS menerima HTTPS secara default.

**Sisi server (wajib agar HTTPS aktif):**

1. Pasang sertifikat TLS untuk `dev.sinergigroup.co.id` — disarankan **Let's Encrypt** via Certbot:
   - Nginx: `sudo certbot --nginx -d dev.sinergigroup.co.id`
   - Apache: `sudo certbot --apache -d dev.sinergigroup.co.id`
   - Certbot otomatis menambahkan redirect `http → https` & auto-renew.
2. Set environment produksi di `.env` server (lihat blok di bawah).
3. Jalankan `php artisan config:cache` setelah mengubah `.env`.

```env
APP_ENV=production
APP_URL=https://dev.sinergigroup.co.id
SESSION_SECURE_COOKIE=true
```

**Sisi Laravel (sudah disiapkan di `AppServiceProvider`):**

- `URL::forceScheme('https')` aktif saat `APP_ENV=production` **atau** `APP_URL` berawalan `https://` — memastikan semua URL yang di-generate (mis. `photo_url`) memakai skema `https`.
- `Request::setTrustedProxies(...)` membaca header `X-Forwarded-Proto`, agar deteksi HTTPS tetap benar saat berada di belakang reverse proxy / load balancer.

> Bila masih dalam tahap dev tanpa TLS dan terpaksa memakai `http://`, baru perlu mengaktifkan cleartext: Android `android:usesCleartextTraffic="true"`, iOS `NSAppTransportSecurity` exception. Untuk produksi, **tetap gunakan HTTPS**.

### Timezone

Semua logika tanggal/jam absensi memakai **`Asia/Jakarta` (WIB)**.

### Format Response

#### Sukses (objek tunggal)

```json
{ "success": true, "message": "...", "data": { } }
```

#### Sukses (list paginated)

```json
{
  "success": true,
  "data": [],
  "meta": { "current_page": 1, "last_page": 5, "per_page": 10, "total": 48 }
}
```

#### Error validasi (422)

```json
{ "success": false, "message": "Validasi gagal", "errors": { "field": ["pesan error"] } }
```

#### Error umum

```json
{ "success": false, "message": "Pesan error" }
```

### HTTP Status Code

| Code | Makna |
| ------ | ------- |
| 200 | OK |
| 201 | Created |
| 401 | Belum login / token tidak valid |
| 403 | Bukan role BA / akun nonaktif / bukan data miliknya |
| 404 | Data tidak ditemukan |
| 422 | Validasi gagal |
| 500 | Error server |

### Aturan Akses

- Semua endpoint (kecuali `/auth/login`) butuh middleware `auth:sanctum`.
- Grup route BA diproteksi `role:ba` + `CheckActive` (akun `is_active = true`).
- BA hanya bisa mengakses **data miliknya sendiri** (`user_id = auth id`).

---

## 2. Modul Autentikasi

| Method | Endpoint | Keterangan |
| -------- | ---------- | ------------ |
| POST | `/auth/login` | Login, mengembalikan token |
| POST | `/auth/logout` | Revoke token aktif |
| GET | `/auth/me` | Data user yang sedang login |

### POST `/auth/login`

#### Request

```json
{ "email": "ba@mail.com", "password": "secret", "device_name": "flutter-android" }
```

#### Response 200

```json
{
  "success": true,
  "message": "Login berhasil",
  "data": {
    "token": "12|abcdef123456...",
    "user": {
      "id": 5,
      "name": "Budi Santoso",
      "email": "ba@mail.com",
      "role": "ba",
      "photo_url": "https://dev.sinergigroup.co.id/storage/users/5.jpg",
      "distributor": { "id": 2, "name": "PT Maju Jaya" }
    }
  }
}
```

#### Error

- `422` kredensial kosong/format salah.
- `401` email/password salah.
- `403` akun nonaktif (`is_active = false`) atau `role != ba`.

### POST `/auth/logout`

**Response 200** — `{ "success": true, "message": "Logout berhasil" }`

### GET `/auth/me`

Sama dengan objek `user` pada response login (tanpa token).

---

## 3. Modul Dashboard

| Method | Endpoint | Keterangan |
| -------- | ---------- | ------------ |
| GET | `/dashboard` | Ringkasan total keseluruhan + status absen hari ini |

### GET `/dashboard`

#### Response 200

```json
{
  "success": true,
  "data": {
    "total_reports_month": 12,
    "total_sell_out_month": 4500000,
    "attendance": {
      "has_checked_in_today": true,
      "has_checked_out_today": false,
      "is_day_off_today": false
    },
    "alerts": {
      "incomplete_attendance": { "date": "2026-06-17", "time": "07:45:00" },
      "missing_attendance_yesterday": false
    },
    "rbs_name": "Andi (RBS)",
    "recent_reports": [
      { "group_id": "TRX-ABC123", "date": "2026-06-18", "outlet": "Indomaret A", "total_price": 250000 }
    ]
  }
}
```

> Sumber data: `DashboardController@index` — total keseluruhan (seluruh tanggal), difilter `user_id` BA.
> Catatan: field masih bernama `total_reports_month` / `total_sell_out_month` demi kompatibilitas, namun kini berisi total keseluruhan (bukan hanya bulan berjalan).

#### Peringatan Absensi (`alerts`)

Untuk menampilkan banner peringatan di Flutter, seperti di web:

| Field | Tipe | Makna & UI yang disarankan |
| ------- | ------ | ---------------------------- |
| `incomplete_attendance` | objek `{ date, time }` \| `null` | BA pernah **check-in tapi belum check-out** di hari sebelumnya. Tampilkan banner kuning "Absensi Belum Lengkap" + tombol *Ajukan Koreksi Check-out* (arahkan ke pengajuan `type=check-out`, prefill `date`). `null` jika tidak ada. |
| `missing_attendance_yesterday` | boolean | `true` jika BA **tidak absen sama sekali** pada hari kerja kemarin (bukan day-off). Tampilkan banner merah "Tidak Ada Data Absensi!" + tombol *Ajukan Lupa Absen* (pengajuan untuk tanggal kemarin). |

> Logika sudah memperhitungkan hari kerja (`working_days`) dan day-off yang disetujui — `missing_attendance_yesterday` otomatis `false` jika kemarin libur/day-off.

---

## 4. Modul Absensi (Attendance)

| Method | Endpoint | Keterangan |
| -------- | ---------- | ------------ |
| GET | `/attendance/status` | Kondisi absen hari ini (untuk menentukan state tombol di Flutter) |
| POST | `/attendance` | Submit check-in / check-out |
| GET | `/attendance` | Riwayat absen (paginated) |
| GET | `/attendance/{id}` | Detail satu absen |

### GET `/attendance/status`

Mereplikasi logika `AttendanceController@create` agar Flutter tahu kondisi sebelum submit.

#### Response 200

```json
{
  "success": true,
  "data": {
    "is_working_day": true,
    "is_day_off": false,
    "next_type": "check-out",
    "can_submit": false,
    "block_reason": "Belum mencapai minimal 8 jam kerja. Sisa waktu: 2 jam 15 menit.",
    "attendance_window": { "start": "07:00", "end": "17:00" },
    "minimum_work_hours": 8,
    "remaining_minutes": 135,
    "checkout_available_at": "17:00",
    "outlets": [ { "id": 1, "name": "Indomaret A" }, { "id": 2, "name": "Alfamart B" } ]
  }
}
```

- `next_type`: `check-in` | `check-out` | `null` (sudah selesai hari ini).
- `can_submit`: `false` jika bukan hari kerja, di luar jam, day-off, atau belum cukup jam kerja (untuk check-out).
- `remaining_minutes`: sisa menit sebelum check-out diizinkan (angka, `0` jika sudah boleh / tidak relevan). Pakai untuk countdown di UI.
- `checkout_available_at`: jam (`HH:MM`) saat check-out mulai diizinkan = jam check-in + `minimum_work_hours`. `null` jika belum check-in.

### POST `/attendance`

#### Request

```json
{
  "type": "check-in",
  "outlet_id": 1,
  "latitude": -6.200000,
  "longitude": 106.800000,
  "photo": "data:image/jpeg;base64,/9j/4AAQSkZJRg..."
}
```

#### Aturan validasi (wajib dipertahankan dari web)

| Aturan | Detail |
| -------- | -------- |
| `type` | required, in: `check-in,check-out` |
| `outlet_id` | required saat `check-in`; nullable saat `check-out` |
| `latitude`, `longitude` | required |
| `photo` | required (base64 JPEG) |
| Hari kerja | ditolak jika hari ini bukan working day |
| Jendela jam | ditolak jika di luar `attendance_start_time`–`attendance_end_time` |
| Day-off | ditolak jika ada day-off approved hari ini |
| Min jam kerja | check-out ditolak jika durasi < `minimum_work_hours` |
| Duplikat | ditolak jika check-in/check-out sudah ada hari ini |

#### Response 201

```json
{ "success": true, "message": "Check-in berhasil tercatat." }
```

**Response 422** untuk pelanggaran aturan di atas (kembalikan `message` yang sama seperti versi web agar UX konsisten).

### GET `/attendance`

**Query:** `from_date`, `to_date` (opsional, format `YYYY-MM-DD`), `page`.
**Response 200** (paginated, terbaru dulu)

```json
{
  "success": true,
  "data": [
    {
      "id": 88,
      "type": "check-in",
      "date": "2026-06-18",
      "time": "07:45:00",
      "status": "present",
      "outlet": { "id": 1, "name": "Indomaret A" },
      "latitude": -6.2,
      "longitude": 106.8,
      "photo_url": "https://dev.sinergigroup.co.id/storage/attendance/5_171...jpg"
    }
  ],
  "meta": { "current_page": 1, "last_page": 3, "per_page": 10, "total": 25 }
}
```

### GET `/attendance/{id}`

Detail satu record. `403` jika bukan milik BA tersebut.

#### Response 200

```json
{
  "success": true,
  "data": {
    "id": 88,
    "type": "check-in",
    "date": "2026-06-18",
    "time": "07:45:00",
    "status": "present",
    "late_minutes": 0,
    "latitude": -6.2,
    "longitude": 106.8,
    "photo_url": "https://dev.sinergigroup.co.id/storage/attendance/5_171...jpg",
    "outlet": { "id": 1, "name": "Indomaret A" },
    "created_at": "2026-06-18T07:45:00+07:00"
  }
}
```

> `photo_url` selalu **URL absolut** (skema `https` di produksi) — bisa langsung dipakai di `Image.network()` Flutter. Bernilai `null` jika record tidak punya foto.

---

## 5. Modul Pengajuan Absensi (Attendance Request)

| Method | Endpoint | Keterangan |
| -------- | ---------- | ------------ |
| GET | `/attendance-requests` | Riwayat pengajuan (paginated) |
| POST | `/attendance-requests` | Buat pengajuan baru |

### POST `/attendance-requests`  *(multipart/form-data)*

#### Field

| Field | Aturan |
| ------- | -------- |
| `type` | required, in: `check-in,check-out,day-off` |
| `reason` | required, string, min 10 karakter |
| `date` | required; untuk check-in/out: `before_or_equal:today` |
| `time` | required jika `type != day-off` |
| `outlet_id` | required jika `type != day-off` |
| `photo` | file image, max 2048 KB; required jika `type` check-in/check-out |
| Anti-duplikat | ditolak jika sudah ada pengajuan dengan **`type` + `date`** yang sama berstatus `pending` atau `approved` (status `rejected` boleh diajukan ulang) |

#### Response 201

```json
{ "success": true, "message": "Pengajuan berhasil dikirim. Mohon tunggu persetujuan admin." }
```

#### Response 422 (pengajuan ganda)

```json
{
  "success": false,
  "message": "Validasi gagal.",
  "errors": {
    "date": ["Anda sudah memiliki pengajuan untuk tipe dan tanggal tersebut (masih diproses atau sudah disetujui)."]
  }
}
```

> Aturan anti-duplikat berlaku **per tipe**: sudah mengajukan `check-in` untuk suatu tanggal tidak menghalangi pengajuan `check-out` di tanggal yang sama.
>
> Status awal `pending`; notifikasi otomatis dikirim ke user role **`admin` & `pic agency`**. Approval dilakukan dari sisi admin (di luar scope API BA).

### GET `/attendance-requests`

**Response 200** (paginated)

```json
{
  "success": true,
  "data": [
    {
      "id": 12,
      "type": "day-off",
      "date": "2026-06-20",
      "time": "00:00:00",
      "reason": "Acara keluarga",
      "status": "pending",
      "admin_note": null,
      "outlet": null,
      "photo_url": null,
      "created_at": "2026-06-18T10:00:00+07:00"
    }
  ],
  "meta": { "current_page": 1, "last_page": 1, "per_page": 10, "total": 3 }
}
```

---

## 6. Modul Laporan Penjualan (Reports)

> **Identifier endpoint = `group_id`** (satu transaksi = satu `group_id` berisi banyak item produk).

| Method | Endpoint | Keterangan |
| -------- | ---------- | ------------ |
| GET | `/reports` | List laporan milik BA, dikelompokkan per `group_id` (paginated) |
| GET | `/reports/{group_id}` | Detail satu transaksi (semua item) |
| POST | `/reports` | Buat laporan multi-item |
| PUT | `/reports/{group_id}` | Update laporan |
| DELETE | `/reports/{group_id}` | Hapus satu transaksi (seluruh item dalam grup) |

### GET `/reports`

**Query:** `start_date`, `end_date`, `outlet_id`, `page`.
**Response 200** (1 entri = 1 grup transaksi)

```json
{
  "success": true,
  "data": [
    {
      "group_id": "TRX-ABC123",
      "date": "2026-06-18",
      "outlet": { "id": 1, "name": "Indomaret A" },
      "distributor": { "id": 2, "name": "PT Maju Jaya" },
      "account_type": "GT",
      "channel": "Direct",
      "total_items": 3,
      "total_price": 360000
    }
  ],
  "meta": { "current_page": 1, "last_page": 4, "per_page": 10, "total": 35 }
}
```

### GET `/reports/{group_id}`

#### Response 200

```json
{
  "success": true,
  "data": {
    "group_id": "TRX-ABC123",
    "date": "2026-06-18",
    "account_type": "GT",
    "channel": "Direct",
    "distributor": { "id": 2, "name": "PT Maju Jaya" },
    "province": { "id": 11, "name": "DKI Jakarta" },
    "city": { "id": 101, "name": "Jakarta Selatan" },
    "outlet": { "id": 1, "name": "Indomaret A" },
    "items": [
      {
        "id": 501,
        "brand": { "id": 3, "name": "Brand X" },
        "product": { "id": 9, "name": "Produk A" },
        "quantity": 5,
        "het": 10000,
        "unit_price": 12000,
        "discount": 20.0,
        "total_price": 60000,
        "margin_type": "Markup",
        "margin_formatted": "+20.0%",
        "margin_amount_formatted": "Rp 2.000"
      }
    ],
    "total_price": 360000
  }
}
```

### POST `/reports`

#### Request

```json
{
  "date": "2026-06-18",
  "distributor_id": 2,
  "account_type": "GT",
  "channel": "Direct",
  "province_id": 11,
  "city_id": 101,
  "outlet_id": 1,
  "items": [
    { "brand_id": 3, "product_id": 9, "quantity": 5, "unit_price": "12000" }
  ]
}
```

#### Aturan validasi

| Field | Aturan |
| ------- | -------- |
| `date` | required, date |
| `distributor_id` | required, exists |
| `account_type` | required, in: `GT,MT` |
| `channel` | required, in: `Direct,Indirect` |
| `province_id`, `city_id`, `outlet_id` | required, exists |
| `items` | required, array, min 1 |
| `items.*.brand_id` / `product_id` | required, exists |
| `items.*.quantity` | required, integer, min 1 |
| `items.*.unit_price` | required (string; titik ribuan akan dibersihkan server) |

#### Diproses otomatis oleh server

- `group_id` di-generate (`TRX-{uniqid}`).
- `het` diambil dari produk.
- `discount` = `((unit_price - het) / het) * 100`.
- `total_price` = `unit_price * quantity`.

#### Response 201

```json
{ "success": true, "message": "1 Item produk berhasil dikirimkan.", "data": { "group_id": "TRX-ABC123" } }
```

### PUT `/reports/{group_id}`

Body sama dengan POST. Server menghapus item lama dalam grup lalu membuat ulang. `403` jika bukan milik BA.

### DELETE `/reports/{group_id}`

Menghapus seluruh item dalam grup. `403` jika bukan milik BA.

```json
{ "success": true, "message": "Laporan transaksi berhasil dihapus." }
```

---

## 7. Modul Data Referensi (Dropdown Form)

| Method | Endpoint | Keterangan |
| -------- | ---------- | ------------ |
| GET | `/me/outlets` | Outlet yang di-assign ke BA |
| GET | `/me/distributor` | Distributor BA |
| GET | `/provinces` | Semua provinsi |
| GET | `/provinces/{id}/cities` | Kota berdasarkan provinsi |
| GET | `/brands` | Semua brand |
| GET | `/brands/{id}/products` | Produk per brand (menyertakan `het`) |

### Contoh GET `/brands/{id}/products`

```json
{
  "success": true,
  "data": [
    { "id": 9, "name": "Produk A", "het": 10000 },
    { "id": 10, "name": "Produk B", "het": 15000 }
  ]
}
```

---

## 8. Modul Profil & Notifikasi

| Method | Endpoint | Keterangan |
| -------- | ---------- | ------------ |
| GET | `/profile` | Detail profil + EmployeeProfile |
| PUT | `/profile` | Update data profil |
| PUT | `/profile/password` | Ganti password |
| GET | `/notifications` | List notifikasi |
| POST | `/notifications/mark-as-read` | Tandai semua sudah dibaca |

### GET `/profile`

#### Response 200

```json
{
  "success": true,
  "data": {
    "id": 5,
    "name": "Budi Santoso",
    "email": "ba@mail.com",
    "role": "ba",
    "photo_url": "https://dev.sinergigroup.co.id/storage/users/5.jpg",
    "distributor": { "id": 2, "name": "PT Maju Jaya" },
    "rbs_name": "Andi (RBS)",
    "kam_name": "Citra (KAM)",
    "profile": {
      "nik": "3201xxxxxxxxxxx",
      "gender": "L",
      "dob": "1995-04-12",
      "address": "Jl. Merdeka No. 1",
      "phone": "081234567890",
      "employment_status": "Kontrak",
      "join_date": "2024-01-15"
    }
  }
}
```

- `rbs_name`: nama RBS atasan BA (`null` jika belum di-assign).
- `kam_name`: nama KAM (Key Account Manager) atasan BA (`null` jika belum di-assign).

### PUT `/profile`

#### Request

```json
{ "name": "Budi Santoso", "email": "ba@mail.com", "phone": "081234567890", "address": "Jl. Merdeka No. 1" }
```

**Response 200** — objek `user` yang sama seperti `GET /profile` (termasuk `rbs_name` & `kam_name`), dengan `message: "Profil berhasil diperbarui."`

### PUT `/profile/password`

```json
{ "current_password": "lama", "password": "baru123", "password_confirmation": "baru123" }
```

### GET `/notifications`

Paginated (15/halaman, terbaru dulu). `type` = nama kelas notifikasi (`class_basename`); `data` = payload bebas per tipe; `read_at` `null` jika belum dibaca.

```json
{
  "success": true,
  "data": [
    {
      "id": "uuid-notif",
      "type": "AttendanceRequestProcessed",
      "data": { "message": "Pengajuan day-off Anda disetujui." },
      "read_at": null,
      "created_at": "2026-06-18T09:00:00+07:00"
    }
  ],
  "meta": { "current_page": 1, "last_page": 1, "per_page": 15, "total": 3 }
}
```

#### Tipe notifikasi & isi `data`

| `type` | Kapan dikirim | Field `data` |
| -------- | --------------- | -------------- |
| `AttendanceRequestProcessed` | Pengajuan absensi BA disetujui/ditolak admin | `message` |
| `MissedAttendanceNotification` | **Otomatis tiap hari 00:00** — BA lupa check-out atau tidak absen (Alpha) di hari kerja sebelumnya | `request_id`, `type` (`check-in`\|`check-out`), `date` (tanggal pelanggaran), `reason` (`Alpha`\|`Tidak Check-out`), `message`, `url` |

> **`MissedAttendanceNotification`** dibuat oleh scheduler `app:check-missed-attendance`. Saat terkirim, sistem **otomatis membuat `AttendanceRequest` berstatus `pending`** untuk tanggal tersebut (`request_id` menunjuk ke pengajuan itu) — BA tidak perlu mengajukan manual.
>
> Contoh `data`:
>
> ```json
> {
>   "request_id": 45,
>   "type": "check-out",
>   "date": "2026-06-29",
>   "reason": "Tidak Check-out",
>   "message": "Sistem mendeteksi Anda lupa melakukan Check-out pada 29 Jun 2026.",
>   "url": "https://dev.sinergigroup.co.id/attendance-requests"
> }
> ```
>
> Catatan Flutter: abaikan `url` (route web) — pakai `type`/`date`/`request_id` untuk navigasi internal. Karena pengajuan koreksi sudah dibuat otomatis, jika ada `incomplete_attendance` di `/dashboard` untuk tanggal yang sama, tampilkan status "sedang diproses" alih-alih tombol *Ajukan Koreksi*.

---

## 9. Checklist Implementasi Backend

1. **Install Sanctum**
   - `composer require laravel/sanctum`, publish config & migrate.
   - Tambah trait `HasApiTokens` di `App\Models\User`.
2. **Routing API**
   - Buat `routes/api.php` dan daftarkan di `bootstrap/app.php` (parameter `api:` pada `withRouting`).
   - Tambah prefix `v1`.
3. **Middleware**
   - Grup BA: `auth:sanctum` + `role:ba` + `CheckActive`.
   - Pastikan `RoleMiddleware` & `CheckActive` kompatibel dengan request JSON (return JSON, bukan redirect).
4. **Exception Handling JSON**
   - Override agar `ValidationException`, `AuthenticationException`, `AuthorizationException`, `ModelNotFoundException` mengembalikan envelope JSON standar (bukan halaman web/redirect).
5. **API Resources**
   - `UserResource`, `DashboardResource`, `AttendanceResource`, `AttendanceRequestResource`, `ReportResource`, `ReportGroupResource`, dll.
   - Selalu sertakan `photo_url` absolut via `Storage::disk('public')->url(...)`.
   - **Wajib di server:** jalankan `php artisan storage:link` agar `public/storage` → `storage/app/public` aktif. Tanpa symlink ini, `photo_url` akan mengembalikan 404 dan foto tidak muncul di Flutter.
   - Pastikan `APP_URL` di `.env` server = `https://dev.sinergigroup.co.id` (bukan `localhost`), karena `photo_url` dibangun dari `APP_URL`.
6. **Form Request**
   - Reuse aturan validasi dari controller web (`StoreReportRequest`, `StoreAttendanceRequest`, dll.).
7. **Controller API terpisah**
   - `App\Http\Controllers\Api\V1\...` agar tidak mencampur logika web (yang return view) dengan API (yang return JSON).
8. **Konsistensi bisnis**
   - Pertahankan seluruh aturan absensi (hari kerja, jendela jam, min jam kerja, day-off, anti-duplikat) di sisi server — jangan hanya andalkan validasi Flutter.

---

## 10. Ringkasan Endpoint

```text
POST   /auth/login
POST   /auth/logout
GET    /auth/me

GET    /dashboard

GET    /attendance/status
POST   /attendance
GET    /attendance
GET    /attendance/{id}

GET    /attendance-requests
POST   /attendance-requests

GET    /reports
GET    /reports/{group_id}
POST   /reports
PUT    /reports/{group_id}
DELETE /reports/{group_id}

GET    /me/outlets
GET    /me/distributor
GET    /provinces
GET    /provinces/{id}/cities
GET    /brands
GET    /brands/{id}/products

GET    /profile
PUT    /profile
PUT    /profile/password
GET    /notifications
POST   /notifications/mark-as-read
```
