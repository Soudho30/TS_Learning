import { createTokenVerifier } from './auth.mjs';
import { createPool } from './db.mjs';
import { createApp } from './app.mjs';

const pool = createPool();
const app = createApp({
  db: pool,
  verifyIdToken: createTokenVerifier(),
});
const port = Number.parseInt(process.env.PORT ?? '8080', 10);

app.listen(port, '0.0.0.0', () => {
  console.log(`T&S Learning API listening on port ${port}`);
});
