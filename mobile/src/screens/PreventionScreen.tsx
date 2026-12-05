// P-O6 : messages de prévention publiés pour la localité ; ceux liés à une alerte validée
// d'abord (« Alerte dans votre zone »). P-B1 : lecture à voix haute de chaque message.
import { useCallback, useEffect, useState, type ReactNode } from 'react'
import { FlatList, Linking, RefreshControl, ScrollView, Text, View } from 'react-native'
import { api, errorText, type PreventionMessage } from '../api'
import { useLive } from '../live'
import { Appear } from '../motion'
import { withCache } from '../offline'
import { ListenButton } from '../speech'
import { Button, IconTile, Loading, Notice, Pill, useTheme } from '../ui'

export function PreventionScreen({ localityId }: { localityId: string | null }) {
  const { colors, s } = useTheme()
  const [items, setItems] = useState<PreventionMessage[] | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [refreshing, setRefreshing] = useState(false)

  // Ne met l'état à jour qu'à la réponse (pas de setState synchrone dans l'effet).
  const fetchItems = useCallback(() => {
    if (!localityId) return Promise.resolve()
    return withCache(`prevention_${localityId}`, () => api.preventionMessages(localityId))
      .then((page) => {
        setItems(page.items)
        setError(null)
      })
      .catch((err) => setError(errorText(err)))
  }, [localityId])

  useEffect(() => {
    fetchItems()
  }, [fetchItems])
  // Nouveaux messages (ex. alerte validée dans la zone) affichés sans tirer pour rafraîchir.
  useLive(fetchItems)

  async function load() {
    setRefreshing(true)
    await fetchItems()
    setRefreshing(false)
  }

  if (!items && !error) return <Loading />
  // Tri défensif : messages d'alerte d'abord (le serveur les renvoie déjà en tête).
  const sorted = items ? [...items].sort((a, b) => Number(b.is_priority) - Number(a.is_priority)) : null
  return (
    <FlatList
      contentContainerStyle={{ padding: 16, paddingBottom: 40 }}
      data={sorted ?? []}
      keyExtractor={(m) => m.id}
      refreshControl={<RefreshControl refreshing={refreshing} onRefresh={load} colors={[colors.brand]} />}
      ListHeaderComponent={
        error ? (
          <>
            <Notice>{error}</Notice>
            <Button title="Réessayer" kind="ghost" onPress={load} style={{ marginBottom: 12 }} />
          </>
        ) : undefined
      }
      ListEmptyComponent={items ? <Text style={s.muted}>Aucun message de prévention pour cette localité.</Text> : undefined}
      renderItem={({ item, index }) => {
        const date = `Publié le ${new Date(item.published_at).toLocaleDateString('fr-FR')}`
        const text = item.content
        const source = item.source_url ? (
          <Text style={{ color: colors.brand }} onPress={() => Linking.openURL(item.source_url!)}>{'\n'}Source : {item.source_url}</Text>
        ) : null
        const tools = (
          <View style={{ flexDirection: 'row', gap: 8, flexWrap: 'wrap', marginTop: -4, marginBottom: 14 }}>
            <ListenButton id={`msg-${item.id}`} text={`${item.title}. ${text}`} />
          </View>
        )
        // Message lié à une alerte validée (is_priority) : repère « Alerte dans votre zone », en tête de liste.
        return (
          <View>
            <MessageCard index={index} alert={item.is_priority} title={item.title} body={<>{text}{source}</>} footer={date} />
            {tools}
          </View>
        )
      }}
    />
  )
}

/** Hauteur fixe des cartes : un texte long défile à l'intérieur de la carte. */
const CARD_HEIGHT = 260

function MessageCard({ title, body, footer, alert, index }: { title: string; body: ReactNode; footer: string; alert: boolean; index: number }) {
  const { colors, s } = useTheme()
  const tone = alert ? 'danger' : 'brand'
  return (
    <Appear index={index}>
      <View style={[s.card, { height: CARD_HEIGHT, flexDirection: 'row', gap: 14 }, alert && { borderWidth: 2, borderColor: colors.dangerSolid }]}>
        <IconTile icon="megaphone" tone={tone} />
        <View style={{ flex: 1, minWidth: 0 }}>
          <View style={{ flexDirection: 'row', alignItems: 'flex-start', gap: 8 }}>
            <Text style={s.itemTitle} numberOfLines={2}>{title}</Text>
            <Pill label={alert ? '⚠ Alerte dans votre zone' : 'Prévention'} tone={tone} />
          </View>
          <ScrollView
            style={{ flex: 1, marginTop: 6 }}
            nestedScrollEnabled // défilement interne dans la liste (Android)
            showsVerticalScrollIndicator
            persistentScrollbar
          >
            <Text style={[s.itemDesc, { marginTop: 0 }]}>{body}</Text>
          </ScrollView>
          <Text style={[s.itemFooter, { color: alert ? colors.danger : colors.brand }]}>{footer}</Text>
        </View>
      </View>
    </Appear>
  )
}
