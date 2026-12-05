// P-O2 : les règles de classement sont écrites et consultables dans l'application.
import { useEffect, useState } from 'react'
import { Linking, ScrollView, Text } from 'react-native'
import { api, errorText, type OrientationRules } from '../api'
import { Button, ItemCard, Loading, Notice, Section, useTheme, VIGILANCE_TONE } from '../ui'

export function RulesScreen() {
  const { colors, s, vigilance: VIGILANCE } = useTheme()
  const [rules, setRules] = useState<OrientationRules | null>(null)
  const [error, setError] = useState<string | null>(null)

  function fetchRules() {
    api
      .orientationRules()
      .then((r) => {
        setRules(r)
        setError(null)
      })
      .catch((e) => setError(errorText(e)))
  }
  useEffect(fetchRules, [])
  const load = fetchRules

  if (!rules && !error) return <Loading />
  return (
    <ScrollView contentContainerStyle={{ padding: 16, paddingBottom: 40 }}>
      {error && (
        <>
          <Notice>{error}</Notice>
          <Button title="Réessayer" kind="ghost" onPress={load} />
        </>
      )}
      {rules && (
        <>
          <Notice kind="info">{rules.disclaimer}</Notice>
          <Section title="Niveaux de vigilance">
            {rules.levels.map((l, i) => (
              <ItemCard
                index={i}
                key={l.code}
                icon={l.code === 'high' ? 'alert' : l.code === 'moderate' ? 'info' : 'shield'}
                tone={VIGILANCE_TONE[l.code]}
                title={l.label}
                description={l.message}
              />
            ))}
          </Section>
          <Section title="Règles de classement" hint="Appliquées dans l’ordre ; la première qui correspond fixe le niveau.">
            {[...rules.rules].sort((a, b) => a.priority - b.priority).map((r, i) => (
              <ItemCard
                index={i + 3}
                key={r.priority}
                icon="list"
                tone="neutral"
                title={`Règle ${r.priority}`}
                pill={{ label: VIGILANCE[r.level].label.replace('Vigilance ', ''), tone: VIGILANCE_TONE[r.level] }}
                description={r.description}
              />
            ))}
          </Section>
          {rules.source_urls.length > 0 && (
            <Section title="Sources">
              {rules.source_urls.map((u) => (
                <Text key={u} style={{ color: colors.brand, marginBottom: 6 }} onPress={() => Linking.openURL(u)}>{u}</Text>
              ))}
            </Section>
          )}
          <Text style={s.muted}>Version des règles : {rules.version}</Text>
        </>
      )}
    </ScrollView>
  )
}
