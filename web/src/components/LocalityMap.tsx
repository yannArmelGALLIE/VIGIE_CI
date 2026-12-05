// P-B5 : carte interactive des localités (Leaflet + fond OpenStreetMap, sans clé d'API).
// Un cercle par localité : taille = nombre de signalements, couleur = niveau d'alerte.
// Survol : infobulle ; clic : fiche de la localité et filtre du tableau de bord.
// Sans Internet, le fond de carte ne s'affiche pas mais les cercles restent utilisables.
import 'leaflet/dist/leaflet.css'
import { useEffect, useMemo } from 'react'
import { Link } from 'react-router-dom'
import { CircleMarker, MapContainer, Popup, TileLayer, Tooltip, useMap } from 'react-leaflet'
import type { LatLngBoundsExpression } from 'leaflet'
import type { Alert, Locality, LocalityStat } from '../api/types'

type Level = 'validated' | 'pending' | 'none'

const COLORS: Record<Level, { fill: string; stroke: string; label: string }> = {
  validated: { fill: '#c62f3a', stroke: '#8f1d26', label: 'Alerte validée' },
  pending: { fill: '#f39200', stroke: '#b86e00', label: 'Alerte en attente' },
  none: { fill: '#1a8540', stroke: '#11602e', label: 'Pas d’alerte' },
}

/** Recentre la carte sur les localités quand la liste change (pas à chaque rafraîchissement). */
function FitBounds({ bounds, signature }: { bounds: LatLngBoundsExpression; signature: string }) {
  const map = useMap()
  useEffect(() => {
    map.fitBounds(bounds, { padding: [36, 36], maxZoom: 13 })
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [map, signature])
  return null
}

export function LocalityMap({ localities, stats, alerts, onSelect, selected }: {
  localities: Locality[]
  stats: LocalityStat[]
  alerts: Alert[]
  selected?: string
  onSelect?: (localityId: string) => void
}) {
  const placed = useMemo(() => localities.filter((l) => l.latitude !== null && l.longitude !== null), [localities])
  const statOf = (id: string) => stats.find((s) => s.locality_id === id)
  const max = Math.max(1, ...placed.map((l) => statOf(l.id)?.reports_count ?? 0))
  const levelOf = (id: string): { level: Level; alerts: Alert[] } => {
    const active = alerts.filter((a) => a.locality.id === id && (a.status === 'pending' || a.status === 'validated'))
    const level: Level = active.some((a) => a.status === 'validated') ? 'validated' : active.length ? 'pending' : 'none'
    return { level, alerts: active }
  }

  if (!placed.length) {
    return <p className="muted">Coordonnées des localités non renseignées (Administration → Localités).</p>
  }
  const bounds: LatLngBoundsExpression = placed.map((l) => [l.latitude!, l.longitude!] as [number, number])
  const signature = placed.map((l) => l.id).join(',')

  return (
    <div className="map-wrap">
      <MapContainer className="leaflet-map" bounds={bounds} scrollWheelZoom={false} attributionControl>
        <TileLayer
          attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
          url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
        />
        <FitBounds bounds={bounds} signature={signature} />
        {placed
          .slice()
          // Les plus gros cercles d'abord, pour que les petits restent cliquables par-dessus.
          .sort((a, b) => (statOf(b.id)?.reports_count ?? 0) - (statOf(a.id)?.reports_count ?? 0))
          .map((l) => {
            const s = statOf(l.id)
            const n = s?.reports_count ?? 0
            const { level, alerts: active } = levelOf(l.id)
            const c = COLORS[level]
            const isSelected = selected === l.id
            return (
              <CircleMarker
                key={`${l.id}-${level}-${isSelected}`}
                center={[l.latitude!, l.longitude!]}
                radius={8 + Math.sqrt(n / max) * 22}
                pathOptions={{
                  color: isSelected ? '#0b1f12' : c.stroke,
                  weight: isSelected ? 4 : 2,
                  fillColor: c.fill,
                  fillOpacity: n === 0 ? 0.35 : 0.75,
                  className: level === 'none' ? undefined : 'map-alert-pulse',
                }}
                eventHandlers={{ click: () => onSelect?.(l.id) }}
              >
                <Tooltip direction="top" offset={[0, -6]}>
                  <strong>{l.name}</strong> · {n} signalement(s){level !== 'none' && <> · {c.label.toLowerCase()}</>}
                </Tooltip>
                <Popup>
                  <div className="map-popup">
                    <strong>{l.name}</strong>
                    <span>{n} signalement(s) sur la période</span>
                    <span>{s?.symptomatic_people_reported ?? 0} personne(s) avec symptômes déclarées</span>
                    <span style={{ color: c.fill, fontWeight: 700 }}>{c.label}</span>
                    {active.map((a) => (
                      <Link key={a.id} to={`/supervision/alertes/${a.id}`}>Voir l’alerte · {a.syndrome.name}</Link>
                    ))}
                  </div>
                </Popup>
              </CircleMarker>
            )
          })}
      </MapContainer>
      <div className="legend">
        {(Object.keys(COLORS) as Level[]).map((k) => (
          <span key={k}><i style={{ background: COLORS[k].fill }} />{COLORS[k].label}</span>
        ))}
        <span className="muted">Taille du cercle = nombre de signalements</span>
      </div>
      <p className="muted small">
        Positions approximatives des localités, à titre indicatif. Cliquez sur un cercle pour filtrer le tableau de bord ;
        molette désactivée, utilisez les boutons + / − pour zoomer.
      </p>
    </div>
  )
}
