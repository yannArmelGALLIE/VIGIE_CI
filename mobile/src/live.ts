// Données « en direct » : le service Surveillance n'envoie pas de notification (pas de push),
// on recharge donc régulièrement tant que l'app est au premier plan, et dès qu'elle y revient.
import { useEffect, useRef } from 'react'
import { AppState } from 'react-native'

export const LIVE_MS = 20_000

export function useLive(refresh: () => unknown, ms = LIVE_MS) {
  const ref = useRef(refresh)
  useEffect(() => {
    ref.current = refresh
  })
  useEffect(() => {
    let timer: ReturnType<typeof setInterval> | null = null
    const start = () => {
      if (!timer) timer = setInterval(() => ref.current(), ms)
    }
    const stop = () => {
      if (timer) clearInterval(timer)
      timer = null
    }
    if (AppState.currentState === 'active') start()
    const sub = AppState.addEventListener('change', (state) => {
      if (state === 'active') {
        ref.current() // retour dans l'app : mise à jour immédiate
        start()
      } else {
        stop() // arrière-plan : pas de requêtes inutiles (batterie, données)
      }
    })
    return () => {
      stop()
      sub.remove()
    }
  }, [ms])
}
