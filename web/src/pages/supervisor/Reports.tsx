import { useState } from 'react'
import { Download } from 'lucide-react'
import { download, fetchAllReports, reportsCsv } from '../../lib/export'
import { api } from '../../api/client'
import type { VigilanceLevel } from '../../api/types'
import { useAuth } from '../../auth/AuthContext'
import { Badge, Empty, LoadError, Loading, PageHeader, Pagination } from '../../components/ui'
import { LIVE_MS, useAsync, useReferentials, useSeverityLabels } from '../../lib/hooks'
import { daysAgo, fmtDate, fmtDateTime, SEX_LABELS, SOURCE_LABELS, VIGILANCE_LABELS } from '../../lib/labels'
import { FilterBar, type Filters } from './Dashboard'

export const VIGILANCE_TONE = { low: 'ok', moderate: 'warn', high: 'danger' } as const

export function Reports() {
  const { user } = useAuth()
  const refs = useReferentials({ districtId: user?.district_id })
  const severityLabel = useSeverityLabels()
  const [filters, setFilters] = useState<Filters>({ locality_id: '', syndrome_id: '', start_date: daysAgo(29), end_date: daysAgo(0) })
  const [vigilance, setVigilance] = useState<VigilanceLevel | ''>('')
  const [source, setSource] = useState('')
  const [page, setPage] = useState(1)
  const list = useAsync(
    () => api.reports({ ...filters, vigilance_level: vigilance, source, page, page_size: 20 }),
    [JSON.stringify(filters), vigilance, source, page],
    { live: LIVE_MS },
  )

  const [exporting, setExporting] = useState(false)
  // P-B6 : export de tous les signalements filtrés (toutes les pages).
  async function exportCsv() {
    setExporting(true)
    try {
      const rows = await fetchAllReports({ ...filters, vigilance_level: vigilance || undefined, source: source || undefined })
      download(`signalements_${filters.start_date}_${filters.end_date}.csv`, reportsCsv(rows, { locality: refs.localityName, syndrome: refs.syndromeName, severity: severityLabel }))
    } catch {
      window.alert('Export impossible : service Surveillance injoignable.')
    } finally {
      setExporting(false)
    }
  }

  return (
    <>
      <PageHeader
        title="Signalements"
        subtitle="Aucune donnée identifiante du déclarant n’est collectée."
        actions={<button className="btn ghost" onClick={exportCsv} disabled={exporting}><Download size={16} /> {exporting ? 'Export…' : 'Exporter CSV'}</button>}
      />
      <FilterBar value={filters} onChange={(f) => { setFilters(f); setPage(1) }} refs={refs} />
      <div className="filters">
        <select value={vigilance} onChange={(e) => { setVigilance(e.target.value as VigilanceLevel | ''); setPage(1) }} aria-label="Vigilance">
          <option value="">Toutes vigilances</option>
          {(Object.keys(VIGILANCE_LABELS) as VigilanceLevel[]).map((v) => <option key={v} value={v}>{VIGILANCE_LABELS[v]}</option>)}
        </select>
        <select value={source} onChange={(e) => { setSource(e.target.value); setPage(1) }} aria-label="Source">
          <option value="">Toutes sources</option>
          <option value="citizen">Citoyen</option>
          <option value="asc">ASC</option>
        </select>
      </div>
      <LoadError error={list.error} service="Surveillance" onRetry={list.reload} />
      {list.loading && !list.data ? <Loading /> : list.data && list.data.items.length === 0 ? (
        <Empty>Aucun signalement sur ces critères.</Empty>
      ) : list.data && (
        <>
          <p className="muted">{list.data.total} signalement(s)</p>
          <table className="table">
            <thead>
              <tr><th>Reçu le</th><th>Localité</th><th>Syndrome</th><th>Début</th><th>Âge</th><th>Sexe</th><th>Foyer</th><th>Signes de gravité</th><th>Vigilance</th><th>Source</th></tr>
            </thead>
            <tbody>
              {list.data.items.map((r) => (
                <tr key={r.id}>
                  <td className="muted">{fmtDateTime(r.created_at)}</td>
                  <td>{refs.localityName(r.locality_id)}</td>
                  <td>{refs.syndromeName(r.syndrome_id)}</td>
                  <td>{fmtDate(r.onset_date)}</td>
                  <td>{r.age_group}</td>
                  <td>{SEX_LABELS[r.sex] ?? r.sex}</td>
                  <td>{r.household_count}</td>
                  <td><SeverityAnswers answers={r.severity_answers} label={severityLabel} /></td>
                  <td><Badge tone={VIGILANCE_TONE[r.vigilance_level]}>{VIGILANCE_LABELS[r.vigilance_level]}</Badge></td>
                  <td>{SOURCE_LABELS[r.source] ?? r.source}</td>
                </tr>
              ))}
            </tbody>
          </table>
          <Pagination page={list.data.page} totalPages={list.data.total_pages} onChange={setPage} />
        </>
      )}
    </>
  )
}

/** Réponses aux questions de gravité, avec leur libellé (clé brute si le libellé est inconnu). */
function SeverityAnswers({ answers, label }: { answers: Record<string, boolean> | null | undefined; label: (key: string) => string }) {
  const entries = Object.entries(answers ?? {})
  if (entries.length === 0) return <span className="muted">—</span>
  const yes = entries.filter(([, v]) => v).length
  return (
    <details className="severity">
      <summary>{yes === 0 ? 'Aucun signe' : `${yes} signe(s) sur ${entries.length}`}</summary>
      <ul>
        {entries.map(([k, v]) => (
          <li key={k} className={v ? 'yes' : undefined}>{label(k)} : <strong>{v ? 'Oui' : 'Non'}</strong></li>
        ))}
      </ul>
    </details>
  )
}
