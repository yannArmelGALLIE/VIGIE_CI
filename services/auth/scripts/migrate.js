// Applique les migrations SQL de migrations/ dans l'ordre, une seule fois chacune.
// Usage : npm run migrate
import { readdirSync, readFileSync } from 'node:fs'
import path from 'node:path'
import { pathToFileURL } from 'node:url'
import { SERVICE_ROOT } from '../src/config.js'
import { createPool } from '../src/db.js'

const DIR = path.join(SERVICE_ROOT, 'migrations')

export async function migrate(db, { log = console.log } = {}) {
  // Schéma souvent créé par le DBA (vigie_auth n'a alors pas le droit CREATE sur la base) :
  // ne tenter la création que s'il est absent.
  const exists = await db.query("SELECT 1 FROM pg_namespace WHERE nspname = 'identity'")
  if (!exists.rows.length) await db.query('CREATE SCHEMA identity')
  await db.query(`CREATE TABLE IF NOT EXISTS identity.schema_migrations (
    version VARCHAR(100) PRIMARY KEY,
    applied_at TIMESTAMPTZ NOT NULL DEFAULT now()
  )`)
  const applied = new Set((await db.query('SELECT version FROM identity.schema_migrations')).rows.map((r) => r.version))
  const files = readdirSync(DIR).filter((f) => f.endsWith('.sql')).sort()
  for (const file of files) {
    if (applied.has(file)) continue
    const sql = readFileSync(path.join(DIR, file), 'utf8')
    await db.query('BEGIN')
    try {
      await db.query(sql)
      await db.query('INSERT INTO identity.schema_migrations (version) VALUES ($1)', [file])
      await db.query('COMMIT')
      log(`  ✓ ${file}`)
    } catch (err) {
      await db.query('ROLLBACK')
      throw new Error(`Migration ${file} échouée : ${err.message}`)
    }
  }
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const pool = createPool()
  const client = await pool.connect()
  try {
    await migrate(client)
    console.log('Migrations à jour.')
  } catch (err) {
    console.error(err.message)
    process.exitCode = 1
  } finally {
    client.release()
    await pool.end()
  }
}
