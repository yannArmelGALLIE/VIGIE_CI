import { useState, type FormEvent } from 'react'
import { Link, useParams } from 'react-router-dom'
import { api, errorMessage } from '../../api/client'
import type { Alert, AlertStatus } from '../../api/types'
import { Badge, Field, LoadError, Loading, Notice, PageHeader } from '../../components/ui'
import { LIVE_MS, useAsync } from '../../lib/hooks'
import { ALERT_STATUS_LABELS, fmtDate, fmtDateTime, fmtPeriod } from '../../lib/labels'
import { STATUS_TONE } from './Alerts'

// Transitions autorisées (API_CONTRACT.md §7).
const TRANSITIONS: Record<AlertStatus, { to: AlertStatus; label: string; kind: string }[]> = {
  pending: [
    { to: 'validated', label: 'Valider l’alerte', kind: 'primary' },
    { to: 'rejected', label: 'Rejeter (fausse alerte)', kind: 'danger' },
  ],
  validated: [{ to: 'closed', label: 'Clôturer l’alerte', kind: 'primary' }],
  rejected: [],
  closed: [],
}

const num = (n: number | null | undefined) => (n == null ? '—' : n.toLocaleString('fr-FR', { maximumFractionDigits: 2 }))

export function AlertDetail() {
  const { id = '' } = useParams()
  const alert = useAsync(() => api.alert(id), [id], { live: LIVE_MS })
  const history = useAsync(() => api.alertHistory(id), [id], { live: LIVE_MS })

  return (
    <>
      <p><Link to="/supervision/alertes">← Toutes les alertes</Link></p>
      <LoadError error={alert.error} service="Surveillance" onRetry={alert.reload} />
      {alert.loading && !alert.data ? <Loading /> : alert.data && (
        <>
          <PageHeader
            title={`${alert.data.syndrome.name} — ${alert.data.locality.name}`}
            subtitle={<>Foyer observé <strong>{fmtPeriod(alert.data.metrics.recent_start_date, alert.data.metrics.recent_end_date)}</strong> · <span className="muted">détectée le {fmtDateTime(alert.data.detected_at)}</span> · <Badge tone={STATUS_TONE[alert.data.status]}>{ALERT_STATUS_LABELS[alert.data.status]}</Badge></>}
          />
          <Justification alert={alert.data} />
          <Decision alert={alert.data} onDone={() => { alert.reload(); history.reload() }} />
          {alert.data.status === 'validated' && (
            <Notice kind="info">
              Alerte validée : vous pouvez <Link to={`/supervision/messages?alert=${alert.data.id}`}>publier un message de prévention ciblé</Link>.
              Il apparaîtra en tête du fil des citoyens de {alert.data.locality.name}.
            </Notice>
          )}
        </>
      )}
      <section className="card">
        <h2>Historique</h2>
        <LoadError error={history.error} service="Surveillance" />
        {history.data && (
          <ol className="timeline">
            {history.data.items.map((h) => (
              <li key={h.id}>
                <span className="muted">{fmtDateTime(h.created_at)}</span>
                <strong>
                  {h.previous_status ? `${ALERT_STATUS_LABELS[h.previous_status]} → ` : 'Création · '}
                  {ALERT_STATUS_LABELS[h.new_status]}
                </strong>
                <span>{h.comment}</span>
                <small className="muted">{h.changed_by ? 'Décision du superviseur' : 'Détection automatique'}</small>
              </li>
            ))}
          </ol>
        )}
      </section>
    </>
  )
}

/** Justification chiffrée : les valeurs exactes du déclenchement (P-O4). */
function Justification({ alert }: { alert: Alert }) {
  const m = alert.metrics
  return (
    <section className="card">
      <h2>Pourquoi cette alerte ?</h2>
      <div className="justif">
        <div className="justif-box">
          <span className="muted">Fenêtre récente ({m.window_days} j)</span>
          <small>{fmtDate(m.recent_start_date)} → {fmtDate(m.recent_end_date)}</small>
          <strong>{m.recent_count} signalements</strong>
        </div>
        <div className="justif-box">
          <span className="muted">Référence ({m.reference_periods} × {m.window_days} j)</span>
          <small>{fmtDate(m.reference_start_date)} → {fmtDate(m.reference_end_date)}</small>
          <strong>{m.reference_count} signalements</strong>
          <small>Moyenne : {num(m.reference_average)} par fenêtre</small>
        </div>
        <div className="justif-box accent">
          <span className="muted">Seuil appliqué</span>
          <small>max({m.minimum_reports} ; {num(m.multiplier)} × {num(m.reference_average)})</small>
          <strong>{num(m.threshold)}</strong>
        </div>
      </div>
      <p>
        <strong>{m.recent_count} ≥ {num(m.threshold)}</strong> → seuil atteint.
        {m.increase_ratio != null && <> Hausse : × {num(m.increase_ratio)} par rapport à la moyenne de référence.</>}
      </p>
      <p className="muted small">Valeurs figées au moment du déclenchement : un changement ultérieur des paramètres ne les modifie pas.</p>
    </section>
  )
}

function Decision({ alert, onDone }: { alert: Alert; onDone: () => void }) {
  const [comment, setComment] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const options = TRANSITIONS[alert.status]
  if (options.length === 0) return null

  async function decide(e: FormEvent, to: AlertStatus) {
    e.preventDefault()
    if (!comment.trim()) {
      setError('Un commentaire est obligatoire pour toute décision.')
      return
    }
    setBusy(true)
    setError(null)
    try {
      await api.setAlertStatus(alert.id, to, comment.trim())
      setComment('')
      onDone()
    } catch (err) {
      setError(errorMessage(err))
    } finally {
      setBusy(false)
    }
  }

  return (
    <section className="card">
      <h2>Décision</h2>
      {error && <Notice>{error}</Notice>}
      <form className="form" onSubmit={(e) => e.preventDefault()}>
        <Field label="Commentaire (obligatoire)">
          <textarea rows={3} value={comment} onChange={(e) => setComment(e.target.value)}
            placeholder="Ex. : signal examiné avec l’équipe du centre de santé, investigation lancée." />
        </Field>
        <div className="form-actions">
          {options.map((o) => (
            <button key={o.to} type="button" className={`btn ${o.kind}`} disabled={busy} onClick={(e) => decide(e, o.to)}>
              {o.label}
            </button>
          ))}
        </div>
      </form>
    </section>
  )
}
