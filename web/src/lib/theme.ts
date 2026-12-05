// Thème clair / sombre : attribut data-theme sur <html>, choix mémorisé dans le navigateur.
// Le thème initial est posé avant le rendu par le script de index.html (pas de flash).
import { useSyncExternalStore } from 'react'

export type ThemeMode = 'light' | 'dark'
const KEY = 'vigie.theme'
const EVENT = 'vigie-theme'

function read(): ThemeMode {
  return document.documentElement.dataset.theme === 'light' ? 'light' : 'dark'
}
function subscribe(cb: () => void) {
  window.addEventListener(EVENT, cb)
  return () => window.removeEventListener(EVENT, cb)
}

export function setTheme(next: ThemeMode) {
  document.documentElement.dataset.theme = next
  try {
    localStorage.setItem(KEY, next)
  } catch {
    /* stockage indisponible : le choix vaut pour la session */
  }
  window.dispatchEvent(new Event(EVENT))
}

/** Thème courant, partagé par tous les composants (une bascule met tout à jour). */
export function useTheme() {
  const mode = useSyncExternalStore(subscribe, read, () => 'dark' as ThemeMode)
  return { mode, toggle: () => setTheme(mode === 'dark' ? 'light' : 'dark') }
}
