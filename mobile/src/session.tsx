import * as SecureStore from 'expo-secure-store'
import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'
import { Platform } from 'react-native'
import { api, ApiError, setToken, setUnauthorizedHandler, type CurrentUser } from './api'

// Jeton stocké chiffré (SecureStore) le temps de sa validité (60 min) ;
// sur le web, il reste en mémoire. Pas de refresh token : reconnexion à expiration.
const KEY = 'vigie_session'
const canPersist = Platform.OS !== 'web'

interface Stored { token: string; user: CurrentUser; expiresAt: number }

interface SessionValue {
  user: CurrentUser | null
  ready: boolean
  login: (username: string, password: string) => Promise<void>
  logout: () => void
}

const SessionContext = createContext<SessionValue | null>(null)

export function SessionProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Stored | null>(null)
  const [ready, setReady] = useState(false)

  const logout = useCallback(() => {
    setToken(null)
    setSession(null)
    if (canPersist) SecureStore.deleteItemAsync(KEY).catch(() => {})
  }, [])

  useEffect(() => {
    setUnauthorizedHandler(logout)
    ;(async () => {
      try {
        const raw = canPersist ? await SecureStore.getItemAsync(KEY) : null
        const saved: Stored | null = raw ? JSON.parse(raw) : null
        if (saved && saved.expiresAt > Date.now()) {
          setToken(saved.token)
          const user = await api.me() // compte toujours actif, droits inchangés
          setSession({ ...saved, user })
        }
      } catch (err) {
        // Hors réseau : on garde la session locale ; jeton refusé : déconnexion.
        if (!(err instanceof ApiError && err.unreachable)) logout()
      } finally {
        setReady(true)
      }
    })()
  }, [logout])

  useEffect(() => {
    if (!session) return
    const timer = setTimeout(logout, Math.max(0, session.expiresAt - Date.now()))
    return () => clearTimeout(timer)
  }, [session, logout])

  const login = useCallback(async (username: string, password: string) => {
    const res = await api.login(username, password)
    if (res.user.role !== 'asc') {
      throw new Error('Cette application est réservée aux agents de santé communautaire. Utilisez l’espace web.')
    }
    const stored: Stored = { token: res.access_token, user: res.user, expiresAt: Date.now() + res.expires_in * 1000 }
    setToken(stored.token)
    setSession(stored)
    if (canPersist) await SecureStore.setItemAsync(KEY, JSON.stringify(stored)).catch(() => {})
  }, [])

  const value = useMemo(
    () => ({ user: session?.user ?? null, ready, login, logout }),
    [session, ready, login, logout],
  )
  return <SessionContext.Provider value={value}>{children}</SessionContext.Provider>
}

export function useSession() {
  const ctx = useContext(SessionContext)
  if (!ctx) throw new Error('useSession doit être utilisé dans <SessionProvider>')
  return ctx
}
