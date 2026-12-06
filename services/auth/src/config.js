// Configuration du service Auth (AUTH_CONTRACT.md §6, API_CONTRACT.md §10).
import { existsSync } from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import dotenv from 'dotenv'

export const SERVICE_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')

const envFile = path.join(SERVICE_ROOT, '.env')
if (existsSync(envFile)) dotenv.config({ path: envFile, quiet: true })

const env = process.env

function int(name, fallback) {
  const v = Number.parseInt(env[name] ?? '', 10)
  return Number.isFinite(v) ? v : fallback
}

function list(name, fallback) {
  const raw = env[name]
  if (!raw) return fallback
  try {
    const parsed = JSON.parse(raw)
    if (Array.isArray(parsed)) return parsed.map(String)
  } catch {
    // format « a,b,c » accepté aussi
  }
  return raw.split(',').map((s) => s.trim()).filter(Boolean)
}

function resolvePath(p) {
  return path.isAbsolute(p) ? p : path.join(SERVICE_ROOT, p)
}

export const config = {
  appName: 'VIGIE CI — Service Auth',
  appEnv: env.APP_ENV ?? 'development',
  port: int('PORT', int('AUTH_PORT', 8001)),
  databaseUrl: env.AUTH_DATABASE_URL ?? 'postgresql://vigie_auth:change-me@localhost:5432/vigie_ci',

  jwt: {
    algorithm: 'RS256', // imposé par le contrat, non configurable
    issuer: env.JWT_ISSUER ?? 'vigie-ci-auth',
    audience: env.JWT_AUDIENCE ?? 'vigie-ci-api',
    expiresInSeconds: int('ACCESS_TOKEN_EXPIRE_MINUTES', 60) * 60,
    privateKeyPath: resolvePath(env.JWT_PRIVATE_KEY_PATH ?? 'keys/jwt_private.pem'),
    publicKeyPath: resolvePath(env.JWT_PUBLIC_KEY_PATH ?? 'keys/jwt_public.pem'),
    clockToleranceSeconds: int('JWT_LEEWAY_SECONDS', 30),
  },

  corsOrigins: list('CORS_ORIGINS', ['http://localhost:3000', 'http://localhost:8081']),

  loginMaxAttempts: int('LOGIN_MAX_ATTEMPTS', 5),
  loginWindowSeconds: int('LOGIN_WINDOW_SECONDS', 300),
}
