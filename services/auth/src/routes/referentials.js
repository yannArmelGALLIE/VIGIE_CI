// Référentiels : lecture publique (entrées actives), écriture admin.
// Pas de suppression : désactivation via `is_active=false`.
import { Router } from 'express'
import { isUniqueViolation } from '../db.js'
import { ApiError, notFound, violation } from '../errors.js'
import { checkIncludeInactive, optionalUser, requireAdmin } from '../middleware/auth.js'
import { parse, parseId, schemas } from '../validation.js'

export const router = Router()

/** INSERT ... RETURNING à partir d'un objet ; conflit d'unicité → 409. */
async function insert(db, table, data, columns, conflictMessage) {
  const keys = Object.keys(data).filter((k) => data[k] !== undefined)
  const sql = `INSERT INTO identity.${table} (${keys.join(', ')})
               VALUES (${keys.map((_, i) => `$${i + 1}`).join(', ')})
               RETURNING ${columns}`
  try {
    return (await db.query(sql, keys.map((k) => data[k]))).rows[0]
  } catch (err) {
    if (isUniqueViolation(err)) throw new ApiError(409, conflictMessage)
    throw err
  }
}

/** UPDATE partiel ; 404 si absent ; conflit d'unicité → 409. */
async function update(db, table, id, data, columns, conflictMessage) {
  const keys = Object.keys(data).filter((k) => data[k] !== undefined)
  if (keys.length === 0) {
    const row = (await db.query(`SELECT ${columns} FROM identity.${table} WHERE id = $1`, [id])).rows[0]
    if (!row) throw notFound()
    return row
  }
  const sets = keys.map((k, i) => `${k} = $${i + 2}`).join(', ')
  try {
    const { rows } = await db.query(
      `UPDATE identity.${table} SET ${sets} WHERE id = $1 RETURNING ${columns}`,
      [id, ...keys.map((k) => data[k])],
    )
    if (!rows[0]) throw notFound()
    return rows[0]
  } catch (err) {
    if (isUniqueViolation(err)) throw new ApiError(409, conflictMessage)
    throw err
  }
}

// Les champs non nullables envoyés à null sont ignorés.
function dropNulls(body, keys) {
  const out = { ...body }
  for (const k of keys) if (out[k] === null) delete out[k]
  return out
}

async function requireDistrict(db, districtId) {
  const { rows } = await db.query('SELECT 1 FROM identity.districts WHERE id = $1', [districtId])
  if (!rows[0]) throw violation('district_id', 'District inconnu.')
}

// ----- Districts -----
const D_COLS = 'id, name, is_active'
const D_CONFLICT = 'Un district porte déjà ce nom.'

router.get('/districts', optionalUser, async (req, res) => {
  const q = parse(schemas.referentialQuery, req.query)
  checkIncludeInactive(q.include_inactive, req.user)
  const where = q.include_inactive ? '' : 'WHERE is_active = true'
  const { rows } = await req.app.locals.db.query(`SELECT ${D_COLS} FROM identity.districts ${where} ORDER BY name`)
  res.json(rows)
})

router.post('/districts', requireAdmin, async (req, res) => {
  const body = parse(schemas.districtCreate, req.body)
  res.status(201).json(await insert(req.app.locals.db, 'districts', body, D_COLS, D_CONFLICT))
})

router.patch('/districts/:id', requireAdmin, async (req, res) => {
  const id = parseId(req.params)
  const body = parse(schemas.districtUpdate, req.body)
  res.json(await update(req.app.locals.db, 'districts', id, body, D_COLS, D_CONFLICT))
})

// ----- Localités -----
const L_COLS = 'id, district_id, name, latitude, longitude, is_active'
const L_CONFLICT = 'Une localité porte déjà ce nom dans ce district.'

router.get('/localities', optionalUser, async (req, res) => {
  const q = parse(schemas.referentialQuery, req.query)
  checkIncludeInactive(q.include_inactive, req.user)
  const where = []
  const params = []
  if (q.district_id) {
    params.push(q.district_id)
    where.push(`l.district_id = $${params.length}`)
  }
  if (!q.include_inactive) where.push('l.is_active = true AND d.is_active = true')
  const { rows } = await req.app.locals.db.query(
    `SELECT l.id, l.district_id, l.name, l.latitude, l.longitude, l.is_active
       FROM identity.localities l JOIN identity.districts d ON d.id = l.district_id
       ${where.length ? `WHERE ${where.join(' AND ')}` : ''}
      ORDER BY l.name`,
    params,
  )
  res.json(rows)
})

router.post('/localities', requireAdmin, async (req, res) => {
  const body = parse(schemas.localityCreate, req.body)
  const db = req.app.locals.db
  await requireDistrict(db, body.district_id)
  res.status(201).json(await insert(db, 'localities', body, L_COLS, L_CONFLICT))
})

router.patch('/localities/:id', requireAdmin, async (req, res) => {
  const id = parseId(req.params)
  const body = dropNulls(parse(schemas.localityUpdate, req.body), ['district_id', 'name', 'is_active'])
  const db = req.app.locals.db
  const current = (await db.query('SELECT district_id FROM identity.localities WHERE id = $1', [id])).rows[0]
  if (!current) throw notFound()
  if (body.district_id && body.district_id !== current.district_id) {
    await requireDistrict(db, body.district_id)
    const attached = await db.query('SELECT 1 FROM identity.users WHERE locality_id = $1 LIMIT 1', [id])
    if (attached.rows[0]) {
      throw new ApiError(400, "Des comptes ASC sont rattachés à cette localité : changez d'abord leur rattachement.")
    }
  }
  res.json(await update(db, 'localities', id, body, L_COLS, L_CONFLICT))
})

// ----- Syndromes -----
const S_COLS = 'id, code, name, description, is_active'
const S_CONFLICT = 'Un syndrome utilise déjà ce code.'

router.get('/syndromes', optionalUser, async (req, res) => {
  const q = parse(schemas.referentialQuery, req.query)
  checkIncludeInactive(q.include_inactive, req.user)
  const where = q.include_inactive ? '' : 'WHERE is_active = true'
  const { rows } = await req.app.locals.db.query(`SELECT ${S_COLS} FROM identity.syndromes ${where} ORDER BY name`)
  res.json(rows)
})

router.post('/syndromes', requireAdmin, async (req, res) => {
  const body = parse(schemas.syndromeCreate, req.body)
  res.status(201).json(await insert(req.app.locals.db, 'syndromes', body, S_COLS, S_CONFLICT))
})

router.patch('/syndromes/:id', requireAdmin, async (req, res) => {
  const id = parseId(req.params)
  const body = dropNulls(parse(schemas.syndromeUpdate, req.body), ['code', 'name', 'is_active'])
  res.json(await update(req.app.locals.db, 'syndromes', id, body, S_COLS, S_CONFLICT))
})
