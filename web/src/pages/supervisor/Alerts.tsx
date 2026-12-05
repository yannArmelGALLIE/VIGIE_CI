import { useState } from 'react'
import { Link } from 'react-router-dom'
import { api, errorMessage } from '../../api/client'
import type { AlertStatus } from '../../api/types'
import { Badge, Empty, LoadError, Loading, Notice, PageHeader, Pagination, type Tone } from '../../components/ui'
import { LIVE_MS, useAsync } from '../../lib/hooks'
import { ALERT_STATUS_LABELS, fmtDateTime } from '../../lib/labels'

export const STATUS_TONE: Record<AlertStatus, Tone> = { pending: 'warn', validated: 'danger', rejected: 'off', closed: 'neutral' }

export function Alerts() {
  const [status, setStatus] = useState<AlertStatus | ''>('pending')
  const [page, setPage] = useState(1)
  const [info, setInfo] = useState<string | null>(null)
  const list = useAsync(() => api.alerts({ status, page, page_size: 20 }), [status, page], { live: LIVE_MS })

  async function evaluate() {
    setInfo(null)
    try {
      const r = await api.evaluateAlerts()
      setInfo(`${r.evaluated_pairs} couple(s) localité/syndrome évalué(s), ${r.created_alerts} nouvelle(s) alerte(s).`)
      list.reload()
    } catch (e) {
      setInfo(errorMessage(e))
    }
  }

  return (
    <>
      <PageHeader
        title="Alertes"
        subtitle="Une alerte est un signal statistique à examiner, pas une confirmation d’épidémie."
        actions={<button className="btn ghost" onClick={evaluate}>Réévaluer le district</button>}
      />
      {info && <Notice kind="info">{info}</Notice>}
      <div className="tabs" role="tablist">
        {(['pending', 'validated', 'closed', 'rejected', ''] as const).map((s) => (
          <button key={s || 'all'} role="tab" aria-selected={status === s} className={status === s ? 'active' : ''}
            onClick={() => { setStatus(s); setPage(1) }}>
            {s ? ALERT_STATUS_LABELS[s] : 'Toutes'}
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
              <tr><th>Détectée le</th><th>Localité</th><th>Syndrome</th><th>Récents</th><th>Seuil</th><th>Hausse</th><th>Statut</th><th /></tr>
            </thead>
            <tbody>
              {list.data.items.map((a) => (
                <tr key={a.id}>
                  <td className="muted">{fmtDateTime(a.detected_at)}</td>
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
