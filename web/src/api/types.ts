// Types alignés sur API_CONTRACT.md et DATABASE_SCHEMA.md (valeurs JSON en anglais).

export type Role = 'asc' | 'supervisor' | 'admin'
export type VigilanceLevel = 'low' | 'moderate' | 'high'
export type AlertStatus = 'pending' | 'validated' | 'rejected' | 'closed'
export type MessageStatus = 'draft' | 'published' | 'archived'
export type ReportSource = 'citizen' | 'asc'

export interface Page<T> {
  items: T[]
  total: number
  page: number
  page_size: number
  total_pages: number
}

export interface ApiErrorBody {
  error: { code: string; message: string; details: { field: string | null; message: string }[] }
}

// ----- Auth -----
export interface CurrentUser {
  id: string
  username: string
  full_name: string
  role: Role
  district_id: string | null
  locality_id: string | null
}

export interface LoginResponse {
  access_token: string
  token_type: 'bearer'
  expires_in: number
  user: CurrentUser
}

export interface User extends CurrentUser {
  is_active: boolean
  created_at: string
  updated_at: string
}

export interface UserInput {
  username?: string
  full_name?: string
  password?: string
  role?: Role
  district_id?: string | null
  locality_id?: string | null
  is_active?: boolean
}

export interface District {
  id: string
  name: string
  is_active: boolean
}

export interface Locality {
  id: string
  district_id: string
  name: string
  latitude: number | null
  longitude: number | null
  is_active: boolean
}

export interface Syndrome {
  id: string
  code: string
  name: string
  description: string | null
  is_active: boolean
}

// ----- Surveillance -----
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
  source: ReportSource
  created_at: string
}

/** Question de gravité publiée par GET /orientation/rules (champs utilisés ici). */
export interface OrientationQuestion {
  key: string
  label: string
  syndrome_codes?: string[]
}

export interface OrientationRules {
  version: string
  questions: OrientationQuestion[]
  disclaimer?: string
}

export interface DashboardSummary {
  total_reports: number
  total_symptomatic_people_reported: number
  localities_count: number
  pending_alerts: number
  validated_alerts: number
  high_vigilance_reports: number
}

export interface TimeseriesPoint {
  date: string
  reports_count: number
}

export interface LocalityStat {
  locality_id: string
  name: string
  latitude?: number | null
  longitude?: number | null
  reports_count: number
  symptomatic_people_reported: number
}

export interface SyndromeStat {
  syndrome_id: string
  code: string
  name: string
  reports_count: number
}

export interface AlertMetrics {
  recent_count: number
  reference_count: number
  reference_average: number
  multiplier: number
  minimum_reports: number
  threshold: number
  window_days: number
  reference_periods: number
  recent_start_date: string
  recent_end_date: string
  reference_start_date: string
  reference_end_date: string
  increase_ratio: number | null
}

export interface Alert {
  id: string
  locality: { id: string; name: string }
  syndrome: { id: string; name: string }
  status: AlertStatus
  metrics: AlertMetrics
  detected_at: string
}

export interface AlertHistoryEntry {
  id: string
  alert_id: string
  previous_status: AlertStatus | null
  new_status: AlertStatus
  comment: string
  changed_by: string | null
  created_at: string
}

export interface AlertSettings {
  district_id: string
  window_days: number
  reference_periods: number
  multiplier: number
  minimum_reports: number
  updated_at: string
}

export interface EvaluateResult {
  evaluated_pairs: number
  created_alerts: number
  evaluated_at: string
}

export interface PreventionMessage {
  id: string
  title: string
  content: string
  syndrome_id: string
  alert_id: string | null
  source_url: string | null
  published_at: string | null
  locality_ids: string[]
  status: MessageStatus
  created_at: string
  updated_at: string
  created_by: string
  published_by: string | null
  is_priority?: boolean
}

export interface MessageInput {
  title?: string
  content?: string
  syndrome_id?: string
  locality_ids?: string[]
  alert_id?: string | null
  source_url?: string | null
  status?: MessageStatus
}
