// Signalements de la localité de l'ASC (le serveur limite le périmètre).
import { useCallback, useEffect, useState } from 'react'
import { FlatList, RefreshControl, Text, View } from 'react-native'
import { api, errorText, type Report, type Syndrome } from '../api'
import { syndromeIcon } from '../icons'
import { useLive } from '../live'
import { Button, ItemCard, Loading, Notice, StatTile, useTheme, VIGILANCE_TONE } from '../ui'

const SEX: Record<string, string> = { male: 'Homme', female: 'Femme', unspecified: 'Non précisé' }

function fmt(iso: string) {
  const d = new Date(iso)
  return d.toLocaleDateString('fr-FR', { day: '2-digit', month: 'short' }) + ' ' + d.toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' })
}

export function ReportsScreen({ refreshKey }: { refreshKey: number }) {
  const { colors, s, vigilance: VIGILANCE } = useTheme()
  const [items, setItems] = useState<Report[] | null>(null)
  const [total, setTotal] = useState(0)
  const [loadedAt, setLoadedAt] = useState(0)
  const [syndromes, setSyndromes] = useState<Syndrome[]>([])
  const [error, setError] = useState<string | null>(null)
  const [refreshing, setRefreshing] = useState(false)

  // Ne met l'état à jour qu'à la réponse (pas de setState synchrone dans l'effet).
  const fetchItems = useCallback(
    () =>
      Promise.all([api.reports(1), api.syndromes()])
        .then(([page, syn]) => {
          setItems(page.items)
          setTotal(page.total)
          setLoadedAt(Date.now())
          setSyndromes(syn)
          setError(null)
        })
        .catch((err) => setError(errorText(err))),
    [],
  )

  useEffect(() => {
    fetchItems()
  }, [fetchItems, refreshKey])
  // Nouveaux signalements de la zone affichés sans tirer pour rafraîchir.
  useLive(fetchItems)

  async function load() {
    setRefreshing(true)
    await fetchItems()
    setRefreshing(false)
  }

  const syndrome = (id: string) => syndromes.find((x) => x.id === id)
  const weekAgo = loadedAt - 7 * 86_400_000
  const recentHigh = (items ?? []).filter((r) => r.vigilance_level === 'high').length
  const recentWeek = (items ?? []).filter((r) => new Date(r.created_at).getTime() >= weekAgo).length

  if (!items && !error) return <Loading />
  return (
    <FlatList
      contentContainerStyle={{ padding: 16, paddingBottom: 40 }}
      data={items ?? []}
      keyExtractor={(r) => r.id}
      refreshControl={<RefreshControl refreshing={refreshing} onRefresh={load} colors={[colors.brand]} />}
      ListHeaderComponent={
        <>
          {error && (
            <>
              <Notice>{error}</Notice>
              <Button title="Réessayer" kind="ghost" onPress={load} style={{ marginBottom: 12 }} />
            </>
          )}
          {items && (
            <>
              <View style={{ flexDirection: 'row', gap: 10, marginBottom: 12 }}>
                <StatTile value={total} label="Signalements" tone="brand" index={0} />
                <StatTile value={recentWeek} label="7 derniers jours" tone="accent" index={1} />
                <StatTile value={recentHigh} label="Vigilance élevée" tone="danger" index={2} />
              </View>
              <Text style={[s.muted, { marginBottom: 10 }]}>
                {items.length < total ? `Les ${items.length} plus récents sont affichés` : 'Votre localité'} · tirez pour actualiser
              </Text>
            </>
          )}
        </>
      }
      ListEmptyComponent={items ? <Text style={s.muted}>Aucun signalement pour le moment.</Text> : undefined}
      renderItem={({ item, index }) => {
        const v = VIGILANCE[item.vigilance_level]
        const syn = syndrome(item.syndrome_id)
        return (
          <ItemCard
            index={index + 3}
            icon={syndromeIcon(syn?.code)}
            tone={VIGILANCE_TONE[item.vigilance_level]}
            title={syn?.name ?? '—'}
            pill={{ label: v.label.replace('Vigilance ', ''), tone: VIGILANCE_TONE[item.vigilance_level] }}
            description={`${item.age_group} ans · ${SEX[item.sex] ?? item.sex} · ${item.household_count} pers. · début le ${item.onset_date.split('-').reverse().join('/')}`}
            footer={`Reçu le ${fmt(item.created_at)} · ${item.source === 'asc' ? 'ASC' : 'Citoyen'}`}
          />
        )
      }}
    />
  )
}
