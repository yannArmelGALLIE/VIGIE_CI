// Vérification du JWT et des droits côté serveur (AUTH_CONTRACT.md §3-5).
import { ApiError, forbidden, unauthorized } from '../errors.js'
import { decodeAccessToken, InvalidToken } from '../security.js'

function bearerToken(req) {
  const header = req.get('authorization')
  if (!header) return null
  const [scheme, token] = header.split(' ')
  if (scheme?.toLowerCase() !== 'bearer' || !token) throw unauthorized('En-tête Authorization invalide.')
  return token
}

async function userFromToken(db, token) {
  let claims
  try {
    claims = decodeAccessToken(token)
  } catch (err) {
    if (err instanceof InvalidToken) throw unauthorized('Jeton invalide ou expiré.')
    throw err
  }
  const { rows } = await db.query(
    `SELECT id, username, full_name, role, district_id, locality_id, is_active
       FROM identity.users WHERE id = $1`,
    [claims.sub],
  )
  const user = rows[0]
  if (!user || !user.is_active) throw unauthorized('Compte inexistant ou désactivé.')
  // Les droits du jeton doivent correspondre à l'état actuel du compte :
  // un changement de rôle ou de rattachement invalide les jetons déjà émis.
  if (
    claims.username !== user.username ||
    claims.role !== user.role ||
    claims.district_id !== user.district_id ||
    claims.locality_id !== user.locality_id
  ) {
    throw unauthorized('Droits du jeton obsolètes, reconnectez-vous.')
  }
  return user
}

/** Route protégée : jeton obligatoire. */
export async function requireUser(req, _res, next) {
  const token = bearerToken(req)
  if (!token) throw unauthorized()
  req.user = await userFromToken(req.app.locals.db, token)
  next()
}

/** Route publique : pas de jeton = anonyme ; jeton présent mais invalide = 401. */
export async function optionalUser(req, _res, next) {
  const token = bearerToken(req)
  req.user = token ? await userFromToken(req.app.locals.db, token) : null
  next()
}

export function requireRole(...roles) {
  return [
    requireUser,
    (req, _res, next) => {
      if (!roles.includes(req.user.role)) throw forbidden()
      next()
    },
  ]
}

export const requireAdmin = requireRole('admin')

/** `include_inactive=true` est réservé à l'admin. */
export function checkIncludeInactive(includeInactive, user) {
  if (!includeInactive) return
  if (!user) throw new ApiError(401)
  if (user.role !== 'admin') throw forbidden()
}
