// Profil de l'ASC : identité, apparence (clair / sombre), raccourci de signalement,
// activité récente et déconnexion.
import { useEffect, useState } from 'react'
import { Pressable, ScrollView, Switch, Text, View } from 'react-native'
import { api, type Report, type Syndrome } from '../api'
import { Icon, syndromeIcon } from '../icons'
import { Appear } from '../motion'
import { useSession } from '../session'
import { Button, SettingRow, useTheme, VIGILANCE_TONE } from '../ui'
import { OfflineRows } from './OfflineRows'

function initials(name: string) {
  return name.split(/\s+/).filter(Boolean).slice(0, 2).map((w) => w[0]!.toUpperCase()).join('')
}

function shortDate(iso: string) {
  return new Date(iso).toLocaleDateString('fr-FR', { day: '2-digit', month: 'short' })
}

export function ProfileScreen({ localityName, onNewReport }: { localityName: string | null; onNewReport: () => void }) {
  const { colors, s, tones, mode, setMode } = useTheme()
  const { user, logout } = useSession()
  const [reports, setReports] = useState<Report[]>([])
  const [total, setTotal] = useState<number | null>(null)
  const [syndromes, setSyndromes] = useState<Syndrome[]>([])
  const [loadedAt, setLoadedAt] = useState(0)

  useEffect(() => {
    Promise.all([api.reports(1), api.syndromes()])
      .then(([page, syn]) => {
        setReports(page.items)
        setTotal(page.total)
        setSyndromes(syn)
        setLoadedAt(Date.now())
      })
      .catch(() => {})
  }, [])

  if (!user) return null
  const syndrome = (id: string) => syndromes.find((x) => x.id === id)
  const week = reports.filter((r) => new Date(r.created_at).getTime() >= loadedAt - 7 * 86_400_000).length
  const recent = reports.slice(0, 3)
  const usedSyndromes = syndromes.filter((x) => reports.some((r) => r.syndrome_id === x.id)).slice(0, 4)

  return (
    <ScrollView contentContainerStyle={{ padding: 16, paddingBottom: 40 }}>
      {/* Carte d'identité */}
      <Appear index={0}>
        <View style={[s.card, { borderRadius: 28, padding: 12 }]}>
          <View style={{ backgroundColor: colors.field, borderRadius: 22, padding: 16, borderWidth: 1, borderColor: colors.line }}>
            <View style={{ flexDirection: 'row', alignItems: 'center' }}>
              <View style={{ flex: 1 }}>
                <Text style={{ color: colors.text, fontSize: 16, fontWeight: '800' }}>Agent</Text>
                <Text style={{ color: colors.muted, fontSize: 14 }}>de santé</Text>
              </View>
              <View
                style={{
                  width: 76, height: 76, borderRadius: 38, backgroundColor: colors.brand, alignItems: 'center', justifyContent: 'center',
                  borderWidth: 4, borderColor: colors.surface,
                }}
              >
                <Text style={{ color: '#fff', fontSize: 26, fontWeight: '800' }}>{initials(user.full_name)}</Text>
              </View>
              <View style={{ flex: 1, alignItems: 'flex-end' }}>
                <Text style={{ color: colors.text, fontSize: 22, fontWeight: '800' }}>{total ?? '—'}</Text>
                <Text style={{ color: colors.muted, fontSize: 14 }}>signalements</Text>
              </View>
            </View>
            <Text style={{ color: colors.text, fontSize: 26, fontWeight: '800', textAlign: 'center', marginTop: 14 }}>{user.full_name}</Text>
            <Text style={{ color: colors.muted, fontSize: 15, textAlign: 'center', marginTop: 2 }}>
              ASC{localityName ? ` · ${localityName}` : ''} · @{user.username}
            </Text>
            <View style={{ height: 1, backgroundColor: colors.line, marginVertical: 14 }} />
            <View style={{ flexDirection: 'row', alignItems: 'center' }}>
              <Text style={{ flex: 1, color: colors.muted, fontSize: 15 }}>Apparence</Text>
              <Icon name={mode === 'dark' ? 'moon' : 'sun'} size={18} color={colors.muted} />
              <Text style={{ color: colors.text, fontSize: 15, fontWeight: '600', marginHorizontal: 8 }}>Mode sombre</Text>
              <Switch
                value={mode === 'dark'}
                onValueChange={(v) => setMode(v ? 'dark' : 'light')}
                trackColor={{ true: colors.brand, false: colors.line }}
                thumbColor="#fff"
                accessibilityLabel="Mode sombre"
              />
            </View>
          </View>

          <View style={{ flexDirection: 'row', alignItems: 'center', padding: 8, paddingTop: 16, gap: 12 }}>
            <View style={{ flex: 1 }}>
              <Text style={{ color: colors.text, fontSize: 18, fontWeight: '800' }}>Nouveau signalement</Text>
              <Text style={{ color: colors.muted, fontSize: 14, marginTop: 2 }}>Déclarer des cas observés dans votre localité</Text>
            </View>
            <View style={{ padding: 6, borderRadius: 40, backgroundColor: colors.brandSoft }}>
              <Pressable
                onPress={onNewReport}
                accessibilityRole="button"
                accessibilityLabel="Nouveau signalement"
                style={({ pressed }) => ({
                  width: 56, height: 56, borderRadius: 28, backgroundColor: colors.brand, alignItems: 'center', justifyContent: 'center', opacity: pressed ? 0.85 : 1,
                })}
              >
                <Icon name="plus" size={28} color="#fff" strokeWidth={2.6} />
              </Pressable>
            </View>
          </View>
        </View>

      </Appear>

      {/* Activité + derniers signalements */}
      <Appear index={1}>
        <View style={{ flexDirection: 'row', gap: 12, alignItems: 'stretch' }}>
          <View style={{ flex: 1, gap: 12 }}>
            <View style={[s.card, { flex: 1, marginBottom: 0, borderRadius: 22 }]}>
              <View style={{ flexDirection: 'row', marginBottom: 10, minHeight: 34 }}>
                {(usedSyndromes.length ? usedSyndromes : syndromes.slice(0, 4)).map((x, i) => (
                  <View
                    key={x.id}
                    style={{
                      width: 34, height: 34, borderRadius: 17, marginLeft: i ? -8 : 0, alignItems: 'center', justifyContent: 'center',
                      backgroundColor: [tones.brand.soft, tones.accent.soft, tones.danger.soft, tones.warn.soft][i % 4],
                      borderWidth: 2, borderColor: colors.surface,
                    }}
                  >
                    <Icon name={syndromeIcon(x.code)} size={16} color={[tones.brand.fg, tones.accent.fg, tones.danger.fg, tones.warn.fg][i % 4]} />
                  </View>
                ))}
              </View>
              <View style={{ flexDirection: 'row', alignItems: 'center', gap: 10 }}>
                <Text style={{ color: colors.text, fontSize: 34, fontWeight: '800' }}>{String(week).padStart(2, '0')}</Text>
                <View style={{ width: 26, height: 26, borderRadius: 13, backgroundColor: colors.accent }} />
              </View>
              <Text style={{ color: colors.muted, fontSize: 13, marginTop: 4 }}>Signalements sur 7 jours</Text>
            </View>
            <Button title="Déconnexion" kind="danger" size="compact" icon="logout" onPress={logout} />
          </View>

          <View style={[s.card, { flex: 1, marginBottom: 0, borderRadius: 22 }]}>
            <Text style={{ color: colors.text, fontSize: 16, fontWeight: '800', marginBottom: 10 }}>Derniers signalements</Text>
            {recent.length === 0 && <Text style={s.muted}>Aucun pour le moment.</Text>}
            {recent.map((r) => {
              const syn = syndrome(r.syndrome_id)
              const tone = tones[VIGILANCE_TONE[r.vigilance_level]]
              return (
                <View key={r.id} style={{ flexDirection: 'row', alignItems: 'center', gap: 10, marginBottom: 12 }}>
                  <View style={{ width: 36, height: 36, borderRadius: 18, backgroundColor: tone.soft, alignItems: 'center', justifyContent: 'center' }}>
                    <Icon name={syndromeIcon(syn?.code)} size={18} color={tone.fg} />
                  </View>
                  <View style={{ flex: 1 }}>
                    <Text style={{ color: colors.text, fontSize: 14, fontWeight: '700' }} numberOfLines={1}>{syn?.name ?? '—'}</Text>
                    <Text style={{ color: colors.muted, fontSize: 12 }}>{shortDate(r.created_at)} · {r.household_count} pers.</Text>
                  </View>
                  <View style={{ width: 8, height: 8, borderRadius: 4, backgroundColor: tone.fg }} />
                </View>
              )
            })}
          </View>
        </View>

      </Appear>

      {/* Compte */}
      <View style={{ marginTop: 16 }}>
        <SettingRow index={2} icon="profile" tone="brand" title="Identifiant" hint={user.username} />
        <SettingRow index={3} icon="zone" tone="accent" title="Rattachement" hint={localityName ?? 'Localité non renseignée'} />
        <SettingRow index={4} icon="info" tone="neutral" title="Mot de passe" hint="Pour le changer, contactez votre superviseur ou l’administrateur." />
        <OfflineRows index={5} />
      </View>
    </ScrollView>
  )
}
