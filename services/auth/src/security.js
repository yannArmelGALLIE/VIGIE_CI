// Hachage Argon2id et JWT RS256 (AUTH_CONTRACT.md §2-3).
import { readFileSync } from 'node:fs'
import argon2 from 'argon2'
import jwt from 'jsonwebtoken'
import { config } from './config.js'

export const ROLES = ['asc', 'supervisor', 'admin']
const REQUIRED_CLAIMS = ['sub', 'username', 'role', 'district_id', 'locality_id', 'iss', 'aud', 'iat', 'exp']
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i

export const isUuid = (v) => typeof v === 'string' && UUID_RE.test(v)

// ----- Mots de passe -----
export function hashPassword(password) {
  return argon2.hash(password, { type: argon2.argon2id })
}

let dummyHash = null
/** Vérifie un mot de passe ; sans hash (compte inconnu), vérifie un hash factice
 *  pour garder un temps de réponse comparable. */
export async function verifyPassword(password, hash) {
  if (!hash) {
    dummyHash ??= await hashPassword('vigie-ci-dummy-password')
    await argon2.verify(dummyHash, password).catch(() => false)
    return false
  }
  try {
    return await argon2.verify(hash, password)
  } catch {
    return false
  }
}

// ----- JWT -----
const keys = { private: null, public: null }
const privateKey = () => (keys.private ??= readFileSync(config.jwt.privateKeyPath, 'utf8'))
const publicKey = () => (keys.public ??= readFileSync(config.jwt.publicKeyPath, 'utf8'))

/** Pour les tests : force les clés utilisées. */
export function setKeys({ privateKey: priv, publicKey: pub }) {
  keys.private = priv
  keys.public = pub
}

export function createAccessToken(user) {
  const now = Math.floor(Date.now() / 1000)
  const payload = {
    sub: user.id,
    username: user.username,
    role: user.role,
    district_id: user.district_id ?? null,
    locality_id: user.locality_id ?? null,
    iss: config.jwt.issuer,
    aud: config.jwt.audience,
    iat: now,
    exp: now + config.jwt.expiresInSeconds,
  }
  return { token: jwt.sign(payload, privateKey(), { algorithm: 'RS256' }), expiresIn: config.jwt.expiresInSeconds }
}

export class InvalidToken extends Error {}

/** Vérifie RS256, signature, iss, aud, exp, iat, présence et forme des claims. */
export function decodeAccessToken(token) {
  let claims
  try {
    claims = jwt.verify(token, publicKey(), {
      algorithms: ['RS256'],
      issuer: config.jwt.issuer,
      audience: config.jwt.audience,
      clockTolerance: config.jwt.clockToleranceSeconds,
    })
  } catch (err) {
    throw new InvalidToken(err.message)
  }
  for (const claim of REQUIRED_CLAIMS) {
    if (!(claim in claims)) throw new InvalidToken(`claim ${claim} absent`)
  }
  if (!ROLES.includes(claims.role) || typeof claims.username !== 'string') throw new InvalidToken('claims invalides')
  if (!isUuid(claims.sub)) throw new InvalidToken('sub invalide')
  for (const key of ['district_id', 'locality_id']) {
    if (claims[key] !== null && !isUuid(claims[key])) throw new InvalidToken(`${key} invalide`)
  }
  return claims
}
