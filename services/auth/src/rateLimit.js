// Limiteur en mémoire des échecs de connexion (par identifiant + IP).
// Suffisant pour une instance unique ; à remplacer par un stockage partagé si le service est répliqué.
import { config } from './config.js'

const attempts = new Map()

function recent(key, now) {
  const windowMs = config.loginWindowSeconds * 1000
  const list = (attempts.get(key) ?? []).filter((t) => now - t <= windowMs)
  if (list.length) attempts.set(key, list)
  else attempts.delete(key)
  return list
}

export function isBlocked(key) {
  return recent(key, Date.now()).length >= config.loginMaxAttempts
}

export function recordFailure(key) {
  const now = Date.now()
  attempts.set(key, [...recent(key, now), now])
}

export function resetAttempts(key) {
  if (key === undefined) attempts.clear()
  else attempts.delete(key)
}
