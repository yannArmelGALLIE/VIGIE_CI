import type { AlertStatus, MessageStatus, Role, VigilanceLevel } from '../api/types'

export const ROLE_LABELS: Record<Role, string> = {
  asc: 'Agent de santé communautaire',
  supervisor: 'Superviseur de district',
  admin: 'Administrateur',
}

export const VIGILANCE_LABELS: Record<VigilanceLevel, string> = {
  low: 'Faible',
  moderate: 'Modérée',
  high: 'Élevée',
}

export const ALERT_STATUS_LABELS: Record<AlertStatus, string> = {
  pending: 'En attente',
  validated: 'Validée',
  rejected: 'Rejetée',
  closed: 'Clôturée',
}

export const MESSAGE_STATUS_LABELS: Record<MessageStatus, string> = {
  draft: 'Brouillon',
  published: 'Publié',
  archived: 'Archivé',
}

export const SOURCE_LABELS: Record<string, string> = { citizen: 'Citoyen', asc: 'ASC' }

export const SEX_LABELS: Record<string, string> = { male: 'Homme', female: 'Femme', unspecified: 'Non précisé' }

export const AGE_GROUPS = ['0-4', '5-14', '15-24', '25-44', '45-64', '65+']

const dateFmt = new Intl.DateTimeFormat('fr-FR', { day: '2-digit', month: 'short', year: 'numeric', timeZone: 'UTC' })
const dateTimeFmt = new Intl.DateTimeFormat('fr-FR', { dateStyle: 'short', timeStyle: 'short', timeZone: 'UTC' })

/** Date `YYYY-MM-DD` (UTC) → « 05 déc. 2026 ». */
export function fmtDate(value: string | null | undefined) {
  if (!value) return '—'
  return dateFmt.format(new Date(value.length === 10 ? `${value}T00:00:00Z` : value))
}

/** Timestamp ISO → « 05/12/2026 10:30 UTC ». */
const dayMonthFmt = new Intl.DateTimeFormat('fr-FR', { day: 'numeric', month: 'long', timeZone: 'UTC' })
const dayMonthYearFmt = new Intl.DateTimeFormat('fr-FR', { day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC' })

/** Deux dates `YYYY-MM-DD` → « du 28 novembre au 4 décembre » (année ajoutée si elles diffèrent). */
export function fmtPeriod(start: string | null | undefined, end: string | null | undefined) {
  if (!start || !end) return '—'
  const a = new Date(`${start.slice(0, 10)}T00:00:00Z`)
  const b = new Date(`${end.slice(0, 10)}T00:00:00Z`)
  const f = a.getUTCFullYear() === b.getUTCFullYear() ? dayMonthFmt : dayMonthYearFmt
  return `du ${f.format(a)} au ${f.format(b)}`
}

export function fmtDateTime(value: string | null | undefined) {
  if (!value) return '—'
  return `${dateTimeFmt.format(new Date(value))} UTC`
}

export function isoDay(d: Date) {
  return d.toISOString().slice(0, 10)
}

export function daysAgo(n: number) {
  const d = new Date()
  d.setUTCDate(d.getUTCDate() - n)
  return isoDay(d)
}
