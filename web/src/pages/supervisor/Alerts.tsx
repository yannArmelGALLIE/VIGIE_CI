import { useState } from 'react'
import { Link } from 'react-router-dom'
import { api, errorMessage } from '../../api/client'
import type { AlertStatus } from '../../api/types'
import { Badge, Empty, LoadError, Loading, Notice, PageHeader, Pagination, type Tone } from '../../components/ui'
import { LIVE_MS, useAsync } from '../../lib/hooks'
import { ALERT_STATUS_LABELS, fmtDateTime, fmtPeriod } from '../../lib/labels'

export const STATUS_TONE: Record<AlertStatus, Tone> = { pending: 'warn', validated: 'danger', rejected: 'off', closed: 'neutral' }

const STATUSES: AlertStatus[] = ['pending', 'validated', 'rejected', 'closed']

export function Alerts() {
  // Toutes les alertes par défaut : une alerte validée est traitée, pas disparue.
  const [status, setStatus] = useState<AlertStatus | ''>('')
  const [page, setPage] = useState(1)
  const [info, setInfo] = useState<{ kind: 'info' | 'error'; text: string } | null>(null)
  const [running, setRunning] = useState(false)
  const list = useAsync(() => api.alerts({ status, page, page_size: 20 }), [status, page], { live: LIVE_MS })
  // Compteur par statut (une requête légère par statut).
  const counts = useAsync(async () => {
    const totals = await Promise.all(STATUSES.map((s) => api.alerts({ status: s, page_size: 1 }).then((p) => p.total)))
    return Object.fromEntries(STATUSES.map((s, i) => [s, totals[i]])) as Record<AlertStatus, number>
  }, [], { live: LIVE_MS })

  async function evaluate() {
    setInfo(null)
    setRunning(true)
    try {
      const r = await api.evaluateAlerts()
      const at = fmtDateTime(r.evaluated_at)
      setInfo({
        kind: 'info',
        text: r.created_alerts === 0
          ? `Aucun foyer détecté sur ce district : aucun couple localité–syndrome ne franchit le seuil (${r.evaluated_pairs} couples évalués, ${at}).`
          : `${r.created_alerts} nouvelle(s) alerte(s) sur ${r.evaluated_pairs} couples localité–syndrome évalués (${at}).`,
      })
      list.reload()
      counts.reload()
    } catch (e) {
      setInfo({ kind: 'error', text: errorMessage(e) })
    } finally {
      setRunning(false)
    }
  }
  const total = counts.data ? STATUSES.reduce((n, s) => n + counts.data![s], 0) : null

  return (
    <>
      <PageHeader
        title="Alertes"
        subtitle="Une alerte est un signal statistique à examiner, pas une confirmation d’épidémie. Elle naît uniquement du calcul : lancez la détection après l’arrivée de nouveaux signalements."
        actions={<button className="btn primary" onClick={evaluate} disabled={running}>{running ? 'Détection en cours…' : 'Lancer la détection'}</button>}
      />
      {info && <Notice kind={info.kind}>{info.text}</Notice>}
      <div className="tabs" role="tablist">
        {(['', ...STATUSES] as const).map((s) => (
          <button key={s || 'all'} role="tab" aria-selected={status === s} className={status === s ? 'active' : ''}
            onClick={() => { setStatus(s); setPage(1) }}>
            {s ? ALERT_STATUS_LABELS[s] : 'Toutes'}
            {(s ? counts.data?.[s] : total) != null && <span className="tab-count">{s ? counts.data![s] : total}</span>}
          </button>
        ))}
      </div>
      <LoadError error={list.error} service="Surveillance" onRetry={list.reload} />
      {list.loading && !list.data ? <Loading /> : list.data && list.data.items.length === 0 ? (
        <Empty>Aucune alerte dans cette catégorie.</Empty>
      ) : list.data && (
        <>
          <table className="table">
            <thead>
              <tr><th>Foyer observé</th><th>Localité</th><th>Syndrome</th><th>Récents</th><th>Seuil</th><th>Hausse</th><th>Statut</th><th /></tr>
            </thead>
            <tbody>
              {list.data.items.map((a) => (
                <tr key={a.id}>
                  <td>
                    <strong>{fmtPeriod(a.metrics.recent_start_date, a.metrics.recent_end_date)}</strong>
                    <div className="muted small">Détectée le {fmtDateTime(a.detected_at)}</div>
                  </td>
                  <td><strong>{a.locality.name}</strong></td>
                  <td>{a.syndrome.name}</td>
                  <td>{a.metrics.recent_count}</td>
                  <td>{a.metrics.threshold}</td>
                  <td>{a.metrics.increase_ratio != null ? `× ${a.metrics.increase_ratio.toLocaleString('fr-FR')}` : '—'}</td>
                  <td><Badge tone={STATUS_TONE[a.status]}>{ALERT_STATUS_LABELS[a.status]}</Badge></td>
                  <td><Link className="btn ghost small" to={`/supervision/alertes/${a.id}`}>Examiner</Link></td>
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
