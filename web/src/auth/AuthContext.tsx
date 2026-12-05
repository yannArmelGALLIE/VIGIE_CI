import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'
import { api, setToken, setUnauthorizedHandler } from '../api/client'
import type { CurrentUser } from '../api/types'

// Jeton conservé en sessionStorage (effacé à la fermeture de l'onglet) ;
// pas de refresh token : reconnexion à l'expiration (AUTH_CONTRACT.md §2).
const STORAGE_KEY = 'vigie.session'

interface Session {
  token: string
  user: CurrentUser
  expiresAt: number
}

interface AuthValue {
  user: CurrentUser | null
  ready: boolean
  login: (username: string, password: string) => Promise<CurrentUser>
  logout: () => void
}

const AuthContext = createContext<AuthValue | null>(null)

function readSession(): Session | null {
  try {
    const raw = sessionStorage.getItem(STORAGE_KEY)
    if (!raw) return null
    const s = JSON.parse(raw) as Session & { demo?: boolean }
    // Ancienne session du mode démo (supprimé) : ignorée.
    return s.expiresAt > Date.now() && !s.demo ? s : null
  } catch {
    return null
  }
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null)
  const [ready, setReady] = useState(false)

  const logout = useCallback(() => {
    sessionStorage.removeItem(STORAGE_KEY)
    setToken(null)
    setSession(null)
  }, [])

  const open = useCallback((s: Session) => {
    sessionStorage.setItem(STORAGE_KEY, JSON.stringify(s))
    setToken(s.token)
    setSession(s)
  }, [])

  useEffect(() => {
    setUnauthorizedHandler(logout)
    const saved = readSession()
    if (!saved) {
      setReady(true)
      return
    }
    setToken(saved.token)
    // Revalide le compte (actif, droits inchangés) auprès du service Auth.
    api
      .me()
      .then((user) => setSession({ ...saved, user }))
      .catch(() => logout())
      .finally(() => setReady(true))
  }, [logout])

  // Déconnexion automatique à l'expiration du jeton.
  useEffect(() => {
    if (!session) return
    const timer = window.setTimeout(logout, Math.max(0, session.expiresAt - Date.now()))
    return () => window.clearTimeout(timer)
  }, [session, logout])

  const login = useCallback(
    async (username: string, password: string) => {
      const res = await api.login(username, password)
      open({ token: res.access_token, user: res.user, expiresAt: Date.now() + res.expires_in * 1000 })
      return res.user
    },
    [open],
  )

  const value = useMemo(
    () => ({ user: session?.user ?? null, ready, login, logout }),
    [session, ready, login, logout],
  )
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}

// eslint-disable-next-line react-refresh/only-export-components
export function useAuth() {
  const ctx = useContext(AuthContext)
  if (!ctx) throw new Error('useAuth doit être utilisé dans <AuthProvider>')
  return ctx
}
