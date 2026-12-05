import { useEffect, useLayoutEffect, useRef, useState } from 'react'
import { Link, NavLink, Outlet, useLocation } from 'react-router-dom'
import { api } from '../api/client'
import { useAuth } from '../auth/AuthContext'
import { ROLE_LABELS } from '../lib/labels'
import { LIVE_MS, useAsync } from '../lib/hooks'
import { Bell, LogOut } from 'lucide-react'
import { ThemeToggle } from './ThemeToggle'
import { BrandLogo } from './Icons'

const NAV = {
  supervisor: [
    { to: '/supervision', label: 'Tableau de bord', end: true },
    { to: '/supervision/alertes', label: 'Alertes' },
    { to: '/supervision/signalements', label: 'Signalements' },
    { to: '/supervision/messages', label: 'Prévention' },
    { to: '/supervision/parametres', label: 'Règle d’alerte' },
  ],
  admin: [
    { to: '/admin/comptes', label: 'Comptes' },
    { to: '/admin/districts', label: 'Districts' },
    { to: '/admin/localites', label: 'Localités' },
    { to: '/admin/syndromes', label: 'Syndromes' },
  ],
  asc: [],
}

/** Signale l'arrivée de nouvelles alertes en attente ou de nouveaux signalements (comparaison des totaux). */
function useArrivals(alerts: number | undefined, reports: number | undefined) {
  const last = useRef<{ alerts?: number; reports?: number }>({})
  const [toast, setToast] = useState<{ text: string; to: string } | null>(null)
  useEffect(() => {
    const prev = last.current
    let next: { text: string; to: string } | null = null
    if (reports !== undefined && prev.reports !== undefined && reports > prev.reports) {
      const n = reports - prev.reports
      next = { text: n > 1 ? `${n} nouveaux signalements` : 'Nouveau signalement reçu', to: '/supervision/signalements' }
    }
    if (alerts !== undefined && prev.alerts !== undefined && alerts > prev.alerts) {
      const n = alerts - prev.alerts
      next = { text: n > 1 ? `${n} nouvelles alertes à examiner` : 'Nouvelle alerte à examiner', to: '/supervision/alertes' }
    }
    last.current = { alerts: alerts ?? prev.alerts, reports: reports ?? prev.reports }
    if (!next) return
    const shown = next
    // Différé d'un tour : l'affichage découle d'une donnée reçue, pas du rendu.
    const show = window.setTimeout(() => setToast(shown), 0)
    const hide = window.setTimeout(() => setToast((t) => (t === shown ? null : t)), 8000)
    return () => {
      window.clearTimeout(show)
      window.clearTimeout(hide)
    }
  }, [alerts, reports])
  return toast ? { ...toast, close: () => setToast(null) } : null
}

function initials(name: string) {
  return name.split(/\s+/).filter(Boolean).slice(0, 2).map((w) => w[0]!.toUpperCase()).join('')
}

export function Layout() {
  const { user, logout } = useAuth()
  const { pathname } = useLocation()
  const isSupervisor = user?.role === 'supervisor'
  // Nombre d'alertes en attente (pastille de la cloche) et de signalements : en direct.
  const pending = useAsync(
    () => (isSupervisor ? api.alerts({ status: 'pending', page_size: 1 }) : Promise.resolve(null)),
    [isSupervisor, pathname],
    { live: LIVE_MS },
  )
  const reportsTotal = useAsync(
    () => (isSupervisor ? api.reports({ page_size: 1 }) : Promise.resolve(null)),
    [isSupervisor],
    { live: LIVE_MS },
  )
  const toast = useArrivals(pending.data?.total, reportsTotal.data?.total)
  // Cadre de l'onglet actif : il glisse jusqu'au lien actif (position et largeur mesurées).
  const navRef = useRef<HTMLElement>(null)
  const indicatorRef = useRef<HTMLSpanElement>(null)
  useLayoutEffect(() => {
    const nav = navRef.current
    const indicator = indicatorRef.current
    if (!nav || !indicator) return
    const place = () => {
      const active = nav.querySelector<HTMLElement>('a.active')
      if (!active) {
        indicator.style.opacity = '0' // ex. page profil : aucun onglet actif
        return
      }
      indicator.style.opacity = '1'
      indicator.style.width = `${active.offsetWidth}px`
      indicator.style.transform = `translateX(${active.offsetLeft}px)`
      // Navigation défilante (petits écrans) : garder l'onglet actif visible.
      if (nav.scrollWidth > nav.clientWidth) {
        nav.scrollTo({ left: active.offsetLeft - (nav.clientWidth - active.offsetWidth) / 2, behavior: 'smooth' })
      }
    }
    place()
    // Première mise en place sans animation, puis transitions activées.
    const raf = requestAnimationFrame(() => indicator.classList.add('ready'))
    const observer = new ResizeObserver(place)
    observer.observe(nav)
    return () => {
      cancelAnimationFrame(raf)
      observer.disconnect()
    }
  }, [pathname, user?.role])

  if (!user) return null
  const pendingCount = pending.data?.total ?? 0

  return (
    <div className="shell">
      <header className="topbar">
        <Link to={NAV[user.role][0]?.to ?? '/profil'} className="pill-logo">
          <BrandLogo size={19} />
        </Link>
        <nav ref={navRef} className="pill-nav" aria-label="Navigation principale">
          <span ref={indicatorRef} className="nav-indicator" aria-hidden />
          {NAV[user.role].map((item) => (
            <NavLink key={item.to} to={item.to} end={'end' in item ? item.end : false}>
              {item.label}
            </NavLink>
          ))}
        </nav>
        <div className="topbar-right">
          <ThemeToggle />
          {isSupervisor && (
            <Link to="/supervision/alertes" className="icon-btn" aria-label={`${pendingCount} alerte(s) en attente`} title="Alertes en attente">
              <Bell size={18} />
              {pendingCount > 0 && <span className="dot-count">{pendingCount}</span>}
            </Link>
          )}
          <NavLink to="/profil" className="avatar-pill" title="Mon profil">
            <span className="avatar">{initials(user.full_name)}</span>
            <div>
              <strong>{user.full_name}</strong>
              <small>{ROLE_LABELS[user.role]}</small>
            </div>
          </NavLink>
          <button type="button" className="icon-btn" onClick={logout} aria-label="Se déconnecter" title="Se déconnecter">
            <LogOut size={18} />
          </button>
        </div>
      </header>
      {toast && (
        <Link to={toast.to} className="live-toast" role="status" aria-live="polite" onClick={toast.close}>
          <Bell size={16} /> {toast.text}
        </Link>
      )}
      <main className="content">
        {/* Clé = chemin : l'animation d'entrée rejoue à chaque changement de page. */}
        <div key={pathname} className="page-enter">
          <Outlet />
        </div>
      </main>
    </div>
  )
}
