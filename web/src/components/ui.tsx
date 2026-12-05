import type { ReactNode } from 'react'
import { ApiError, errorMessage } from '../api/client'

export function PageHeader({ title, subtitle, actions }: { title: string; subtitle?: ReactNode; actions?: ReactNode }) {
  return (
    <header className="page-header">
      <div>
        <h1>{title}</h1>
        {subtitle && <p className="muted">{subtitle}</p>}
      </div>
      {actions && <div className="actions">{actions}</div>}
    </header>
  )
}

export function Notice({ kind = 'error', children }: { kind?: 'error' | 'success' | 'info' | 'warning'; children: ReactNode }) {
  return (
    <div className={`notice ${kind}`} role={kind === 'error' ? 'alert' : 'status'}>
      {children}
    </div>
  )
}

export type Tone = 'neutral' | 'ok' | 'off' | 'info' | 'warn' | 'danger'

export function Badge({ tone = 'neutral', children }: { tone?: Tone; children: ReactNode }) {
  return <span className={`badge ${tone}`}>{children}</span>
}

export function Modal({ title, onClose, children }: { title: string; onClose: () => void; children: ReactNode }) {
  return (
    <div className="modal-backdrop" onMouseDown={onClose}>
      <div className="modal" role="dialog" aria-modal="true" aria-label={title} onMouseDown={(e) => e.stopPropagation()}>
        <div className="modal-head">
          <h2>{title}</h2>
          <button type="button" className="btn ghost small" onClick={onClose} aria-label="Fermer">
            ✕
          </button>
        </div>
        {children}
      </div>
    </div>
  )
}

export function Field({ label, children, hint }: { label: string; children: ReactNode; hint?: ReactNode }) {
  return (
    <label className="field">
      <span>{label}</span>
      {children}
      {hint && <small className="muted">{hint}</small>}
    </label>
  )
}

/** Affiche l'erreur d'un appel API ; message dédié si le service n'est pas démarré. */
export function LoadError({ error, service, onRetry }: { error: ApiError | null; service?: string; onRetry?: () => void }) {
  if (!error) return null
  return (
    <Notice kind={error.unreachable ? 'warning' : 'error'}>
      {error.unreachable ? (
        <>
          <strong>Service {service ?? ''} injoignable.</strong> Vérifiez qu’il est démarré
          {service === 'Surveillance' ? ' (port 8002)' : service === 'Auth' ? ' (port 8001)' : ''}.
        </>
      ) : (
        errorMessage(error)
      )}
      {onRetry && (
        <button type="button" className="btn ghost small" onClick={onRetry}>
          Réessayer
        </button>
      )}
    </Notice>
  )
}

export function Loading() {
  return <p className="muted loading">Chargement…</p>
}

export function Empty({ children }: { children: ReactNode }) {
  return <div className="empty">{children}</div>
}

export function Pagination({ page, totalPages, onChange }: { page: number; totalPages: number; onChange: (p: number) => void }) {
  if (totalPages <= 1) return null
  return (
    <nav className="pagination" aria-label="Pagination">
      <button type="button" className="btn ghost small" disabled={page <= 1} onClick={() => onChange(page - 1)}>
        ← Précédent
      </button>
      <span className="muted">
        Page {page} / {totalPages}
      </span>
      <button type="button" className="btn ghost small" disabled={page >= totalPages} onClick={() => onChange(page + 1)}>
        Suivant →
      </button>
    </nav>
  )
}

export function Stat({ label, value, tone, hint }: { label: string; value: ReactNode; tone?: Tone; hint?: string }) {
  return (
    <div className={`stat ${tone ?? ''}`}>
      <span className="stat-label">{label}</span>
      <strong className="stat-value">{value}</strong>
      {hint && <small className="muted">{hint}</small>}
    </div>
  )
}
