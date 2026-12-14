# SoleVault

Website sepatu SoleVault: aplikasi Flutter (web) dengan backend Node.js/Express
untuk autentikasi member.

## Prasyarat

- Flutter SDK (Dart 3.14+)
- Node.js 18+ dan npm

## Menjalankan backend

```bash
cd server
npm install
npm start        # atau: npm run dev (auto-restart saat file berubah)
```

Server berjalan di `http://localhost:3000` secara default. Cek cepat:

```bash
curl http://localhost:3000/api/health
```

Ganti port bila perlu:

```bash
# PowerShell
$env:PORT=4000; npm start

# bash / cmd
PORT=4000 npm start
```

Endpoint yang tersedia:

| Method | Path            | Fungsi                                                    |
| ------ | --------------- | --------------------------------------------------------- |
| GET    | `/api/health`   | Cek server hidup (untuk troubleshooting koneksi)          |
| GET    | `/api/me`       | Cek sesi user yang sedang login                            |
| POST   | `/api/login`    | Verifikasi email + password (bcrypt), simpan sesi          |
| POST   | `/api/register` | Daftar akun member baru, hash password, lalu simpan sesi   |
| POST   | `/api/logout`   | Hapus sesi user                                           |

Konfigurasi backend lewat environment variable (lihat `server/.env.example`):

| Variable          | Default                             | Keterangan                                                              |
| ----------------- | ----------------------------------- | ----------------------------------------------------------------------- |
| `PORT`            | `3000`                              | Port backend                                                            |
| `HOST`            | `0.0.0.0`                           | Interface yang didengarkan                                              |
| `NODE_ENV`        | `development`                       | Set `production` saat deploy                                            |
| `SESSION_SECRET`  | secret development                  | Wajib diganti di produksi                                              |
| `FRONTEND_ORIGINS`| kosong                              | Origin frontend yang diizinkan CORS saat produksi, pisahkan dengan koma |
| `COOKIE_SAMESITE` | `lax` (dev) / `none` (production)    | Pakai `none` jika frontend & backend beda domain                         |
| `COOKIE_SECURE`   | `false` (dev) / `true` (production)  | Wajib `true` saat HTTPS                                                  |

Untuk memuat file `.env` (Node 20.6+):

```bash
cp .env.example .env
node --env-file=.env server.js
```

Data user disimpan di `server/data/users.json`, sehingga akun hasil register
tetap bisa dipakai login setelah server di-restart.

Jika backend tidak berjalan (atau endpoint register belum tersedia), aplikasi
Flutter otomatis menyimpan akun baru di `localStorage` browser. Akun tersebut
bisa langsung dipakai login di perangkat/browser yang sama.

Akun demo:

- `demo@solevault.id` / `password123`
- `admin@solevault.id` / `admin12345`

Sesi disimpan oleh `express-session` (file store di `server/data/sessions`)
dan dikirim lewat cookie `connect.sid`.

## Menjalankan frontend

```bash
flutter pub get
flutter run -d chrome
```

Alamat backend ditentukan oleh `lib/services/api_config.dart` dengan urutan:

1. `API_BASE_URL` dari `--dart-define` (paling prioritas).
2. Saat di web: origin halaman jika backend satu origin (port 3000 atau HTTPS
   di belakang reverse proxy).
3. Fallback dinamis: host halaman + port `3000`, jadi tetap benar walau dev
   server Flutter berjalan di port acak.
4. Di luar web: `http://localhost:3000`.

Override alamat backend saat build/run:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000
```

Contoh jika backend dijalankan di port lain:

```bash
# terminal 1
cd server
$env:PORT=4000; npm start

# terminal 2 (dari root proyek)
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:4000
```

## Troubleshooting login

Muncul pesan **"Tidak dapat terhubung ke server..."**:

1. Pastikan backend hidup: buka `http://localhost:3000/api/health`.
2. Pastikan port frontend dan backend sama dengan konfigurasi
   (`API_BASE_URL` / `PORT`).
3. Jika halaman frontend dibuka lewat HTTPS, browser memblokir request HTTP
   (mixed content). Jalankan backend lewat HTTPS atau buka frontend lewat HTTP.
4. Saat mode development, dialog login menampilkan detail teknis singkat
   (URL yang dituju + status/pesan error) di bawah pesan error.
5. Cek log server (`[auth] ...`) dan console browser untuk detail tambahan.

## Fitur login

- Tombol **Masuk** di navbar (setelah Contact) dan di drawer mobile.
- Modal login bertema gelap + aksen emas `#F5B800` dengan input email/password,
  pesan error/sukses, dan tombol tutup.
- Setelah login, navbar menampilkan username dan tombol **Keluar**.
