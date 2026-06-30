# Bug Backend — Validasi Check-out Salah Hitung (Zona Waktu)

**Tanggal:** 2026-06-30
**Prioritas:** Tinggi — BA tidak bisa check-out (terblokir keliru)
**Endpoint terdampak:** `GET /api/v1/attendance/status`, `POST /api/v1/attendance` (type=check-out)
**Modul:** Absensi (`AttendanceController`), scheduler/logika perhitungan jam kerja

---

## 1. Ringkasan

BA check-in **07:58** (terlihat benar di `GET /attendance` / Riwayat). Saat hendak check-out,
server menyatakan belum boleh dengan **sisa waktu yang mustahil**, sehingga check-out
selalu ditolak. Aplikasi Flutter tidak bisa menimpa validasi server, jadi perbaikan
**wajib di backend**.

## 2. Bukti (data nyata dari device)

Waktu uji: **30 Jun 2026, sekarang ≈ 14:45 WIB**. Minimum kerja = **8 jam**.

Response `GET /attendance/status` (mentah):
```json
{
  "is_working_day": true,
  "is_day_off": false,
  "next_type": "check-out",
  "can_submit": false,
  "block_reason": "Belum mencapai minimal 8 jam kerja. Sisa waktu: 14 jam 41 menit.",
  "attendance_window": { "start": "06:00", "end": "23:59" },
  "minimum_work_hours": 8,
  "outlets": [ ... ]
}
```

Riwayat (`GET /attendance`) untuk hari yang sama:
```
Check-in  30 Jun 2026 · 07:58  (Present)
```

**Yang seharusnya:** check-in 07:58 + 8 jam → check-out tersedia **15:58**.
Pada pukul 14:45, sisa waktu seharusnya **± 1 jam 13 menit**.
**Yang dikirim server:** sisa **14 jam 41 menit** → salah ± **13 jam**.

## 3. Analisis akar masalah

### a. Mismatch zona waktu (UTC vs WIB) — paling mungkin
Angka **14 jam 41 menit** konsisten bila server menghitung:
```
sisa = (check_in + 8 jam) - now()
```
dengan **`now()` dalam UTC** (≈ 07:24) sementara `check_in` diperlakukan sebagai WIB.
Selisihnya ≈ **7 jam** = offset `Asia/Jakarta (UTC+7)`. Pola klasik bug zona waktu.

### b. Inkonsistensi record check-in
- `GET /attendance` (Riwayat) menampilkan check-in **07:58**.
- Perhitungan di `GET /attendance/status` seakan memakai jam **lain** (≈14:05).

Indikasi server **memilih record check-in yang salah** (mis. "terbaru" alih-alih
"pertama hari ini") atau ada **check-in ganda** untuk tanggal yang sama.

### c. `GET /attendance/status` ≠ validasi `POST /attendance`
Nilai/aturan yang dilaporkan status berbeda dengan yang dipakai saat submit check-out,
sehingga UI dan penolakan server tidak sinkron.

## 4. Perbaikan yang disarankan

1. **Samakan zona waktu.** Bandingkan `now()` dan `check_in` di **Asia/Jakarta** yang sama:
   - Set `config/app.php` → `'timezone' => 'Asia/Jakarta'`, atau
   - Gunakan `Carbon::now('Asia/Jakarta')` dan `->setTimezone('Asia/Jakarta')` pada kolom waktu sebelum dibandingkan.
   - Pastikan kolom disimpan & dibaca konsisten (hindari campur `UTC` ↔ `WIB`).

2. **Pilih record check-in yang benar.** Gunakan **check-in pertama hari ini** untuk
   menghitung durasi kerja. Tambahkan guard agar **tidak ada check-in ganda** per hari
   (kontrak: duplikat ditolak) dan bersihkan record nyasar bila ada.

3. **Satukan logika.** `GET /attendance/status` dan validasi `POST /attendance`
   (aturan "minimum jam kerja") harus memakai **fungsi/perhitungan yang sama**.

4. **(Opsional) Kirim field terstruktur.** Sertakan `remaining_minutes` (angka) dan
   `checkout_available_at` (`HH:MM`) di `GET /attendance/status` sesuai kontrak — saat ini
   keduanya tidak dikirim, sehingga klien terpaksa menghitung sendiri.

## 5. Cara verifikasi setelah perbaikan

Dengan check-in 07:58, minimum 8 jam, dan waktu uji 14:45 WIB:

| Field | Nilai benar |
| ----- | ----------- |
| `checkout_available_at` / "Check-out Tersedia" | **15:58** |
| sisa waktu | **± 1 jam 13 menit** (bukan 14 jam) |
| `can_submit` (pada/lewat 15:58) | **true** |
| `POST /attendance` check-out (pada/lewat 15:58) | **berhasil (201)**, bukan 422 |

Uji juga lintas jam (pagi/siang/sore) untuk memastikan offset 7 jam tidak muncul lagi.

---

> Catatan: Sisi aplikasi sudah disesuaikan agar menjangkar ke jam check-in resmi dari
> Riwayat (menampilkan 15:58 dengan benar). Namun **check-out aktual tetap gagal** sampai
> validasi server di atas diperbaiki.
