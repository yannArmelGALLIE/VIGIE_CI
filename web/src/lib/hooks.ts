import { useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react'
import { api, ApiError } from '../api/client'
import type { District, Locality, Syndrome } from '../api/types'

export interface AsyncState<T> {
  data: T | null
  error: ApiError | null
  loading: boolean
  reload: () => void
}

/** Intervalle par défaut des données « en direct » (signalements, alertes). */
export const LIVE_MS = 15_000

/**
 * Charge une ressource et la recharge quand `deps` changent.
 * `live` (ms) : rechargement automatique en arrière-plan, sans indicateur de chargement,
 * suspendu quand l'onglet est caché et relancé dès qu'on y revient (le service 2 n'a pas de push).
 */
export function useAsync<T>(fn: () => Promise<T>, deps: unknown[], opts: { live?: number } = {}): AsyncState<T> {
  const [data, setData] = useState<T | null>(null)
  const [error, setError] = useState<ApiError | null>(null)
  const [loading, setLoading] = useState(true)
  const [tick, setTick] = useState(0)
  const fnRef = useRef(fn)
  const silent = useRef(false)
  useLayoutEffect(() => {
    fnRef.current = fn
  })

  // Rafraîchissement en direct : minuterie + retour sur l'onglet.
  const { live } = opts
  useEffect(() => {
    if (!live) return
    const refresh = () => {
      if (document.hidden) return
      silent.current = true
      setTick((t) => t + 1)
    }
    const timer = window.setInterval(refresh, live)
    document.addEventListener('visibilitychange', refresh)
    window.addEventListener('focus', refresh)
    return () => {
      window.clearInterval(timer)
      document.removeEventListener('visibilitychange', refresh)
      window.removeEventListener('focus', refresh)
    }
  }, [live])

  useEffect(() => {
    let alive = true
    const background = silent.current
    silent.current = false
    if (!background) setLoading(true)
    fnRef
      .current()
      .then((d) => {
        if (!alive) return
        setData(d)
        setError(null)
      })
      .catch((e) => {
        // Échec d'un rafraîchissement en arrière-plan : on garde les données affichées.
        if (!alive || background) return
        setError(e instanceof ApiError ? e : new ApiError(-1, 'ERROR', 'Erreur inattendue.'))
      })
      .finally(() => alive && setLoading(false))
    return () => {
      alive = false
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [...deps, tick])

  const reload = useCallback(() => setTick((t) => t + 1), [])
  return { data, error, loading, reload }
}

/** Référentiels du service Auth avec index par identifiant. */
export function useReferentials(opts: { districtId?: string | null; includeInactive?: boolean } = {}) {
  const { districtId, includeInactive = false } = opts
  const state = useAsync(
    () =>
      Promise.all([
        api.districts(includeInactive),
        api.localities(districtId, includeInactive),
        api.syndromes(includeInactive),
      ]),
    [districtId, includeInactive],
  )
  return useMemo(() => {
    const [districts, localities, syndromes]: [District[], Locality[], Syndrome[]] = state.data ?? [[], [], []]
    return {
      ...state,
      districts,
      localities,
      syndromes,
      districtName: (id: string | null | undefined) => districts.find((d) => d.id === id)?.name ?? '—',
      localityName: (id: string | null | undefined) => localities.find((l) => l.id === id)?.name ?? '—',
      syndromeName: (id: string | null | undefined) => syndromes.find((s) => s.id === id)?.name ?? '—',
    }
  }, [state])
}

/**
 * Libellés des questions de gravité (clé → libellé), lus dans GET /orientation/rules.
 * Une clé inconnue (ancien signalement, ex. demo_fictif) est rendue telle quelle.
 */
export function useSeverityLabels() {
  const rules = useAsync(() => api.orientationRules(), [])
  return useMemo(() => {
    const labels = new Map((rules.data?.questions ?? []).map((q) => [q.key, q.label]))
    return (key: string) => labels.get(key) ?? key
  }, [rules.data])
}
