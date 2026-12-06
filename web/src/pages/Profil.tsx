// Page profil (superviseur / administrateur) : carte d'identité à gauche, indicateurs à droite.
import {
  Activity,
  BadgeCheck,
  BellRing,
  Building,
  ChevronRight,
  Clock,
  FileText,
  LayoutDashboard,
  LogOut,
  Map as MapIcon,
  MapPin,
  Megaphone,
  Moon,
  SlidersHorizontal,
  Trophy,
  UserRound,
  Users,
  type LucideIcon,
} from 'lucide-react'
import { useState, type ReactNode } from 'react'
import { Link } from 'react-router-dom'
import { api } from '../api/client'
import type { Alert, AlertStatus, CurrentUser, Role, User } from '../api/types'
import { useAuth } from '../auth/AuthContext'
import { Gauge } from '../components/Charts'
import { LoadError } from '../components/ui'
import { LIVE_MS, useAsync, useReferentials } from '../lib/hooks'
import { ALERT_STATUS_LABELS, ROLE_LABELS, daysAgo, fmtDate, fmtPeriod } from '../lib/labels'
import { ThemeSwitch } from '../components/ThemeToggle'

const LINKS: Record<'supervisor' | 'admin', { to: string; label: string; hint: string; icon: LucideIcon }[]> = {
  supervisor: [
    { to: '/supervision', label: 'Tableau de bord', hint: 'Vue d’ensemble du district', icon: LayoutDashboard },
    { to: '/supervision/alertes', label: 'Alertes', hint: 'Valider, rejeter, clôturer', icon: BellRing },
    { to: '/supervision/signalements', label: 'Signalements', hint: 'Déclarations du terrain', icon: FileText },
    { to: '/supervision/messages', label: 'Prévention', hint: 'Messages aux ASC', icon: Megaphone },
    { to: '/supervision/parametres', label: 'Règle d’alerte', hint: 'Fenêtre, multiplicateur, minimum', icon: SlidersHorizontal },
  ],
  admin: [
    { to: '/admin/comptes', label: 'Comptes', hint: 'Créer, modifier, désactiver', icon: Users },
    { to: '/admin/districts', label: 'Districts', hint: 'Référentiel des districts', icon: Building },
    { to: '/admin/localites', label: 'Localités', hint: 'Référentiel des localités', icon: MapIcon },
    { to: '/admin/syndromes', label: 'Syndromes', hint: 'Syndromes surveillés', icon: Activity },
  ],
}

function initials(name: string) {
  return name.split(/\s+/).filter(Boolean).slice(0, 2).map((w) => w[0]!.toUpperCase()).join('')
}

export function Profil() {
  const { user, logout } = useAuth()
  const refs = useReferentials({ districtId: user?.district_id })
  if (!user) return null
  const role = user.role === 'admin' ? 'admin' : 'supervisor'

  return (
    <>
      <nav className="crumbs" aria-label="Fil d’Ariane">
        <UserRound size={16} /> Mon compte <ChevronRight size={14} /> <strong>{user.full_name}</strong>
      </nav>
      <div className="profile">
        <aside className="profile-card">
          <div className="profile-cover">
            <span className="verified"><BadgeCheck size={14} /> Compte actif</span>
          </div>
          <div className="profile-avatar" aria-hidden>{initials(user.full_name)}</div>
          <div className="profile-body">
            <div className="profile-name">
              <h1>{user.full_name}</h1>
              <span className="role-chip">{ROLE_LABELS[user.role]}</span>
            </div>

            <section className="p-section">
              <h3>Périmètre</h3>
              <div className="chip-row">
                {user.district_id ? (
                  <>
                    <span className="chip">District {refs.districtName(user.district_id)}</span>
                    <span className="chip">{refs.localities.length} localités</span>
                  </>
                ) : (
                  <span className="chip">Tous les districts</span>
                )}
                {refs.syndromes.map((s) => <span key={s.id} className="chip">{s.name}</span>)}
              </div>
            </section>

            <section className="p-section">
              <h3>Compte</h3>
              <div className="info-grid">
                <Info label="Identifiant" value={user.username} />
                <Info label="Rôle" value={ROLE_LABELS[user.role]} />
                <Info label="District" value={user.district_id ? refs.districtName(user.district_id) : 'National'} />
                <Info label="Fuseau horaire" value="UTC+0 (Abidjan)" />
              </div>
            </section>

            <section className="p-section">
              <h3>Accès rapides</h3>
              <ul className="link-list">
                {LINKS[role].map(({ to, label, hint, icon: Icon }) => (
                  <li key={to}>
                    <Link to={to}>
                      <span className="link-icon"><Icon size={18} /></span>
                      <span><strong>{label}</strong><small>{hint}</small></span>
                    </Link>
                  </li>
                ))}
              </ul>
            </section>

            <section className="p-section">
              <h3>Préférences</h3>
              <div className="pref-row">
                <div><Moon size={18} /> Mode sombre</div>
                <ThemeSwitch />
              </div>
            </section>

            <p className="muted small" style={{ margin: 0 }}>Pour changer de mot de passe ou de rattachement, contactez un administrateur.</p>
            <button type="button" className="btn danger block" onClick={logout}><LogOut size={18} /> Se déconnecter</button>
          </div>
        </aside>

        <div className="profile-main">
          {role === 'supervisor' ? <SupervisorStats user={user} localitiesCount={refs.localities.length} /> : <AdminStats />}
        </div>
      </div>
    </>
  )
}

function Info({ label, value }: { label: string; value: string }) {
  return (
    <div className="info-box">
      <span>{label}</span>
      <strong title={value}>{value}</strong>
    </div>
  )
}

function Kpi({ value, unit, label }: { value: ReactNode; unit?: string; label: string }) {
  return (
    <div className="kpi">
      <strong>{value}{unit && <small>{unit}</small>}</strong>
      <span>{label}</span>
    </div>
  )
}

function Highlights({ items }: { items: { icon: LucideIcon; title: string; text: string }[] }) {
  return (
    <ul className="highlights">
      {items.map(({ icon: Icon, title, text }) => (
        <li key={title}>
          <span className="hl-icon"><Icon size={18} /></span>
          <span><strong>{title}</strong><small>{text}</small></span>
        </li>
      ))}
    </ul>
  )
}

/** Compteurs cliquables avec barre de progression (filtre de la liste en dessous). */
function Pipeline<K extends string>({ tabs, active, onChange }: {
  tabs: { key: K; label: string; count: number }[]
  active: K
  onChange: (k: K) => void
}) {
  return (
    <div className="pipeline" role="tablist">
      {tabs.map((t) => (
        <button
          key={t.key}
          role="tab"
          aria-selected={active === t.key}
          className={`pipe ${active === t.key ? 'active' : ''} ${t.count === 0 ? 'zero' : ''}`}
          onClick={() => onChange(t.key)}
        >
          <strong>{t.count}</strong>
          <span>{t.label}</span>
          <i />
        </button>
      ))}
    </div>
  )
}

// ---------- Superviseur ----------

function SupervisorStats({ user, localitiesCount }: { user: CurrentUser; localitiesCount: number }) {
  const period = { start_date: daysAgo(29), end_date: daysAgo(0) }
  const summary = useAsync(() => api.dashboardSummary(period), [], { live: LIVE_MS })
  const byLocality = useAsync(() => api.dashboardLocalities(period), [], { live: LIVE_MS })
  const alerts = useAsync(() => api.alerts({ page_size: 100 }), [], { live: LIVE_MS })
  const [tab, setTab] = useState<'all' | AlertStatus>('all')

  const s = summary.data
  const list: Alert[] = alerts.data?.items ?? []
  const count = (st: AlertStatus) => list.filter((a) => a.status === st).length
  const treated = list.length - count('pending')
  const top = byLocality.data?.[0]
  const shown = list.filter((a) => tab === 'all' || a.status === tab).slice(0, 5)
  const reload = () => [summary, byLocality, alerts].forEach((x) => x.reload())

  return (
    <>
      <LoadError error={summary.error ?? alerts.error ?? byLocality.error} service="Surveillance" onRetry={reload} />
      <div className="kpis">
        <Kpi value={s?.total_reports ?? '—'} label="Signalements (30 j)" />
        <Kpi value={s ? s.localities_count : '—'} unit={localitiesCount ? ` / ${localitiesCount}` : ''} label="Localités touchées" />
        <Kpi value={s && s.total_reports ? Math.round((s.high_vigilance_reports / s.total_reports) * 100) : 0} unit="%" label="Vigilance élevée" />
      </div>
      <div className="duo">
        <section className="card">
          <div className="card-head"><h2>Traitement des alertes</h2></div>
          <Gauge value={treated} total={list.length} label="alertes traitées" ariaLabel={`${treated} alertes traitées sur ${list.length}`} />
        </section>
        <section className="card">
          <div className="card-head"><h2>En bref</h2></div>
          <Highlights
            items={[
              { icon: Trophy, title: top ? `${top.name} en tête` : 'Aucun signalement', text: top ? `${top.reports_count} signalements sur 30 jours` : 'Sur les 30 derniers jours' },
              { icon: BellRing, title: `${count('pending')} alerte(s) à examiner`, text: 'En attente de votre décision' },
              { icon: Clock, title: 'Dernière détection', text: list[0] ? `${list[0].locality.name} · foyer ${fmtPeriod(list[0].metrics.recent_start_date, list[0].metrics.recent_end_date)}` : 'Aucune alerte' },
              { icon: MapPin, title: 'Votre district', text: `${localitiesCount} localités surveillées` },
            ]}
          />
        </section>
      </div>
      <section>
        <div className="section-title" style={{ marginTop: 0 }}>
          <h2>Alertes de {user.full_name.split(' ')[0]}</h2>
          <Link to="/supervision/alertes">Tout voir <ChevronRight size={16} /></Link>
        </div>
        <Pipeline
          tabs={[
            { key: 'all' as const, label: 'Toutes', count: list.length },
            ...(['pending', 'validated', 'rejected', 'closed'] as const).map((k) => ({ key: k, label: ALERT_STATUS_LABELS[k], count: count(k) })),
          ]}
          active={tab}
          onChange={setTab}
        />
        <div className="watch" style={{ marginTop: '0.75rem' }}>
          {shown.map((a) => (
            <Link key={a.id} to={`/supervision/alertes/${a.id}`} className="watch-item">
              <span className={`watch-icon ${a.status === 'validated' ? 'validated' : 'pending'}`}>{a.syndrome.name.slice(0, 2).toUpperCase()}</span>
              <div><strong>{a.locality.name}</strong><small>{a.syndrome.name} · {ALERT_STATUS_LABELS[a.status]}</small></div>
              <div className="watch-ratio">{a.metrics.recent_count}<small className="muted">{fmtPeriod(a.metrics.recent_start_date, a.metrics.recent_end_date)}</small></div>
            </Link>
          ))}
          {alerts.data && shown.length === 0 && <div className="empty">Aucune alerte dans cette catégorie.</div>}
        </div>
      </section>
    </>
  )
}

// ---------- Administrateur ----------

function AdminStats() {
  const users = useAsync(() => api.users({ page_size: 100 }), [])
  const refs = useReferentials({ includeInactive: true })
  const [tab, setTab] = useState<'all' | Role>('all')

  const list: User[] = users.data?.items ?? []
  const active = list.filter((u) => u.is_active).length
  const byRole = (r: Role) => list.filter((u) => u.role === r).length
  const shown = list.filter((u) => tab === 'all' || u.role === tab).slice(0, 6)
  const newest = [...list].sort((a, b) => b.created_at.localeCompare(a.created_at))[0]

  return (
    <>
      <LoadError error={users.error ?? refs.error} service="Auth" onRetry={() => { users.reload(); refs.reload() }} />
      <div className="kpis">
        <Kpi value={active} unit={` / ${list.length}`} label="Comptes actifs" />
        <Kpi value={refs.districts.filter((d) => d.is_active).length} label="Districts actifs" />
        <Kpi value={refs.localities.filter((l) => l.is_active).length} label="Localités actives" />
      </div>
      <div className="duo">
        <section className="card">
          <div className="card-head"><h2>Comptes actifs</h2></div>
          <Gauge value={active} total={list.length} label="comptes" ariaLabel={`${active} comptes actifs sur ${list.length}`} />
        </section>
        <section className="card">
          <div className="card-head"><h2>En bref</h2></div>
          <Highlights
            items={[
              { icon: Users, title: `${byRole('asc')} agents de terrain`, text: 'Comptes ASC (application mobile)' },
              { icon: LayoutDashboard, title: `${byRole('supervisor')} superviseur(s)`, text: 'Un district chacun' },
              { icon: Clock, title: 'Dernier compte créé', text: newest ? `${newest.full_name} · ${fmtDate(newest.created_at)}` : '—' },
              { icon: Activity, title: `${refs.syndromes.filter((s) => s.is_active).length} syndromes surveillés`, text: 'Référentiel national' },
            ]}
          />
        </section>
      </div>
      <section>
        <div className="section-title" style={{ marginTop: 0 }}>
          <h2>Comptes</h2>
          <Link to="/admin/comptes">Gérer <ChevronRight size={16} /></Link>
        </div>
        <Pipeline
          tabs={[
            { key: 'all' as const, label: 'Tous', count: list.length },
            ...(['asc', 'supervisor', 'admin'] as const).map((k) => ({ key: k, label: ROLE_LABELS[k], count: byRole(k) })),
          ]}
          active={tab}
          onChange={setTab}
        />
        <div className="watch" style={{ marginTop: '0.75rem' }}>
          {shown.map((u) => (
            <Link key={u.id} to="/admin/comptes" className="watch-item">
              <span className={`watch-icon ${u.is_active ? 'pending' : 'validated'}`}>{initials(u.full_name)}</span>
              <div><strong>{u.full_name}</strong><small>{u.username} · {ROLE_LABELS[u.role]}</small></div>
              <div className="watch-ratio"><small className={u.is_active ? 'up' : 'down'}>{u.is_active ? 'Actif' : 'Inactif'}</small></div>
            </Link>
          ))}
        </div>
      </section>
    </>
  )
}
