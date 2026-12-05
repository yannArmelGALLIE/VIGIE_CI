import { useEffect, useRef, useState } from 'react'
import { Animated, Easing, Pressable, Text, View, type LayoutRectangle } from 'react-native'
import { useSafeAreaInsets } from 'react-native-safe-area-context'
import { api } from '../api'
import { Icon, type IconName } from '../icons'
import { BrandLogo } from '../Logo'
import { animateLayout, Appear, MOTION, prefersReducedMotion } from '../motion'
import { useSession } from '../session'
import { Backdrop, useTheme } from '../ui'
import { PreventionScreen } from './PreventionScreen'
import { useOutbox } from '../offline'
import { ProfileScreen } from './ProfileScreen'
import { ReportScreen } from './ReportScreen'
import { ReportsScreen } from './ReportsScreen'
import { RulesScreen } from './RulesScreen'

type TabKey = 'report' | 'reports' | 'prevention' | 'rules' | 'profile'
interface Tab { key: TabKey; label: string; icon: IconName }

const ASC_TABS: Tab[] = [
  { key: 'report', label: 'Signaler', icon: 'report' },
  { key: 'reports', label: 'Ma zone', icon: 'zone' },
  { key: 'prevention', label: 'Prévention', icon: 'megaphone' },
  { key: 'rules', label: 'Règles', icon: 'rules' },
  { key: 'profile', label: 'Profil', icon: 'profile' },
]
function initials(name: string) {
  return name.split(/\s+/).filter(Boolean).slice(0, 2).map((w) => w[0]!.toUpperCase()).join('')
}

export function MainScreen() {
  const { colors, mode } = useTheme()
  const { user } = useSession()
  const TABS = ASC_TABS
  const outbox = useOutbox()
  const insets = useSafeAreaInsets()
  const [tab, setTab] = useState<TabKey>('report')
  const [direction, setDirection] = useState(1)
  // Changement d'onglet : sens du glissement selon la position, pastille animée.
  const go = (next: TabKey) => {
    if (next === tab) return
    const idx = (k: TabKey) => TABS.findIndex((x) => x.key === k)
    setDirection(idx(next) > idx(tab) ? 1 : -1)
    animateLayout()
    setTab(next)
  }
  const [refreshKey, setRefreshKey] = useState(0)
  const [ascLocalityName, setLocalityName] = useState<string | null>(null)
  const localityName = ascLocalityName
  const localityId = user?.locality_id ?? null

  // Cadre de l'onglet actif : il glisse jusqu'à la position et la largeur mesurées de l'onglet choisi.
  const [tabLayouts, setTabLayouts] = useState<Partial<Record<TabKey, LayoutRectangle>>>({})
  const [indicatorX] = useState(() => new Animated.Value(0))
  const [indicatorW] = useState(() => new Animated.Value(0))
  const placed = useRef(false)
  useEffect(() => {
    const target = tabLayouts[tab]
    if (!target) return
    if (!placed.current || prefersReducedMotion()) {
      placed.current = true
      indicatorX.setValue(target.x)
      indicatorW.setValue(target.width)
      return
    }
    const opts = { duration: MOTION.nav, easing: Easing.inOut(Easing.cubic), useNativeDriver: false }
    const anim = Animated.parallel([
      Animated.timing(indicatorX, { toValue: target.x, ...opts }),
      Animated.timing(indicatorW, { toValue: target.width, ...opts }),
    ])
    anim.start()
    return () => anim.stop()
  }, [tab, tabLayouts, indicatorX, indicatorW])

  useEffect(() => {
    if (!user?.district_id) return
    api
      .localities(user.district_id)
      .then((list) => setLocalityName(list.find((l) => l.id === user.locality_id)?.name ?? null))
      .catch(() => {})
  }, [user?.district_id, user?.locality_id])

  return (
    <View style={{ flex: 1, backgroundColor: colors.bg }}>
      <Backdrop />
      <View style={{ paddingTop: insets.top + 12, paddingHorizontal: 20, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
        <BrandLogo size={22} />
        <Pressable
          onPress={() => go('profile')}
          accessibilityRole="button"
          accessibilityLabel="Ouvrir mon profil"
          hitSlop={8}
          style={({ pressed }) => ({
            flexDirection: 'row', alignItems: 'center', gap: 8, paddingLeft: 4, paddingRight: 14, minHeight: 42, borderRadius: 999,
            backgroundColor: colors.glass, borderWidth: 1, borderColor: colors.line, opacity: pressed ? 0.8 : 1,
          })}
        >
          <View style={{ width: 34, height: 34, borderRadius: 17, backgroundColor: colors.brand, alignItems: 'center', justifyContent: 'center' }}>
            <Text style={{ color: '#fff', fontSize: 13, fontWeight: '800' }}>{user ? initials(user.full_name) : ''}</Text>
          </View>
          <Text style={{ color: colors.brandDark, fontSize: 14, fontWeight: '700', maxWidth: 140 }} numberOfLines={1}>Profil</Text>
        </Pressable>
      </View>
      <View style={{ paddingHorizontal: 20, paddingTop: 10, paddingBottom: 10 }}>
        <Appear key={tab} from={{ x: 0, y: 6 }} duration={MOTION.screen - 100}>
          <Text style={{ color: colors.text, fontSize: 28, fontWeight: '800', letterSpacing: -0.4 }}>{TABS.find((t) => t.key === tab)?.label}</Text>
        </Appear>
        <Text style={{ color: colors.muted, fontSize: 14 }} numberOfLines={1}>
          {user?.full_name}{localityName ? ` · ${localityName}` : ''}
        </Text>
      </View>
      {outbox.count > 0 && (
        <Pressable
          onPress={() => { outbox.retry() }}
          accessibilityRole="button"
          accessibilityLabel="Réessayer l’envoi des signalements en attente"
          style={{ flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 8, backgroundColor: colors.accentSoft, paddingVertical: 6, paddingHorizontal: 14, marginHorizontal: 20, marginBottom: 6, borderRadius: 999 }}
        >
          <Icon name="offline" size={15} color={colors.accentText} />
          <Text style={{ color: colors.accentText, fontSize: 13, fontWeight: '700' }}>
            {outbox.count} signalement(s) en attente de réseau · Réessayer
          </Text>
        </Pressable>
      )}

      <Appear key={tab} from={{ x: direction * 28, y: 0 }} duration={MOTION.screen} style={{ flex: 1 }}>
        {tab === 'report' && <ReportScreen localityId={localityId} onSent={() => setRefreshKey((k) => k + 1)} />}
        {tab === 'reports' && <ReportsScreen refreshKey={refreshKey} />}
        {tab === 'prevention' && <PreventionScreen localityId={localityId} />}
        {tab === 'rules' && <RulesScreen />}
        {tab === 'profile' && <ProfileScreen localityName={localityName} onNewReport={() => go('report')} />}
      </Appear>

      {/* Barre d'onglets : le cadre blanc glisse vers l'onglet actif, qui s'élargit avec son libellé. */}
      <View
        accessibilityRole="tablist"
        style={{
          flexDirection: 'row', alignSelf: 'center', alignItems: 'center', gap: 6, padding: 6, marginBottom: insets.bottom + 10, borderRadius: 999,
          backgroundColor: colors.brand, shadowColor: colors.shadow, shadowOpacity: mode === 'dark' ? 0.5 : 0.18, shadowRadius: 18,
          shadowOffset: { width: 0, height: 8 }, elevation: 6,
        }}
      >
        <Animated.View
          pointerEvents="none"
          style={{
            position: 'absolute', top: 6, left: 0, height: 48, borderRadius: 24, backgroundColor: colors.surface,
            width: indicatorW, transform: [{ translateX: indicatorX }],
            shadowColor: '#000', shadowOpacity: 0.15, shadowRadius: 6, shadowOffset: { width: 0, height: 2 }, elevation: 2,
          }}
        />
        {TABS.map((t) => {
          const active = t.key === tab
          return (
            <Pressable
              key={t.key}
              onPress={() => go(t.key)}
              onLayout={(e) => {
                const l = e.nativeEvent.layout
                setTabLayouts((prev) => (prev[t.key]?.x === l.x && prev[t.key]?.width === l.width ? prev : { ...prev, [t.key]: l }))
              }}
              accessibilityRole="tab"
              accessibilityLabel={t.label}
              accessibilityState={{ selected: active }}
              style={({ pressed }) => ({
                height: 48, minWidth: 48, borderRadius: 24, flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 6,
                paddingHorizontal: active ? 16 : 0, opacity: pressed ? 0.8 : 1,
              })}
            >
              <Icon name={t.icon} size={20} color={active ? colors.brandDark : '#fff'} strokeWidth={active ? 2.4 : 2} />
              {active && <Text style={{ color: colors.brandDark, fontSize: 15, fontWeight: '700' }}>{t.label}</Text>}
            </Pressable>
          )
        })}
      </View>
    </View>
  )
}
