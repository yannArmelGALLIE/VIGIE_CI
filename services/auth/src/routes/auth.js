import { Router } from 'express'
import { ApiError, unauthorized } from '../errors.js'
import { requireUser } from '../middleware/auth.js'
import { isBlocked, recordFailure, resetAttempts } from '../rateLimit.js'
import { createAccessToken, verifyPassword } from '../security.js'
import { parse, schemas } from '../validation.js'

export const router = Router()

/** Objet `user` du contrat (+ `full_name`, ajout compatible pour l'affichage). */
export function currentUser(u) {
  return {
    id: u.id,
    username: u.username,
    full_name: u.full_name,
    role: u.role,
    district_id: u.district_id,
    locality_id: u.locality_id,
  }
}

router.post('/auth/login', async (req, res) => {
  const body = parse(schemas.login, req.body)
  const username = body.username.trim().toLowerCase()
  const key = `${username}|${req.ip ?? '-'}`
  if (isBlocked(key)) throw new ApiError(429)

  const { rows } = await req.app.locals.db.query(
    `SELECT id, username, full_name, password_hash, role, district_id, locality_id, is_active
       FROM identity.users WHERE username = $1`,
    [username],
  )
  const user = rows[0]
  const passwordOk = await verifyPassword(body.password, user?.password_hash)
  // Réponse générique : ne révèle ni l'existence du compte ni sa désactivation.
  if (!user || !passwordOk || !user.is_active) {
    recordFailure(key)
    throw unauthorized('Identifiant ou mot de passe incorrect.')
  }

  resetAttempts(key)
  const { token, expiresIn } = createAccessToken(user)
  res.json({ access_token: token, token_type: 'bearer', expires_in: expiresIn, user: currentUser(user) })
})

router.get('/auth/me', requireUser, (req, res) => {
  res.json(currentUser(req.user))
})
