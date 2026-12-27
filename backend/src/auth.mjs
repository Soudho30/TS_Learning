import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

export function createTokenVerifier(projectId = process.env.FIREBASE_PROJECT_ID) {
  if (!projectId) {
    throw new Error('FIREBASE_PROJECT_ID must be configured.');
  }

  const app =
    getApps()[0] ??
    initializeApp({
      projectId,
    });
  const auth = getAuth(app);

  return async (token) => auth.verifyIdToken(token, true);
}
