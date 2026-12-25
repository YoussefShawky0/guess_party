// HS256 access tokens for users created with the local service key. GoTrue's
// sign-in rate limits (CLI defaults, not changed in config.toml) cannot carry
// hundreds of clients, so most bots get a token signed with the local stack's
// JWT secret, exactly as GoTrue would sign it. A small sample still signs in
// through GoTrue (see users.js).
import { createHmac, randomUUID } from 'node:crypto';

const b64url = (value) =>
  Buffer.from(typeof value === 'string' ? value : JSON.stringify(value)).toString('base64url');

export function signHs256(payload, secret) {
  if (!secret || String(secret).length < 32) throw new Error('JWT secret missing or too short');
  const head = b64url({ alg: 'HS256', typ: 'JWT' });
  const body = b64url(payload);
  const sig = createHmac('sha256', secret).update(`${head}.${body}`).digest('base64url');
  return `${head}.${body}.${sig}`;
}

export function mintAccessToken({ secret, userId, email, metadata, nowSec, ttlSec = 3 * 3600 }) {
  const iat = nowSec ?? Math.floor(Date.now() / 1000);
  return signHs256(
    {
      aud: 'authenticated',
      role: 'authenticated',
      sub: userId,
      email: email ?? '',
      phone: '',
      iat,
      exp: iat + ttlSec,
      aal: 'aal1',
      amr: [{ method: 'password', timestamp: iat }],
      session_id: randomUUID(),
      is_anonymous: false,
      app_metadata: { provider: 'email', providers: ['email'] },
      user_metadata: metadata ?? {},
    },
    secret,
  );
}

/** Decodes the payload without verifying (for tests and diagnostics). */
export function decodePayload(token) {
  const part = String(token).split('.')[1];
  return JSON.parse(Buffer.from(part, 'base64url').toString('utf8'));
}
