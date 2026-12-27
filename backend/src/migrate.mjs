import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';

import { createPool } from './db.mjs';

const migrationPath = fileURLToPath(
  new URL('../migrations/001_initial_schema.sql', import.meta.url),
);
const sql = await readFile(migrationPath, 'utf8');
const pool = createPool();

try {
  await pool.query(sql);
  console.log('Database schema is up to date.');
} finally {
  await pool.end();
}
