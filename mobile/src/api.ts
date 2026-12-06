// Client des services Auth (8001) et Surveillance (8002) — API_CONTRACT.md.
import { AUTH_URL, SURVEILLANCE_URL } from './config'

export type VigilanceLevel = 'low' | 'moderate' | 'high'

export interface CurrentUser {
  id: string
  username: string
  full_name: string
  role: 'asc' | 'supervisor' | 'admin'
  district_id: string | null
  locality_id: string | null
}

export interface LoginResponse {
  access_token: string
  token_type: 'bearer'
  expires_in: number
  user: CurrentUser
}

export interface Locality { id: string; district_id: string; name: string; is_active: boolean }
export interface Syndrome { id: string; code: string; name: string; description: string | null; is_active: boolean }

export interface Page<T> { items: T[]; total: number; page: number; page_size: number; total_pages: number }

export interface Report {
  id: string
  syndrome_id: string
  locality_id: string
  onset_date: string
  age_group: string
  sex: string
  household_count: number
  severity_answers: Record<string, boolean>
  vigilance_level: VigilanceLevel
  source: 'citizen' | 'asc'
  created_at: string
}

export interface ReportInput {
  syndrome_id: string
  locality_id: string
  onset_date: string
  age_group: string
  sex: string
  household_count: number
  severity_answers: Record<string, boolean>
}

export interface ReportCreated {
  id: string
  source: 'citizen' | 'asc'
  vigilance_level: VigilanceLevel
  orientation: { message: string; disclaimer: string }
  created_at: string
}

export interface OrientationRules {
  version: string
  source_urls: string[]
  questions: { key: string; label: string; syndrome_codes: string[] }[]
  levels: { code: VigilanceLevel; label: string; message: string }[]
  rules: { priority: number; description: string; level: VigilanceLevel }[]
  disclaimer: string
}

export interface PreventionMessage {
  id: string
  title: string
  content: string
  syndrome_id: string
  alert_id: string | null
  source_url: string | null
  published_at: string
  is_priority: boolean
}


export class ApiError extends Error {
  status: number
  code: string
  constructor(status: number, code: string, message: string) {
    super(message)
    this.status = status
    this.code = code
  }
  get unreachable() {
    return this.status === 0
  }
}

let token: string | null = null
let onUnauthorized: (() => void) | null = null
export const setToken = (t: string | null) => { token = t }
export const setUnauthorizedHandler = (fn: (() => void) | null) => { onUnauthorized = fn }

const REQUEST_TIMEOUT_MS = 60_000

/** Réveille les deux services dès l'ouverture de l'app (réponse ignorée). */
export function wakeServers() {
  for (const base of [AUTH_URL, SURVEILLANCE_URL]) fetch(`${base}/health`).catch(() => {})
}

type Query = Record<string, string | number | undefined>

async function request<T>(base: string, path: string, opts: { method?: string; body?: unknown; query?: Query } = {}): Promise<T> {
  const qs = Object.entries(opts.query ?? {})
    .filter(([, v]) => v !== undefined && v !== '')
    .map(([k, v]) => `${encodeURIComponent(k)}=${encodeURIComponent(String(v))}`)
    .join('&')
  const headers: Record<string, string> = { Accept: 'application/json' }
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json'
  if (token) headers.Authorization = `Bearer ${token}`

  const controller = new AbortController()
  // Les serveurs Render gratuits s'endorment : le premier appel peut prendre ~50 s.
  const timer = setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS)
  let res: Response
  try {
    res = await fetch(`${base}/api/v1${path}${qs ? `?${qs}` : ''}`, {
      method: opts.method ?? 'GET',
      headers,
      body: opts.body !== undefined ? JSON.stringify(opts.body) : undefined,
      signal: controller.signal,
    })
  } catch {
    if (controller.signal.aborted) {
      throw new ApiError(0, 'TIMEOUT', 'Le serveur met du temps à répondre (il se réveille peut-être). Réessayez dans quelques secondes.')
    }
    throw new ApiError(0, 'NETWORK', 'Connexion impossible. Vérifiez le réseau et réessayez.')
  } finally {
    clearTimeout(timer)
  }
  const data = await res.json().catch(() => null)
  if (!res.ok) {
    if (res.status === 401 && token && onUnauthorized) onUnauthorized()
    const err = data?.error
    const details = (err?.details ?? []).map((d: { message: string }) => d.message).join(' · ')
    throw new ApiError(res.status, err?.code ?? 'ERROR', [err?.message ?? `Erreur ${res.status}`, details].filter(Boolean).join(' '))
  }
  return data as T
}

export const api = {
  login: (username: string, password: string) =>
    request<LoginResponse>(AUTH_URL, '/auth/login', { method: 'POST', body: { username, password } }),
  me: () => request<CurrentUser>(AUTH_URL, '/auth/me'),
  localities: (districtId?: string | null) =>
    request<Locality[]>(AUTH_URL, '/localities', { query: { district_id: districtId ?? undefined } }),
  syndromes: () => request<Syndrome[]>(AUTH_URL, '/syndromes'),

  orientationRules: () => request<OrientationRules>(SURVEILLANCE_URL, '/orientation/rules'),
  createReport: (body: ReportInput) => request<ReportCreated>(SURVEILLANCE_URL, '/reports', { method: 'POST', body }),
  reports: (page = 1) => request<Page<Report>>(SURVEILLANCE_URL, '/reports', { query: { page, page_size: 20 } }),
  preventionMessages: (localityId: string) =>
    request<Page<PreventionMessage>>(SURVEILLANCE_URL, '/prevention/messages', { query: { locality_id: localityId } }),
}

export function errorText(err: unknown) {
  return err instanceof Error ? err.message : 'Erreur inattendue.'
}
