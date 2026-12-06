// P-B6 : export des signalements filtrés (CSV) et impression / PDF du tableau de bord.
import { api } from '../api/client'
import type { Report } from '../api/types'
import { SEX_LABELS, SOURCE_LABELS, VIGILANCE_LABELS } from './labels'

type Query = Record<string, string | number | undefined>

/** Récupère toutes les pages de signalements pour les filtres donnés. */
export async function fetchAllReports(query: Query) {
  const out: Report[] = []
  for (let page = 1; page < 200; page++) {
    const res = await api.reports({ ...query, page, page_size: 100 })
    out.push(...res.items)
    if (page >= res.total_pages) break
  }
  return out
}

const cell = (v: unknown) => {
  const s = String(v ?? '')
  return /[";\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s
}

/** CSV au format français (séparateur « ; », BOM UTF-8 pour Excel). Aucune donnée identifiante. */
/** « libellé : Oui | libellé : Non » ; une clé sans libellé connu est gardée telle quelle. */
export function severityText(answers: Report['severity_answers'] | null | undefined, label: (key: string) => string = (k) => k) {
  return Object.entries(answers ?? {}).map(([k, v]) => `${label(k)} : ${v ? 'Oui' : 'Non'}`).join(' | ')
}

export function reportsCsv(
  rows: Report[],
  names: { locality: (id: string) => string; syndrome: (id: string) => string; severity?: (key: string) => string },
) {
  const head = ['reçu_le', 'localité', 'syndrome', 'début_des_signes', 'tranche_âge', 'sexe', 'personnes_foyer', 'vigilance', 'source', 'signes_de_gravité']
  const lines = rows.map((r) => [
    r.created_at, names.locality(r.locality_id), names.syndrome(r.syndrome_id), r.onset_date, r.age_group,
    SEX_LABELS[r.sex] ?? r.sex, r.household_count, VIGILANCE_LABELS[r.vigilance_level], SOURCE_LABELS[r.source] ?? r.source,
    severityText(r.severity_answers, names.severity),
  ].map(cell).join(';'))
  return `﻿${[head.join(';'), ...lines].join('\r\n')}`
}

export function download(filename: string, content: string, type = 'text/csv;charset=utf-8') {
  const url = URL.createObjectURL(new Blob([content], { type }))
  const a = document.createElement('a')
  a.href = url
  a.download = filename
  document.body.appendChild(a)
  a.click()
  a.remove()
  setTimeout(() => URL.revokeObjectURL(url), 1000)
}
