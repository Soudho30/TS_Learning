import pg from 'pg';

const { Pool } = pg;
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST ?? '127.0.0.1:9099';
const projectId = process.env.FIREBASE_PROJECT_ID ?? 'demo-ts-learning';
const databaseUrl = process.env.DATABASE_URL;

if (projectId !== 'demo-ts-learning') {
  throw new Error('Demo role seeding is restricted to demo-ts-learning.');
}
if (!databaseUrl) {
  throw new Error('Set DATABASE_URL to the local demo PostgreSQL database.');
}
const databaseHost = new URL(databaseUrl).hostname;
if (!['localhost', '127.0.0.1', 'postgres'].includes(databaseHost)) {
  throw new Error('Demo roles may only be seeded into a local database.');
}

const pool = new Pool({ connectionString: databaseUrl });
const accounts = [
  {
    email: 'demo.teacher@example.com',
    password: 'TeachDemo123!',
    name: 'Demo Teacher',
    role: 'teacher',
  },
  {
    email: 'demo.admin@example.com',
    password: 'AdminDemo123!',
    name: 'Demo Administrator',
    role: 'admin',
  },
];

async function requestJson(url, options = {}) {
  const response = await fetch(url, options);
  const body = await response.json().catch(() => ({}));
  if (!response.ok) {
    const message = body.error?.message ?? `${response.status} ${response.statusText}`;
    throw new Error(message);
  }
  return body;
}

async function getOrCreateAuthUser(account) {
  const baseUrl = `http://${authHost}/identitytoolkit.googleapis.com/v1/accounts`;
  const query = '?key=demo-api-key';
  const payload = {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      email: account.email,
      password: account.password,
      returnSecureToken: true,
    }),
  };
  try {
    return await requestJson(`${baseUrl}:signUp${query}`, payload);
  } catch (error) {
    if (error.message !== 'EMAIL_EXISTS') throw error;
    return requestJson(`${baseUrl}:signInWithPassword${query}`, payload);
  }
}

try {
  for (const account of accounts) {
    const authUser = await getOrCreateAuthUser(account);
    await pool.query(
      `INSERT INTO users (uid, email, name, role)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (uid) DO UPDATE
         SET email = EXCLUDED.email, name = EXCLUDED.name, role = EXCLUDED.role`,
      [authUser.localId, account.email, account.name, account.role],
    );
    console.log(`Seeded local ${account.role}: ${account.email}`);
  }
} finally {
  await pool.end();
}
