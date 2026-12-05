// Environnement de test : PostgreSQL émulé en mémoire (pg-mem) + vraie migration SQL,
// clés RSA générées à la volée. Aucune base ni fichier de clé requis.
import { generateKeyPairSync, randomUUID } from 'node:crypto'
import { DataType, newDb } from 'pg-mem'
import request from 'supertest'
import { migrate } from '../scripts/migrate.js'
import { createApp } from '../src/app.js'
import { resetAttempts } from '../src/rateLimit.js'
import { hashPassword, setKeys } from '../src/security.js'

export const PASSWORD = 'Motdepasse-test1'

export const keys = generateKeyPairSync('rsa', {
  modulusLength: 2048,
  publicKeyEncoding: { type: 'spki', format: 'pem' },
  privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
})
setKeys(keys)

const passwordHash = await hashPassword(PASSWORD)

export async function createMemoryDb() {
  const mem = newDb()
  mem.public.registerFunction({ name: 'gen_random_uuid', returns: DataType.uuid, implementation: randomUUID, impure: true })
  const { Pool } = mem.adapters.createPg()
  const pool = new Pool()
  await migrate(pool, { log: () => {} })
  return pool
}

/** Base fraîche : 2 districts, 3 localités, 1 syndrome, comptes admin / sup / asc. */
export async function setup() {
  resetAttempts()
  const db = await createMemoryDb()
  const ref = { d1: randomUUID(), d2: randomUUID(), l1: randomUUID(), l2: randomUUID(), l3: randomUUID(), users: {} }
  await db.query(`INSERT INTO identity.districts (id, name) VALUES ($1, 'District A'), ($2, 'District B')`, [ref.d1, ref.d2])
  await db.query(
    `INSERT INTO identity.localities (id, district_id, name)
     VALUES ($1, $4, 'Loc A1'), ($2, $4, 'Loc A2'), ($3, $5, 'Loc B1')`,
    [ref.l1, ref.l2, ref.l3, ref.d1, ref.d2],
  )
  await db.query(`INSERT INTO identity.syndromes (code, name) VALUES ('fever_only', 'Fièvre seule')`)
  const users = [
    ['admin', 'admin', null, null],
    ['sup', 'supervisor', ref.d1, null],
    ['asc', 'asc', ref.d1, ref.l1],
  ]
  for (const [username, role, d, l] of users) {
    ref.users[username] = randomUUID()
    await db.query(
      `INSERT INTO identity.users (id, username, full_name, password_hash, role, district_id, locality_id)
       VALUES ($1, $2, $3, $4, $5, $6, $7)`,
      [ref.users[username], username, username.toUpperCase(), passwordHash, role, d, l],
    )
  }
  const app = createApp(db)
  return { db, ref, app, http: () => request(app) }
}

export async function login(app, username, password = PASSWORD) {
  const res = await request(app).post('/api/v1/auth/login').send({ username, password })
  if (res.status !== 200) throw new Error(`login ${username} : ${res.status} ${JSON.stringify(res.body)}`)
  return res.body
}

export async function bearer(app, username) {
  return `Bearer ${(await login(app, username)).access_token}`
}
