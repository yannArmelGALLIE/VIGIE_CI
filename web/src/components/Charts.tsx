// Graphiques SVG sans dépendance externe (fonctionnement hors Internet).
import type { LocalityStat, TimeseriesPoint } from '../api/types'
import { fmtDate } from '../lib/labels'

export function DailyChart({ points, className = '', height = 220 }: { points: TimeseriesPoint[]; className?: string; height?: number }) {
  if (points.length === 0) return <p className="muted">Aucune donnée sur la période.</p>
  const W = 720
  const H = height
  const pad = { l: 36, r: 12, t: 12, b: 28 }
  const max = Math.max(1, ...points.map((p) => p.reports_count))
  const step = (W - pad.l - pad.r) / Math.max(1, points.length - 1)
  const x = (i: number) => pad.l + i * step
  const y = (v: number) => H - pad.b - (v / max) * (H - pad.t - pad.b)
  const line = points.map((p, i) => `${i === 0 ? 'M' : 'L'}${x(i).toFixed(1)},${y(p.reports_count).toFixed(1)}`).join(' ')
  const area = `${line} L${x(points.length - 1)},${H - pad.b} L${x(0)},${H - pad.b} Z`
  const ticks = [0, Math.round(max / 2), max]
  const labelEvery = Math.ceil(points.length / 6)

  return (
    <svg className={`chart ${className}`} viewBox={`0 0 ${W} ${H}`} role="img" aria-label="Signalements par jour">
      {ticks.map((t) => (
        <g key={t}>
          <line x1={pad.l} x2={W - pad.r} y1={y(t)} y2={y(t)} className="grid" />
          <text x={pad.l - 6} y={y(t) + 4} textAnchor="end" className="axis">
            {t}
          </text>
        </g>
      ))}
      <path d={area} className="area" />
      <path d={line} className="line" />
      {points.map((p, i) => (
        <g key={p.date}>
          <circle cx={x(i)} cy={y(p.reports_count)} r={2.5} className="dot">
            <title>
              {fmtDate(p.date)} : {p.reports_count} signalement(s)
            </title>
          </circle>
          {i % labelEvery === 0 && (
            <text x={x(i)} y={H - 8} textAnchor="middle" className="axis">
              {p.date.slice(8, 10)}/{p.date.slice(5, 7)}
            </text>
          )}
        </g>
      ))}
    </svg>
  )
}

export function BarList({ rows }: { rows: { key: string; label: string; value: number; hint?: string }[] }) {
  if (rows.length === 0) return <p className="muted">Aucune donnée sur la période.</p>
  const max = Math.max(1, ...rows.map((r) => r.value))
  return (
    <ul className="barlist">
      {rows.map((r, i) => (
        <li key={r.key} className={i === 0 ? 'top' : ''}>
          <span className="barlist-label">{r.label}</span>
          <span className="barlist-track">
            <span className="barlist-fill" style={{ width: `${(r.value / max) * 100}%` }} />
          </span>
          <span className="barlist-value">
            {r.value}
            {r.hint && <small className="muted"> {r.hint}</small>}
          </span>
        </li>
      ))}
    </ul>
  )
}

export function localityRows(stats: LocalityStat[]) {
  return stats.map((s) => ({
    key: s.locality_id,
    label: s.name,
    value: s.reports_count,
    hint: `(${s.symptomatic_people_reported} pers.)`,
  }))
}

/** Jauge en demi-cercle (part de value sur total). */
export function Gauge({ value, total, label = 'signalements', ariaLabel }: { value: number; total: number; label?: string; ariaLabel?: string }) {
  const pct = total ? Math.round((value / total) * 100) : 0
  const arc = 'M20 100 A80 80 0 0 1 180 100'
  return (
    <div className="gauge">
      <svg viewBox="0 0 200 118" role="img" aria-label={ariaLabel ?? `${pct} %`}>
        <path d={arc} pathLength={100} fill="none" stroke="var(--surface-3)" strokeWidth={22} strokeDasharray="1.6 0.9" />
        <path d={arc} pathLength={100} fill="none" stroke="var(--accent)" strokeWidth={22} strokeDasharray={`${pct} 100`} />
        <text x={100} y={92} className="gauge-value">{pct} %</text>
        <text x={100} y={110} className="gauge-sub">{value} sur {total} {label}</text>
      </svg>
    </div>
  )
}
