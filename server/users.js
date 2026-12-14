const fs = require('fs');
const path = require('path');
const bcrypt = require('bcrypt');

const DATA_DIR = path.join(__dirname, 'data');
const USERS_FILE = path.join(DATA_DIR, 'users.json');
const BCRYPT_ROUNDS = 10;

// Akun demo resmi. Password di sini hanya dipakai untuk memastikan hash akun
// demo selalu cocok saat server dijalankan, bukan untuk disimpan ke disk.
const demoAccounts = [
  {
    id: 1,
    username: 'solesquad',
    email: 'demo@solevault.id',
    password: 'password123',
  },
  {
    id: 2,
    username: 'vaultkeeper',
    email: 'admin@solevault.id',
    password: 'admin12345',
  },
];

// Email selalu disimpan dan dibandingkan dalam bentuk ternormalisasi supaya
// "Demo@SoleVault.id " dan "demo@solevault.id" dianggap akun yang sama.
function normalizeEmail(email) {
  return String(email || '').trim().toLowerCase();
}

function buildSeedUsers() {
  return demoAccounts.map(({ password, ...account }) => ({
    ...account,
    passwordHash: bcrypt.hashSync(password, BCRYPT_ROUNDS),
  }));
}

// Validasi + normalisasi satu baris users.json. Baris tanpa email dibuang.
function normalizeStoredUser(user) {
  if (!user || typeof user !== 'object') return null;
  const email = normalizeEmail(user.email);
  if (!email) return null;

  const id = Number(user.id);
  return {
    id: Number.isFinite(id) && id > 0 ? id : 0,
    username: String(user.username || '').trim() || email.split('@')[0],
    email,
    // Hash yang hilang/rusak tetap disimpan agar datanya tidak hilang diam-diam;
    // login untuk akun seperti itu akan gagal dengan log yang jelas.
    passwordHash: typeof user.passwordHash === 'string' ? user.passwordHash : '',
  };
}

function loadUsers() {
  let parsed = [];
  try {
    const raw = fs.readFileSync(USERS_FILE, 'utf8');
    parsed = JSON.parse(raw);
    if (!Array.isArray(parsed)) {
      throw new Error('format users.json bukan array');
    }
  } catch (err) {
    if (err.code !== 'ENOENT') {
      console.error('Gagal membaca data user dari disk:', err.message);
    }
    return { users: buildSeedUsers(), changed: true };
  }

  // Normalisasi email, buang duplikat (entri terakhir dianggap paling baru),
  // dan lewati baris yang tidak punya email.
  const byEmail = new Map();
  for (const item of parsed) {
    const user = normalizeStoredUser(item);
    if (user) byEmail.set(user.email, user);
  }

  const users = [...byEmail.values()];
  if (users.length === 0) {
    return { users: buildSeedUsers(), changed: true };
  }

  // Tulis ulang file hanya jika isinya berubah (normalisasi/duplikat/field).
  return { users, changed: JSON.stringify(users) !== JSON.stringify(parsed) };
}

const loaded = loadUsers();
const users = loaded.users;

function persistUsers() {
  try {
    fs.mkdirSync(DATA_DIR, { recursive: true });
    fs.writeFileSync(USERS_FILE, JSON.stringify(users, null, 2));
  } catch (err) {
    console.error('Gagal menyimpan data user ke disk:', err);
  }
}

function findByEmail(email) {
  const normalized = normalizeEmail(email);
  if (!normalized) return null;
  return (
    users.find((user) => normalizeEmail(user.email) === normalized) || null
  );
}

// Bandingkan password dengan hash tersimpan tanpa pernah melempar error ke
// pemanggil (hash kosong/rusak dianggap tidak cocok).
function passwordMatches(password, passwordHash) {
  if (!passwordHash) return false;
  try {
    return bcrypt.compareSync(String(password), passwordHash);
  } catch (err) {
    console.error('Hash password tidak valid:', err.message);
    return false;
  }
}

// Pastikan akun demo yang didokumentasikan di README selalu bisa login,
// walaupun users.json lama berisi hash yang basi atau berbeda.
function reconcileDemoAccounts() {
  let changed = false;

  for (const demo of demoAccounts) {
    const existing = findByEmail(demo.email);
    if (!existing) {
      const nextId =
        users.reduce((max, user) => Math.max(max, Number(user.id) || 0), 0) + 1;
      users.push({
        id: nextId,
        username: demo.username,
        email: demo.email,
        passwordHash: bcrypt.hashSync(demo.password, BCRYPT_ROUNDS),
      });
      changed = true;
      continue;
    }

    if (!passwordMatches(demo.password, existing.passwordHash)) {
      existing.passwordHash = bcrypt.hashSync(demo.password, BCRYPT_ROUNDS);
      changed = true;
    }
  }

  return changed;
}

// Tambah user baru (register). Mengembalikan null jika email sudah dipakai.
function createUser({ username, email, passwordHash }) {
  const normalized = normalizeEmail(email);
  if (!normalized || !passwordHash || findByEmail(normalized)) return null;

  const nextId = users.reduce((max, user) => Math.max(max, user.id), 0) + 1;
  const user = {
    id: nextId,
    username: String(username || '').trim() || normalized.split('@')[0],
    email: normalized,
    passwordHash,
  };
  users.push(user);
  persistUsers();
  return user;
}

function toPublicUser(user) {
  return { id: user.id, username: user.username, email: user.email };
}

// Rekonsiliasi akun demo, lalu simpan bila ada perubahan. Ini juga membuat
// users.json sejak awal agar hash akun demo stabil antar restart.
const demoChanged = reconcileDemoAccounts();
if (loaded.changed || demoChanged) {
  persistUsers();
}

module.exports = {
  users,
  findByEmail,
  createUser,
  toPublicUser,
  normalizeEmail,
};
