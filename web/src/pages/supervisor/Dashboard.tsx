import { lazy, Suspense, useState } from 'react'
import { Link } from 'react-router-dom'
import { api } from '../../api/client'
import type { Alert, SyndromeStat, TimeseriesPoint } from '../../api/types'
import { useAuth } from '../../auth/AuthContext'
import { BarList, DailyChart, Gauge, localityRows } from '../../components/Charts'
import { ArrowUpRight, ChevronRight, Download, Printer, RefreshCw, Sparkles } from 'lucide-react'
import { download, fetchAllReports, reportsCsv } from '../../lib/export'
import { LoadError, Loading } from '../../components/ui'
import { LIVE_MS, useAsync, useReferentials } from '../../lib/hooks'
import { ALERT_STATUS_LABELS, daysAgo, fmtPeriod } from '../../lib/labels'

// Carte Leaflet chargée à part : elle ne pèse pas sur le reste de l'application.
const LocalityMap = lazy(() => import('../../components/LocalityMap').then((m) => ({ default: m.LocalityMap })))

export interface Filters {
  locality_id: string
  syndrome_id: string
  start_date: string
  end_date: string
}

export function FilterBar({ value, onChange, refs }: {
  value: Filters
  onChange: (f: Filters) => void
  refs: ReturnType<typeof useReferentials>
}) {
  const set = (patch: Partial<Filters>) => onChange({ ...value, ...patch })
  return (
    <div className="filters">
      <select value={value.syndrome_id} onChange={(e) => set({ syndrome_id: e.target.value })} aria-label="Syndrome">
        <option value="">Tous les syndromes</option>
        {refs.syndromes.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
      </select>
      <select value={value.locality_id} onChange={(e) => set({ locality_id: e.target.value })} aria-label="Localité">
        <option value="">Toutes les localités</option>
        {refs.localities.map((l) => <option key={l.id} value={l.id}>{l.name}</option>)}
      </select>
      <label className="inline">
        Du <input type="date" value={value.start_date} max={value.end_date} onChange={(e) => set({ start_date: e.target.value })} />
      </label>
      <label className="inline">
        au <input type="date" value={value.end_date} min={value.start_date} onChange={(e) => set({ end_date: e.target.value })} />
      </label>
    </div>
  )
}

const PERIODS = [7, 30, 90] as const
const fr = (n: number, digits = 1) => n.toLocaleString('fr-FR', { maximumFractionDigits: digits })

/** Évolution des 7 derniers jours de la série par rapport aux 7 précédents. */
function weekTrend(points: TimeseriesPoint[] | null) {
  if (!points || points.length < 14) return null
  const sum = (arr: TimeseriesPoint[]) => arr.reduce((t, p) => t + p.reports_count, 0)
  const last = sum(points.slice(-7))
  const prev = sum(points.slice(-14, -7))
  if (prev === 0) return null
  return Math.round(((last - prev) / prev) * 100)
}

export function Dashboard() {
  const { user } = useAuth()
  const refs = useReferentials({ districtId: user?.district_id })
  // Période par défaut : J-29 à J, 30 jours calendaires (API_CONTRACT.md §5).
  const [filters, setFilters] = useState<Filters>({ locality_id: '', syndrome_id: '', start_date: daysAgo(29), end_date: daysAgo(0) })
  const query = { ...filters }
  const key = JSON.stringify(filters)

  // Données en direct : nouveaux signalements et alertes affichés sans recharger la page.
  const live = { live: LIVE_MS }
  const summary = useAsync(() => api.dashboardSummary(query), [key], live)
  const series = useAsync(() => api.dashboardTimeseries(query), [key], live)
  const byLocality = useAsync(() => api.dashboardLocalities(query), [key], live)
  const bySyndrome = useAsync(() => api.dashboardSyndromes(query), [key], live)
  const alerts = useAsync(() => api.alerts({ page_size: 50 }), [], live)
  // La carte garde toutes les localités visibles, même quand une localité est sélectionnée.
  const mapQuery = { ...filters, locality_id: '' }
  const mapStats = useAsync(() => api.dashboardLocalities(mapQuery), [JSON.stringify(mapQuery)], live)
  const error = summary.error ?? series.error ?? byLocality.error ?? bySyndrome.error ?? alerts.error
  const reloadAll = () => [summary, series, byLocality, bySyndrome, alerts].forEach((s) => s.reload())

  const activePeriod = filters.end_date === daysAgo(0)
    ? PERIODS.find((p) => filters.start_date === daysAgo(p - 1))
    : undefined
  const setPeriod = (p: number) => setFilters({ ...filters, start_date: daysAgo(p - 1), end_date: daysAgo(0) })

  const s = summary.data
  const trend = weekTrend(series.data)
  const top = byLocality.data?.[0]
  const active = (alerts.data?.items ?? []).filter((a) => a.status === 'pending' || a.status === 'validated')
  const topAlert = active.find((a) => a.locality.id === top?.locality_id) ?? active[0]
  const [exporting, setExporting] = useState(false)

  // P-B6 : export CSV des signalements correspondant aux filtres affichés.
  async function exportCsv() {
    setExporting(true)
    try {
      const rows = await fetchAllReports(query)
      download(`signalements_${filters.start_date}_${filters.end_date}.csv`, reportsCsv(rows, { locality: refs.localityName, syndrome: refs.syndromeName }))
    } catch {
      window.alert('Export impossible : service Surveillance injoignable.')
    } finally {
      setExporting(false)
    }
  }

  return (
    <>
      <div className="dash-head">
        <div>
          <h1>Tableau de bord</h1>
          <p className="muted">District : {refs.districtName(user?.district_id)} · Bonjour {user?.full_name.split(' ')[0]}</p>
        </div>
        <div className="head-actions no-print">
          <button className="btn ghost" onClick={exportCsv} disabled={exporting}><Download size={16} /> {exporting ? 'Export…' : 'CSV'}</button>
          <button className="btn ghost" onClick={() => window.print()} title="Imprimer ou enregistrer en PDF"><Printer size={16} /> PDF</button>
          <button className="btn ghost" onClick={reloadAll}><RefreshCw size={16} /> Actualiser</button>
        </div>
      </div>
      <FilterBar value={filters} onChange={setFilters} refs={refs} />
      <LoadError error={error} service="Surveillance" onRetry={reloadAll} />

      <section className="hero">
        <div className="balance">
          <div className="balance-top">
            <span>Signalements sur la période</span>
            {trend !== null && (
              <span className={`trend ${trend > 0 ? 'up' : trend < 0 ? 'down' : 'flat'}`} title="7 derniers jours comparés aux 7 précédents">
                {trend > 0 ? '▲' : trend < 0 ? '▼' : '='} {Math.abs(trend)} %
              </span>
            )}
          </div>
          <div className="balance-value">
            {s ? s.total_reports : '—'}
            <small>{s ? `${s.total_symptomatic_people_reported} pers. déclarées` : ''}</small>
          </div>
          <div className="tiles">
            <div className="tile"><span>Localités touchées</span><strong>{s?.localities_count ?? '—'}</strong></div>
            <div className="tile danger"><span>Vigilance élevée</span><strong>{s?.high_vigilance_reports ?? '—'}</strong></div>
            <div className="tile warn"><span>Alertes en attente</span><strong>{s?.pending_alerts ?? '—'}</strong></div>
            <div className="tile info"><span>Alertes validées</span><strong>{s?.validated_alerts ?? '—'}</strong></div>
          </div>
        </div>

        <div className="accent-card">
          <div className="accent-card-head">
            <div>
              <h2>Signalements par jour</h2>
              <div className="big">{series.data ? Math.max(0, ...series.data.map((p) => p.reports_count)) : '—'} <small style={{ fontSize: '0.9rem', fontWeight: 500, opacity: 0.85 }}>pic journalier</small></div>
            </div>
            <div className="seg" role="tablist" aria-label="Période">
              {PERIODS.map((p) => (
                <button key={p} role="tab" aria-selected={activePeriod === p} className={activePeriod === p ? 'active' : ''} onClick={() => setPeriod(p)}>
                  {p} j
                </button>
              ))}
            </div>
          </div>
          {series.loading && !series.data ? <Loading /> : series.data && <DailyChart points={series.data} className="on-accent" height={200} />}
        </div>
      </section>

      <div className="section-title">
        <h2>Alertes actives</h2>
        <Link to="/supervision/alertes">Tout voir <ChevronRight size={16} /></Link>
      </div>
      {alerts.data && active.length === 0 && <div className="empty">Aucune alerte en attente ou validée.</div>}
      <div className="watch">
        {active.slice(0, 4).map((a) => <AlertTile key={a.id} alert={a} />)}
      </div>

      <section className="trio" style={{ marginTop: '1rem' }}>
        <div className="card">
          <div className="card-head">
            <h2>Par syndrome</h2>
            <span className="muted small">signalements</span>
          </div>
          {bySyndrome.data && <SyndromeBars rows={bySyndrome.data} />}
        </div>

        <div className="card">
          <div className="card-head"><h2>Vigilance élevée</h2></div>
          {s && <Gauge value={s.high_vigilance_reports} total={s.total_reports} />}
          <div className="legend">
            <span><i style={{ background: 'var(--accent)' }} />Élevée</span>
            <span><i style={{ background: 'var(--surface-3)' }} />Autres</span>
          </div>
        </div>

        <div className="card insight">
          <div className="insight-icon"><Sparkles size={20} /></div>
          {top ? (
            <>
              <h3>{top.name} concentre {s?.total_reports ? Math.round((top.reports_count / s.total_reports) * 100) : 0} % des signalements</h3>
              <p>
                {top.reports_count} signalements et {top.symptomatic_people_reported} personnes déclarées sur la période.
                {topAlert && ` Alerte ${ALERT_STATUS_LABELS[topAlert.status].toLowerCase()} : ${topAlert.syndrome.name}.`}
              </p>
              <Link className="btn primary" to={topAlert ? `/supervision/alertes/${topAlert.id}` : '/supervision/signalements'}>
                {topAlert ? 'Examiner l’alerte' : 'Voir les signalements'} <ArrowUpRight size={16} />
              </Link>
            </>
          ) : (
            <p>Aucun signalement sur la période.</p>
          )}
        </div>
      </section>

      <section className="map-row">
        <div className="card">
          <div className="card-head"><h2>Carte des localités</h2><span className="muted small">période et syndrome filtrés</span></div>
          {mapStats.data && (
            <Suspense fallback={<Loading />}>
              <LocalityMap
                localities={refs.localities}
                stats={mapStats.data}
                alerts={alerts.data?.items ?? []}
                selected={filters.locality_id}
                onSelect={(id) => setFilters({ ...filters, locality_id: filters.locality_id === id ? '' : id })}
              />
            </Suspense>
          )}
        </div>
        <div className="card">
          <div className="card-head"><h2>Par localité</h2><span className="muted small">signalements (personnes déclarées)</span></div>
          {byLocality.loading && !byLocality.data ? <Loading /> : byLocality.data && <BarList rows={localityRows(byLocality.data)} />}
        </div>
      </section>
      <p className="muted small">Les volumes sont des déclarations communautaires, pas des cas confirmés. Cet outil ne pose pas de diagnostic.</p>
    </>
  )
}

function AlertTile({ alert }: { alert: Alert }) {
  const m = alert.metrics
  const code = alert.syndrome.name.slice(0, 2).toUpperCase()
  return (
    <Link to={`/supervision/alertes/${alert.id}`} className="watch-item">
      <span className={`watch-icon ${alert.status}`}>{code}</span>
      <div>
        <strong>{alert.locality.name}</strong>
        <small>{alert.syndrome.name} · {ALERT_STATUS_LABELS[alert.status]}</small>
        <small className="muted">{fmtPeriod(m.recent_start_date, m.recent_end_date)}</small>
      </div>
      <div className="watch-ratio">
        {m.recent_count}
        <small className="down">{m.increase_ratio !== null ? `× ${fr(m.increase_ratio)}` : `seuil ${fr(m.threshold)}`}</small>
      </div>
    </Link>
  )
}

function SyndromeBars({ rows }: { rows: SyndromeStat[] }) {
  if (rows.length === 0) return <p className="muted">Aucune donnée sur la période.</p>
  const sorted = [...rows].sort((a, b) => b.reports_count - a.reports_count)
  const max = Math.max(1, sorted[0].reports_count)
  return (
    <div className="vbars">
      {sorted.map((r, i) => (
        <div key={r.syndrome_id} className={`vbar ${i === 0 ? 'top' : i === 1 ? 'second' : ''}`}>
          <div className="vbar-track">
            <div className="vbar-fill" style={{ height: `${Math.max(14, (r.reports_count / max) * 100)}%` }}>{r.reports_count}</div>
          </div>
          <span className="vbar-label" title={r.name}>{r.name}</span>
        </div>
      ))}
    </div>
  )
}
