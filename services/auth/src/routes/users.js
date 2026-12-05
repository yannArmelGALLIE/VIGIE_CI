import { Router } from 'express'
import { isUniqueViolation } from '../db.js'
import { ApiError, notFound, violation } from '../errors.js'
import { requireAdmin } from '../middleware/auth.js'
import { hashPassword } from '../security.js'
import { parse, parseId, schemas } from '../validation.js'

export const router = Router()

const COLUMNS = 'id, username, full_name, role, district_id, locality_id, is_active, created_at, updated_at'

/**
 * Règles de rattachement (DATABASE_SCHEMA.md §2) :
 * ASC = district + localité cohérents ; superviseur = district seul ; admin = aucun.
 */
export async function validateScope(db, role, districtId, localityId) {
  if (role === 'admin') {
    if (districtId || localityId) throw violation('role', "Un administrateur n'est rattaché à aucun district ni localité.")
    return
  }
  if (!districtId) throw violation('district_id', 'Le district est obligatoire pour ce rôle.')
  const district = (await db.query('SELECT is_active FROM identity.districts WHERE id = $1', [districtId])).rows[0]
  if (!district?.is_active) throw violation('district_id', 'District inconnu ou inactif.')

  if (role === 'supervisor') {
    if (localityId) throw violation('locality_id', "Un superviseur est rattaché à un district, pas à une localité.")
    return
  }
  if (!localityId) throw violation('locality_id', 'La localité est obligatoire pour un ASC.')
  const locality = (
    await db.query('SELECT district_id, is_active FROM identity.localities WHERE id = $1', [localityId])
  ).rows[0]
  if (!locality?.is_active) throw violation('locality_id', 'Localité inconnue ou inactive.')
  if (locality.district_id !== districtId) {
    throw violation('locality_id', "La localité n'appartient pas au district indiqué.")
  }
}

function duplicateUsername(err) {
  if (isUniqueViolation(err)) {
    return new ApiError(409, "Ce nom d'utilisateur est déjà utilisé.", [{ field: 'username', message: 'Déjà utilisé.' }])
  }
  return err
}

router.get('/users', requireAdmin, async (req, res) => {
  const q = parse(schemas.userQuery, req.query)
  const where = []
  const params = []
  const add = (sql, value) => {
    params.push(value)
    where.push(sql.replace('?', `$${params.length}`))
  }
  if (q.role) add('role = ?', q.role)
  if (q.district_id) add('district_id = ?', q.district_id)
  if (q.is_active !== undefined) add('is_active = ?', q.is_active)
  if (q.q) {
    params.push(`%${q.q.toLowerCase()}%`)
    where.push(`(lower(username) LIKE $${params.length} OR lower(full_name) LIKE $${params.length})`)
  }
  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : ''
  const db = req.app.locals.db
  const total = Number((await db.query(`SELECT count(*) AS n FROM identity.users ${whereSql}`, params)).rows[0].n)
  const { rows } = await db.query(
    `SELECT ${COLUMNS} FROM identity.users ${whereSql}
      ORDER BY created_at DESC, id DESC
      LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
    [...params, q.page_size, (q.page - 1) * q.page_size],
  )
  res.json({
    items: rows,
    total,
    page: q.page,
    page_size: q.page_size,
    total_pages: total ? Math.ceil(total / q.page_size) : 0,
  })
})

router.post('/users', requireAdmin, async (req, res) => {
  const body = parse(schemas.userCreate, req.body)
  const db = req.app.locals.db
  const districtId = body.district_id ?? null
  const localityId = body.locality_id ?? null
  await validateScope(db, body.role, districtId, localityId)
  try {
    const { rows } = await db.query(
      `INSERT INTO identity.users (username, full_name, password_hash, role, district_id, locality_id, is_active)
       VALUES ($1, $2, $3, $4, $5, $6, $7)
       RETURNING ${COLUMNS}`,
      [
        body.username.toLowerCase(),
        body.full_name,
        await hashPassword(body.password),
        body.role,
        districtId,
        localityId,
        body.is_active ?? true,
      ],
    )
    res.status(201).json(rows[0])
  } catch (err) {
    throw duplicateUsername(err)
  }
})

router.patch('/users/:id', requireAdmin, async (req, res) => {
  const id = parseId(req.params)
  const body = parse(schemas.userUpdate, req.body)
  const db = req.app.locals.db
  const user = (await db.query(`SELECT ${COLUMNS} FROM identity.users WHERE id = $1`, [id])).rows[0]
  if (!user) throw notFound()

  if (user.id === req.user.id && (body.is_active === false || (body.role && body.role !== 'admin'))) {
    throw new ApiError(400, "Vous ne pouvez pas retirer vos propres droits d'administration.")
  }

  const role = body.role ?? user.role
  const districtId = 'district_id' in body ? body.district_id : user.district_id
  const localityId = 'locality_id' in body ? body.locality_id : user.locality_id
  if ('role' in body || 'district_id' in body || 'locality_id' in body) {
    await validateScope(db, role, districtId, localityId)
  }

  const next = {
    username: body.username ? body.username.toLowerCase() : user.username,
    full_name: body.full_name ?? user.full_name,
    is_active: body.is_active ?? user.is_active,
  }
  const passwordHash = body.password ? await hashPassword(body.password) : null
  try {
    const { rows } = await db.query(
      `UPDATE identity.users
          SET username = $2, full_name = $3, role = $4, district_id = $5, locality_id = $6,
              is_active = $7, password_hash = COALESCE($8, password_hash), updated_at = now()
        WHERE id = $1
        RETURNING ${COLUMNS}`,
      [id, next.username, next.full_name, role, districtId ?? null, localityId ?? null, next.is_active, passwordHash],
    )
    res.json(rows[0])
  } catch (err) {
    throw duplicateUsername(err)
  }
})
