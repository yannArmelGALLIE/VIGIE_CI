// Logo VIGIE CI. Les icônes d'interface viennent de lucide-react.
import type { SVGProps } from 'react'

/** Ligne de pouls du logo VIGIE CI (élément de marque, pas une icône d'interface). */
export const Pulse = (p: SVGProps<SVGSVGElement>) => (
  <svg
    viewBox="0 0 44 16"
    fill="none"
    stroke="currentColor"
    strokeWidth={2.4}
    strokeLinecap="round"
    strokeLinejoin="round"
    aria-hidden
    {...p}
  >
    <path d="M1 8h13l3-5 4 10 4-8 2.5 3H43" />
  </svg>
)

/**
 * Logo officiel VIGIE CI (« VIGIE » vert, « CI » orange, ligne de pouls verte),
 * redessiné en vectoriel pour rester net à toute taille. Original : src/assets/logo-vigie-ci.jpg.
 * `on="dark"` éclaircit le vert pour le contraste sur fond sombre.
 */
export function BrandLogo({ size = 22, on = 'dark', className = '' }: { size?: number; on?: 'dark' | 'light'; className?: string }) {
  return (
    <span className={`brand-logo ${on} ${className}`} style={{ fontSize: size }} role="img" aria-label="VIGIE CI">
      <span className="brand-vigie">VIGIE</span>
      <span className="brand-ci">CI</span>
      <Pulse className="brand-pulse" width={size * 1.6} height={size * 0.6} />
    </span>
  )
}
