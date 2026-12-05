import pg from 'pg'
import { config } from './config.js'

// Les colonnes DATE restent des chaînes « YYYY-MM-DD » (pas de conversion de fuseau).
pg.types.setTypeParser(1082, (v) => v)

export function createPool(url = config.databaseUrl) {
  // `postgresql+psycopg://` (format des contrats) est accepté et normalisé.
  const connectionString = url.replace(/^postgresql\+psycopg:/, 'postgresql:')
  return new pg.Pool({ connectionString, max: 10 })
}

/** Erreur PostgreSQL de contrainte d'unicité. */
export function isUniqueViolation(err) {
  return err?.code === '23505' || /duplicate key|unique constraint/i.test(err?.message ?? '')
}
