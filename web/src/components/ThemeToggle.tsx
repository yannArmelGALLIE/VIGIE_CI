// Commandes de bascule clair / sombre.
import { Moon, Sun } from 'lucide-react'
import { useTheme } from '../lib/theme'

/** Bouton rond soleil / lune pour basculer de thème. */
export function ThemeToggle({ className = 'icon-btn' }: { className?: string }) {
  const { mode, toggle } = useTheme()
  const label = mode === 'dark' ? 'Passer en mode clair' : 'Passer en mode sombre'
  return (
    <button type="button" className={className} onClick={toggle} aria-label={label} title={label}>
      {mode === 'dark' ? <Sun size={18} /> : <Moon size={18} />}
    </button>
  )
}

/** Interrupteur « Mode sombre » (page profil). */
export function ThemeSwitch() {
  const { mode, toggle } = useTheme()
  return (
    <button type="button" role="switch" aria-checked={mode === 'dark'} className={`switch ${mode === 'dark' ? 'on' : ''}`} onClick={toggle}>
      <span className="switch-knob" />
      <span className="sr-only">Mode sombre</span>
    </button>
  )
}
