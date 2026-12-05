// P-O1 / P-O2 : signalement ASC, puis orientation calculée par le serveur.
// P-B3 : sans réseau, le signalement est gardé sur le téléphone et l'orientation calculée localement.
import { useEffect, useMemo, useState } from 'react'
import { ScrollView, Switch, Text, TextInput, View } from 'react-native'
import { api, ApiError, errorText, type OrientationRules, type ReportCreated, type Syndrome } from '../api'
import { cacheRules, cachedRules, enqueue, localLevel, withCache } from '../offline'
import { ListenButton } from '../speech'
import { syndromeIcon } from '../icons'
import { Button, Chips, ChoiceTile, HeroCard, ItemCard, Loading, Notice, Section, SettingRow, useTheme, VIGILANCE_TONE } from '../ui'

const AGE_GROUPS = ['0-4', '5-14', '15-24', '25-44', '45-64', '65+'].map((v) => ({ value: v, label: `${v} ans` }))
const SEXES = [
  { value: 'female', label: 'Femme' },
  { value: 'male', label: 'Homme' },
  { value: 'unspecified', label: 'Non précisé' },
]

function isoDaysAgo(n: number) {
  const d = new Date()
  d.setDate(d.getDate() - n)
  const pad = (x: number) => String(x).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
}

const ONSET = [
  { value: isoDaysAgo(0), label: 'Aujourd’hui' },
  { value: isoDaysAgo(1), label: 'Hier' },
  { value: isoDaysAgo(2), label: 'Il y a 2 jours' },
  { value: isoDaysAgo(3), label: 'Il y a 3 jours' },
  { value: isoDaysAgo(5), label: 'Il y a 5 jours' },
  { value: isoDaysAgo(7), label: 'Il y a 1 semaine' },
]

type Outcome = ReportCreated & { offline?: boolean }

export function ReportScreen({ onSent, localityId }: { onSent?: () => void; localityId: string | null }) {
  const { colors, s } = useTheme()
  const [syndromes, setSyndromes] = useState<Syndrome[] | null>(null)
  const [rules, setRules] = useState<OrientationRules | null>(null)
  const [loadError, setLoadError] = useState<string | null>(null)

  const [syndromeId, setSyndromeId] = useState<string | null>(null)
  const [onset, setOnset] = useState<string | null>(null)
  const [age, setAge] = useState<string | null>(null)
  const [sex, setSex] = useState<string | null>(null)
  const [household, setHousehold] = useState('1')
  const [answers, setAnswers] = useState<Record<string, boolean>>({})
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const [result, setResult] = useState<Outcome | null>(null)

  function load() {
    Promise.all([
      withCache('syndromes', () => api.syndromes()),
      api.orientationRules().then((r) => { cacheRules(r); return r }).catch(() => cachedRules()),
    ])
      .then(([syn, r]) => {
        setSyndromes(syn)
        setRules(r)
        setLoadError(r ? null : 'Questions d’orientation indisponibles : le service Surveillance ne répond pas.')
      })
      .catch((e) => setLoadError(errorText(e)))
  }
  useEffect(load, [])

  const syndromeCode = syndromes?.find((x) => x.id === syndromeId)?.code
  const questions = useMemo(
    () => (rules?.questions ?? []).filter((q) => q.syndrome_codes.length === 0 || (syndromeCode && q.syndrome_codes.includes(syndromeCode))),
    [rules, syndromeCode],
  )

  function reset() {
    setSyndromeId(null); setOnset(null); setAge(null); setSex(null); setHousehold('1'); setAnswers({}); setResult(null); setError(null)
  }

  async function submit() {
    const count = Number.parseInt(household, 10)
    if (!syndromeId || !onset || !age || !sex) return setError('Répondez à toutes les questions.')
    if (!Number.isInteger(count) || count < 1) return setError('Le nombre de personnes doit être au moins 1.')
    if (!localityId) return setError('Aucune localité choisie.')
    setBusy(true)
    setError(null)
    // Toutes les questions affichées reçoivent une réponse explicite (non coché = non).
    const severity = Object.fromEntries(questions.map((q) => [q.key, answers[q.key] ?? false]))
    const payload = {
      syndrome_id: syndromeId,
      locality_id: localityId,
      onset_date: onset,
      age_group: age,
      sex,
      household_count: count,
      severity_answers: severity,
    }
    try {
      setResult(await api.createReport(payload))
      onSent?.()
    } catch (err) {
      if (err instanceof ApiError && err.unreachable && rules) {
        // P-B3 : pas de réseau → file d'attente + orientation calculée sur le téléphone.
        const item = await enqueue(payload)
        const level = localLevel(rules, syndromeCode, severity, count)
        setResult({
          id: item.client_ref,
          source: 'asc',
          vigilance_level: level,
          orientation: { message: rules.levels.find((l) => l.code === level)?.message ?? '', disclaimer: rules.disclaimer },
          created_at: item.recorded_at,
          offline: true,
        })
      } else {
        setError(errorText(err))
      }
    } finally {
      setBusy(false)
    }
  }

  if (result) return <Result result={result} rules={rules} onNew={reset} />
  if (!syndromes && !loadError) return <Loading />

  return (
    <ScrollView contentContainerStyle={{ padding: 16, paddingBottom: 40 }} keyboardShouldPersistTaps="handled">
      {loadError && (
        <Notice kind="warn">
          {loadError}
        </Notice>
      )}
      {!syndromes && <Button title="Réessayer" kind="ghost" onPress={load} />}
      {syndromes && (
        <>
          <Section title="1. Quels signes ?">
            <View style={{ flexDirection: 'row', flexWrap: 'wrap', justifyContent: 'space-between', rowGap: 10 }}>
              {syndromes.map((x, i) => (
                <ChoiceTile
                  index={i}
                  key={x.id}
                  icon={syndromeIcon(x.code)}
                  label={x.name}
                  tone="accent"
                  selected={syndromeId === x.id}
                  onPress={() => { setSyndromeId(x.id); setAnswers({}) }}
                />
              ))}
            </View>
          </Section>
          <Section title="2. Depuis quand ?" hint="Date d’apparition des premiers signes">
            <Chips options={ONSET} value={onset} onChange={setOnset} />
          </Section>
          <Section title="3. Âge de la personne">
            <Chips options={AGE_GROUPS} value={age} onChange={setAge} />
          </Section>
          <Section title="4. Sexe">
            <Chips options={SEXES} value={sex} onChange={setSex} />
          </Section>
          <Section title="5. Personnes avec les mêmes signes dans le foyer" hint="En comptant la personne signalée">
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 10 }}>
              <Button title="−" kind="ghost" style={{ width: 56 }} onPress={() => setHousehold(String(Math.max(1, (Number(household) || 1) - 1)))} />
              <TextInput style={[s.input, { width: 80, textAlign: 'center' }]} keyboardType="number-pad" value={household} onChangeText={(t) => setHousehold(t.replace(/\D/g, ''))} />
              <Button title="+" kind="ghost" style={{ width: 56 }} onPress={() => setHousehold(String((Number(household) || 0) + 1))} />
            </View>
          </Section>
          {syndromeId && questions.length > 0 && (
            <Section title="6. Signes de gravité" hint="Cochez ce qui est observé">
              {questions.map((q, i) => (
                <SettingRow
                  index={i}
                  key={q.key}
                  icon="pulse"
                  tone={answers[q.key] ? 'danger' : 'neutral'}
                  title={q.label}
                  hint={answers[q.key] ? 'Oui, observé' : 'Non observé'}
                  right={
                    <Switch
                      value={answers[q.key] ?? false}
                      onValueChange={(v) => setAnswers((a) => ({ ...a, [q.key]: v }))}
                      trackColor={{ true: colors.danger }}
                      accessibilityLabel={q.label}
                    />
                  }
                />
              ))}
            </Section>
          )}
          {error && <Notice>{error}</Notice>}
          <Button title="Envoyer le signalement" onPress={submit} loading={busy} />
          <Text style={[s.muted, { marginTop: 12, textAlign: 'center' }]}>
            Aucun nom ni numéro de téléphone n’est demandé. Sans réseau, le signalement est gardé puis envoyé plus tard.
          </Text>
        </>
      )}
    </ScrollView>
  )
}

function Result({ result, rules, onNew }: { result: Outcome; rules: OrientationRules | null; onNew: () => void }) {
  const { vigilance: VIGILANCE } = useTheme()
  const v = VIGILANCE[result.vigilance_level]
  const level = rules?.levels.find((l) => l.code === result.vigilance_level)
  return (
    <ScrollView contentContainerStyle={{ padding: 16, paddingBottom: 40 }}>
      {result.offline ? (
        <HeroCard tone="danger" title="Pas de réseau" text="Signalement gardé sur le téléphone : il partira automatiquement dès le retour du réseau." badge="⏳" />
      ) : (
        <HeroCard title="Signalement enregistré" text="Merci, votre signalement a été transmis au district sanitaire." badge="✓" />
      )}
      <ItemCard
        index={1}
        icon={result.vigilance_level === 'high' ? 'alert' : result.vigilance_level === 'moderate' ? 'info' : 'shield'}
        tone={VIGILANCE_TONE[result.vigilance_level]}
        title={level?.label ?? v.label}
        pill={{ label: 'Orientation', tone: VIGILANCE_TONE[result.vigilance_level] }}
        description={result.orientation.message}
        style={{ borderColor: v.color, borderWidth: 1.5 }}
      />
      <ListenButton id={`orientation-${result.id}`} text={`${level?.label ?? v.label}. ${result.orientation.message}`} />
      <View style={{ height: 12 }} />
      <Notice kind="info">{result.orientation.disclaimer}</Notice>
      <Button title="Nouveau signalement" onPress={onNew} />
    </ScrollView>
  )
}
