const path = require('path');
const bcrypt = require('bcrypt');
const cors = require('cors');
const express = require('express');
const session = require('express-session');
const FileStore = require('session-file-store')(session);
const {
  findByEmail,
  createUser,
  toPublicUser,
  normalizeEmail,
} = require('./users');

const app = express();
const PORT = Number(process.env.PORT) || 3000;
const HOST = process.env.HOST || '0.0.0.0';
const isProduction = process.env.NODE_ENV === 'production';

// Origin frontend yang diizinkan saat produksi (pisahkan dengan koma).
// Contoh: FRONTEND_ORIGINS=https://solevault.example.com,https://www.solevault.example.com
const allowedOrigins = String(process.env.FRONTEND_ORIGINS || '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);

// Diperlukan agar cookie `secure` tetap benar saat berjalan di belakang proxy.
app.set('trust proxy', 1);

// Log diagnosa login. Tidak pernah mencetak password (plaintext maupun hash).
function logAuth(event, details = {}) {
  if (isProduction) return;
  const info = { event, ...details };
  console.log('[auth]', JSON.stringify(info));
}

// Izinkan request dari dev server Flutter (port acak) dengan cookie sesi.
// Di produksi hanya origin yang terdaftar di FRONTEND_ORIGINS yang diizinkan.
app.use(
  cors({
    origin(origin, callback) {
      // Request tanpa Origin (curl, Postman, aplikasi native) selalu boleh.
      if (!origin) return callback(null, true);
      if (!isProduction) return callback(null, true);
      if (allowedOrigins.includes(origin)) return callback(null, true);
      return callback(new Error(`Origin ${origin} tidak diizinkan oleh CORS`));
    },
    credentials: true,
  })
);
app.use(express.json());

app.use(
  session({
    store: new FileStore({
      path: path.join(__dirname, 'data', 'sessions'),
      retries: 1,
      logFn: () => {},
    }),
    secret: process.env.SESSION_SECRET || 'solevault-dev-secret-ganti-di-produksi',
    resave: false,
    saveUninitialized: false,
    cookie: {
      httpOnly: true,
      // Frontend dan backend di domain berbeda butuh `none` + `secure`.
      sameSite: process.env.COOKIE_SAMESITE || (isProduction ? 'none' : 'lax'),
      secure:
        process.env.COOKIE_SECURE === 'true' ||
        (isProduction && process.env.COOKIE_SECURE !== 'false'),
      maxAge: 1000 * 60 * 60 * 24, // 1 hari
    },
  })
);

// Cek cepat apakah server hidup (dipakai untuk troubleshooting koneksi).
app.get('/api/health', (req, res) => {
  res.json({
    ok: true,
    service: 'solevault-server',
    port: PORT,
    time: new Date().toISOString(),
  });
});

// Cek status sesi saat ini (dipakai Flutter untuk memulihkan login setelah refresh).
app.get('/api/me', (req, res) => {
  res.json({ user: req.session.user || null });
});

// Verifikasi email + password dengan bcrypt, lalu simpan user di sesi.
app.post('/api/login', async (req, res) => {
  const { email, password } = req.body || {};
  const normalizedEmail = normalizeEmail(email);
  const passwordText = password === undefined || password === null ? '' : String(password);

  if (!normalizedEmail || !passwordText) {
    logAuth('login ditolak', { reason: 'email/password kosong', email: normalizedEmail });
    return res.status(400).json({
      success: false,
      message: 'Email dan password wajib diisi.',
    });
  }

  const user = findByEmail(normalizedEmail);
  if (!user) {
    logAuth('login gagal', {
      reason: 'email tidak terdaftar',
      email: normalizedEmail,
    });
    return res.status(401).json({
      success: false,
      message: 'Email atau password salah.',
    });
  }

  let passwordMatches = false;
  try {
    // Password tidak di-trim: spasi adalah bagian dari password.
    passwordMatches = await bcrypt.compare(passwordText, user.passwordHash);
  } catch (error) {
    // Hash tersimpan rusak/bukan bcrypt. Detail hanya masuk log server.
    console.error('[auth] gagal memverifikasi hash password:', {
      email: normalizedEmail,
      userId: user.id,
      error: error.message,
    });
    return res.status(500).json({
      success: false,
      message: 'Terjadi kesalahan pada data akun. Hubungi admin.',
    });
  }

  if (!passwordMatches) {
    logAuth('login gagal', {
      reason: 'password tidak cocok',
      email: normalizedEmail,
      userId: user.id,
    });
    return res.status(401).json({
      success: false,
      message: 'Email atau password salah.',
    });
  }

  req.session.user = toPublicUser(user);
  logAuth('login berhasil', { email: normalizedEmail, userId: user.id });
  res.json({
    success: true,
    message: 'Login berhasil. Selamat datang kembali!',
    user: req.session.user,
  });
});

// Daftar akun member baru: validasi input, hash password, lalu simpan di sesi.
app.post('/api/register', async (req, res) => {
  const { username, email, password, confirmPassword } = req.body || {};
  const normalizedEmail = normalizeEmail(email);
  const passwordText = String(password || '');

  if (!normalizedEmail || !passwordText) {
    return res.status(400).json({
      success: false,
      message: 'Email dan password wajib diisi.',
    });
  }

  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(normalizedEmail)) {
    return res.status(400).json({
      success: false,
      message: 'Format email tidak valid.',
    });
  }

  if (passwordText.length < 6) {
    return res.status(400).json({
      success: false,
      message: 'Password minimal 6 karakter.',
    });
  }

  if (confirmPassword !== undefined && passwordText !== String(confirmPassword)) {
    return res.status(400).json({
      success: false,
      message: 'Password dan konfirmasi password tidak sama.',
    });
  }

  if (findByEmail(normalizedEmail)) {
    logAuth('register ditolak', { reason: 'email sudah terdaftar', email: normalizedEmail });
    return res.status(409).json({
      success: false,
      message: 'Email sudah terdaftar. Silakan masuk.',
    });
  }

  let passwordHash;
  try {
    // Password di-hash tepat satu kali di sini; login membandingkannya
    // dengan bcrypt.compare (bukan hash ulang / perbandingan plaintext).
    passwordHash = await bcrypt.hash(passwordText, 10);
  } catch (error) {
    console.error('[auth] gagal meng-hash password saat register:', error.message);
    return res.status(500).json({
      success: false,
      message: 'Gagal membuat akun. Coba lagi.',
    });
  }

  const user = createUser({
    username,
    email: normalizedEmail,
    passwordHash,
  });

  if (!user) {
    logAuth('register ditolak', { reason: 'email sudah terdaftar', email: normalizedEmail });
    return res.status(409).json({
      success: false,
      message: 'Email sudah terdaftar. Silakan masuk.',
    });
  }

  logAuth('register berhasil', { email: normalizedEmail, userId: user.id });
  req.session.user = toPublicUser(user);
  res.status(201).json({
    success: true,
    message: 'Akun berhasil dibuat. Selamat datang di SoleVault!',
    user: req.session.user,
  });
});

// Hapus sesi user (tombol "Keluar" di navbar).
app.post('/api/logout', (req, res) => {
  req.session.destroy((err) => {
    if (err) {
      return res.status(500).json({
        success: false,
        message: 'Gagal keluar. Coba lagi.',
      });
    }
    res.clearCookie('connect.sid');
    res.json({ success: true, message: 'Anda telah keluar.' });
  });
});

// Endpoint tidak dikenal -> balasan JSON yang jelas (bukan halaman HTML 404).
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: `Endpoint ${req.method} ${req.originalUrl} tidak ditemukan.`,
  });
});

// Error handler terakhir (termasuk penolakan CORS di produksi).
// eslint-disable-next-line no-unused-vars
app.use((err, req, res, next) => {
  console.error('[server]', err.message || err);
  res.status(500).json({
    success: false,
    message: 'Terjadi kesalahan pada server. Coba lagi.',
  });
});

app.listen(PORT, HOST, () => {
  console.log(`SoleVault server berjalan di http://localhost:${PORT}`);
  console.log(`Health check: http://localhost:${PORT}/api/health`);
  if (isProduction) {
    console.log(
      `CORS origin produksi: ${allowedOrigins.length ? allowedOrigins.join(', ') : '(semua ditolak kecuali tanpa Origin)'}`
    );
  }
  console.log('Akun demo: demo@solevault.id / password123');
});
