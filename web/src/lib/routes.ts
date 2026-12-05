import type { Role } from '../api/types'

/** Page d'accueil selon le rôle. */
export function homeFor(role: Role) {
  return role === 'admin' ? '/admin/comptes' : role === 'supervisor' ? '/supervision' : '/profil'
}
