import { createPool } from '../src/db.mjs';

const [uid, email, name, role] = process.argv.slice(2);
if (
  !uid ||
  !email ||
  !name ||
  !['teacher', 'admin'].includes(role)
) {
  throw new Error(
    'Usage: node scripts/provision-user.mjs <firebase-uid> <email> <name> <teacher|admin>',
  );
}

const pool = createPool();
try {
  await pool.query(
    `INSERT INTO users (uid, email, name, role)
     VALUES ($1, lower($2), $3, $4)
     ON CONFLICT (uid) DO UPDATE
       SET email = EXCLUDED.email, name = EXCLUDED.name, role = EXCLUDED.role`,
    [uid, email, name.trim(), role],
  );
  console.log(`Provisioned ${role} profile for ${email}.`);
} finally {
  await pool.end();
}
