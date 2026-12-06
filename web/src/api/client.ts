import type {
  Alert,
  AlertHistoryEntry,
  AlertSettings,
  AlertStatus,
  ApiErrorBody,
  CurrentUser,
  DashboardSummary,
  District,
  EvaluateResult,
  Locality,
  LocalityStat,
  LoginResponse,
  MessageInput,
  Page,
  PreventionMessage,
  Report,
  Syndrome,
  SyndromeStat,
  TimeseriesPoint,
  User,
  UserInput, OrientationRules } from './types'

// Services Auth et Surveillance déployés sur Render.
// Surcharge possible dans web/.env : VITE_AUTH_API_URL, VITE_SURVEILLANCE_API_URL.
export const AUTH_URL = (import.meta.env.VITE_AUTH_API_URL ?? 'https://vigie-ci.onrender.com').replace(/\/$/, '')
export const SURVEILLANCE_URL = (import.meta.env.VITE_SURVEILLANCE_API_URL ?? 'https://vigie-ci-1.onrender.com').replace(/\/$/, '')

export class ApiError extends Error {
  status: number
  code: string
  details: { field: string | null; message: string }[]
  constructor(status: number, code: string, message: string, details: ApiError['details'] = []) {
    super(message)
    this.status = status
    this.code = code
    this.details = details
  }
  /** Service injoignable (non démarré, réseau coupé). */
  get unreachable() {
    return this.status === 0
  }
}

let token: string | null = null
let onUnauthorized: (() => void) | null = null

export function setToken(value: string | null) {
  token = value
}

export function setUnauthorizedHandler(fn: (() => void) | null) {
  onUnauthorized = fn
}

type Query = Record<string, string | number | boolean | null | undefined>

function buildUrl(base: string, path: string, query?: Query) {
  const url = new URL(`${base}/api/v1${path}`)
  for (const [k, v] of Object.entries(query ?? {})) {
    if (v !== undefined && v !== null && v !== '') url.searchParams.set(k, String(v))
  }
  return url.toString()
}

async function request<T>(base: string, path: string, opts: { method?: string; body?: unknown; query?: Query } = {}) {
  const headers: Record<string, string> = { Accept: 'application/json' }
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json'
  if (token) headers.Authorization = `Bearer ${token}`
  let res: Response
  try {
    res = await fetch(buildUrl(base, path, opts.query), {
      method: opts.method ?? 'GET',
      headers,
      body: opts.body !== undefined ? JSON.stringify(opts.body) : undefined,
    })
  } catch {
    throw new ApiError(0, 'NETWORK', 'Service injoignable. Vérifiez qu’il est démarré.')
  }
  if (res.status === 204) return undefined as T
  const data = await res.json().catch(() => null)
  if (!res.ok) {
    const err = (data as ApiErrorBody | null)?.error
    if (res.status === 401 && token && onUnauthorized) onUnauthorized()
    throw new ApiError(res.status, err?.code ?? 'ERROR', err?.message ?? `Erreur ${res.status}`, err?.details ?? [])
  }
  return data as T
}

const auth = <T>(path: string, opts?: Parameters<typeof request>[2]) => request<T>(AUTH_URL, path, opts)
const surv = <T>(path: string, opts?: Parameters<typeof request>[2]) => request<T>(SURVEILLANCE_URL, path, opts)

export const api = {
  // ----- Service Auth (8001) -----
  login: (username: string, password: string) =>
    auth<LoginResponse>('/auth/login', { method: 'POST', body: { username, password } }),
  me: () => auth<CurrentUser>('/auth/me'),

  users: (query: Query) => auth<Page<User>>('/users', { query }),
  createUser: (body: UserInput) => auth<User>('/users', { method: 'POST', body }),
  updateUser: (id: string, body: UserInput) => auth<User>(`/users/${id}`, { method: 'PATCH', body }),

  districts: (includeInactive = false) =>
    auth<District[]>('/districts', { query: { include_inactive: includeInactive || undefined } }),
  createDistrict: (body: Partial<District>) => auth<District>('/districts', { method: 'POST', body }),
  updateDistrict: (id: string, body: Partial<District>) => auth<District>(`/districts/${id}`, { method: 'PATCH', body }),

  localities: (districtId?: string | null, includeInactive = false) =>
    auth<Locality[]>('/localities', {
      query: { district_id: districtId ?? undefined, include_inactive: includeInactive || undefined },
    }),
  createLocality: (body: Partial<Locality>) => auth<Locality>('/localities', { method: 'POST', body }),
  updateLocality: (id: string, body: Partial<Locality>) =>
    auth<Locality>(`/localities/${id}`, { method: 'PATCH', body }),

  syndromes: (includeInactive = false) =>
    auth<Syndrome[]>('/syndromes', { query: { include_inactive: includeInactive || undefined } }),
  createSyndrome: (body: Partial<Syndrome>) => auth<Syndrome>('/syndromes', { method: 'POST', body }),
  updateSyndrome: (id: string, body: Partial<Syndrome>) =>
    auth<Syndrome>(`/syndromes/${id}`, { method: 'PATCH', body }),

  // ----- Service Surveillance (8002) -----
  reports: (query: Query) => surv<Page<Report>>('/reports', { query }),
  orientationRules: () => surv<OrientationRules>('/orientation/rules'),
  report: (id: string) => surv<Report>(`/reports/${id}`),
  // Tableau de bord (P-O3) : routes /dashboard du contrat ; si le service 2 ne les expose pas (404),
  // les agrégats sont calculés dans le navigateur à partir de GET /reports.
  dashboardSummary: (query: Query) => withFallback(surv<DashboardSummary>('/dashboard/summary', { query }), () => dashboard.summary(query)),
  dashboardTimeseries: (query: Query) => withFallback(surv<TimeseriesPoint[]>('/dashboard/timeseries', { query }), () => dashboard.timeseries(query)),
  dashboardLocalities: (query: Query) => withFallback(surv<LocalityStat[]>('/dashboard/localities', { query }), () => dashboard.localities(query)),
  dashboardSyndromes: (query: Query) => withFallback(surv<SyndromeStat[]>('/dashboard/syndromes', { query }), () => dashboard.syndromes(query)),

  alerts: (query: Query) => surv<Page<Alert>>('/alerts', { query }).then((p) => ({ ...p, items: p.items.map(normAlert) })),
  alert: (id: string) => surv<Alert>(`/alerts/${id}`).then(normAlert),
  alertHistory: (id: string, page = 1) => surv<Page<AlertHistoryEntry>>(`/alerts/${id}/history`, { query: { page } }),
  setAlertStatus: (id: string, status: AlertStatus, comment: string) =>
    surv<Alert>(`/alerts/${id}/status`, { method: 'PATCH', body: { status, comment } }).then(normAlert),
  evaluateAlerts: () => surv<EvaluateResult>('/alerts/evaluate', { method: 'POST' }),

  alertSettings: () => surv<AlertSettings>('/alert-settings').then(normSettings),
  saveAlertSettings: (body: { window_days: number; multiplier: number; minimum_reports: number }) =>
    surv<AlertSettings>('/alert-settings', { method: 'PUT', body: { ...body, multiplier: Number(body.multiplier) } }).then(normSettings),

  messages: (query: Query) => surv<Page<PreventionMessage>>('/management/messages', { query }),
  createMessage: (body: MessageInput) => surv<PreventionMessage>('/management/messages', { method: 'POST', body }),
  updateMessage: (id: string, body: MessageInput) =>
    surv<PreventionMessage>(`/management/messages/${id}`, { method: 'PATCH', body }),
  /**
   * Supprime un message. Le service 2 n'expose pas encore DELETE (405) : dans ce cas
   * le message est archivé, ce qui le retire des écrans ASC et citoyen.
   */
  deleteMessage: async (id: string): Promise<'deleted' | 'archived'> => {
    try {
      await surv<unknown>(`/management/messages/${id}`, { method: 'DELETE' })
      return 'deleted'
    } catch (e) {
      if (!(e instanceof ApiError) || e.status !== 405) throw e
      await surv<PreventionMessage>(`/management/messages/${id}`, { method: 'PATCH', body: { status: 'archived' } })
      return 'archived'
    }
  },
}

export function errorMessage(err: unknown): string {
  if (err instanceof ApiError) {
    const detail = err.details.map((d) => (d.field ? `${d.field} : ${d.message}` : d.message)).join(' · ')
    return detail ? `${err.message} (${detail})` : err.message
  }
  return 'Erreur inattendue.'
}

// Le service 2 (FastAPI) sérialise les décimaux en chaînes ("2.00") : conversion en nombres pour l'affichage.
const dec = (v: unknown) => (v == null || v === '' ? null : Number(v))
function normAlert(a: Alert): Alert {
  const m = a.metrics
  return {
    ...a,
    metrics: {
      ...m,
      reference_average: dec(m.reference_average) ?? 0,
      multiplier: dec(m.multiplier) ?? 0,
      threshold: dec(m.threshold) ?? 0,
      increase_ratio: dec(m.increase_ratio),
    },
  }
}
const normSettings = (s: AlertSettings): AlertSettings => ({ ...s, multiplier: dec(s.multiplier) ?? 0 })

/** Route absente du service (404) : calcul de repli. */
function withFallback<T>(call: Promise<T>, fallback: () => Promise<T>) {
  return call.catch((err) => {
    if (err instanceof ApiError && err.status === 404) return fallback()
    throw err
  })
}

// ----- Agrégats du tableau de bord, calculés côté navigateur à partir de GET /reports -----
const DAY = 86_400_000
const isoDay = (ms: number) => new Date(ms).toISOString().slice(0, 10)

/** Période par défaut : 30 derniers jours, aujourd'hui inclus. */
function period(q: Query) {
  const end = (q.end_date as string) || isoDay(Date.now())
  const start = (q.start_date as string) || isoDay(Date.parse(`${end}T00:00:00Z`) - 29 * DAY)
  return { start, end }
}

// Cache court : les quatre blocs du tableau de bord partagent la même lecture.
const cache = new Map<string, { at: number; data: Promise<Report[]> }>()
function periodReports(q: Query) {
  const { start, end } = period(q)
  const query: Query = { start_date: start, end_date: end, locality_id: q.locality_id, syndrome_id: q.syndrome_id }
  const key = JSON.stringify(query)
  const hit = cache.get(key)
  if (hit && Date.now() - hit.at < 5000) return hit.data
  const data = (async () => {
    const out: Report[] = []
    for (let page = 1; page <= 200; page++) {
      const res = await surv<Page<Report>>('/reports', { query: { ...query, page, page_size: 100 } })
      out.push(...res.items)
      if (page >= res.total_pages) break
    }
    // Filtre de sécurité si le service ignore un paramètre.
    return out.filter((r) => {
      const day = r.created_at.slice(0, 10)
      return day >= start && day <= end && (!q.locality_id || r.locality_id === q.locality_id) && (!q.syndrome_id || r.syndrome_id === q.syndrome_id)
    })
  })()
  cache.set(key, { at: Date.now(), data })
  data.catch(() => cache.delete(key))
  return data
}

const dashboard = {
  async summary(q: Query): Promise<DashboardSummary> {
    const [rows, alerts] = await Promise.all([periodReports(q), surv<Page<Alert>>('/alerts', { query: { page_size: 100 } })])
    const scoped = alerts.items.filter((a) => (!q.locality_id || a.locality.id === q.locality_id) && (!q.syndrome_id || a.syndrome.id === q.syndrome_id))
    return {
      total_reports: rows.length,
      total_symptomatic_people_reported: rows.reduce((n, r) => n + r.household_count, 0),
      localities_count: new Set(rows.map((r) => r.locality_id)).size,
      pending_alerts: scoped.filter((a) => a.status === 'pending').length,
      validated_alerts: scoped.filter((a) => a.status === 'validated').length,
      high_vigilance_reports: rows.filter((r) => r.vigilance_level === 'high').length,
    }
  },
  async timeseries(q: Query): Promise<TimeseriesPoint[]> {
    const rows = await periodReports(q)
    const { start, end } = period(q)
    const counts = new Map<string, number>()
    for (const r of rows) counts.set(r.created_at.slice(0, 10), (counts.get(r.created_at.slice(0, 10)) ?? 0) + 1)
    const out: TimeseriesPoint[] = []
    for (let t = Date.parse(`${start}T00:00:00Z`); t <= Date.parse(`${end}T00:00:00Z`); t += DAY) {
      out.push({ date: isoDay(t), reports_count: counts.get(isoDay(t)) ?? 0 })
    }
    return out
  },
  async localities(q: Query): Promise<LocalityStat[]> {
    const [rows, locs] = await Promise.all([periodReports(q), auth<Locality[]>('/localities')])
    const byId = new Map<string, LocalityStat>()
    for (const r of rows) {
      const l = locs.find((x) => x.id === r.locality_id)
      const stat = byId.get(r.locality_id) ?? {
        locality_id: r.locality_id, name: l?.name ?? '—', latitude: l?.latitude ?? null, longitude: l?.longitude ?? null,
        reports_count: 0, symptomatic_people_reported: 0,
      }
      stat.reports_count++
      stat.symptomatic_people_reported += r.household_count
      byId.set(r.locality_id, stat)
    }
    return [...byId.values()].sort((a, b) => b.reports_count - a.reports_count || a.name.localeCompare(b.name))
  },
  async syndromes(q: Query): Promise<SyndromeStat[]> {
    const [rows, syns] = await Promise.all([periodReports(q), auth<Syndrome[]>('/syndromes')])
    return syns.map((x) => ({ syndrome_id: x.id, code: x.code, name: x.name, reports_count: rows.filter((r) => r.syndrome_id === x.id).length }))
  },
}
