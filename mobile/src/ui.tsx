// Composants d'interface : gros boutons, contrastes forts, vocabulaire simple (NF — Accessibilité).
// Toutes les couleurs viennent du thème courant (clair / sombre) via useTheme().
import type { ReactNode } from 'react'
import { ActivityIndicator, Pressable, Text, View, type ViewStyle } from 'react-native'
import { Icon, type IconName } from './icons'
import { Appear } from './motion'
import { useTheme, type Tone } from './theme'

export { useTheme, VIGILANCE_TONE, type Tone } from './theme'

export function Button({ title, onPress, kind = 'primary', size = 'normal', disabled, loading, style, icon }: {
  title: string
  onPress: () => void
  kind?: 'primary' | 'ghost' | 'danger'
  /** compact : bouton plus bas, texte plus petit, sur une seule ligne (colonnes étroites). */
  size?: 'normal' | 'compact'
  disabled?: boolean
  loading?: boolean
  style?: ViewStyle
  icon?: IconName
}) {
  const { colors, s } = useTheme()
  const bg = kind === 'primary' ? colors.brand : kind === 'danger' ? colors.dangerSolid : colors.surface
  const fg = kind === 'ghost' ? colors.brandDark : '#fff'
  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      disabled={disabled || loading}
      style={({ pressed }) => [
        s.button,
        size === 'compact' && { minHeight: 44, paddingHorizontal: 12 },
        { backgroundColor: bg, borderColor: kind === 'ghost' ? colors.line : bg, opacity: disabled ? 0.5 : pressed ? 0.85 : 1, transform: [{ scale: pressed ? 0.97 : 1 }] },
        style,
      ]}
    >
      {loading ? (
        <ActivityIndicator color={fg} />
      ) : (
        <View style={{ flexDirection: 'row', alignItems: 'center', gap: size === 'compact' ? 6 : 8 }}>
          {icon && <Icon name={icon} size={size === 'compact' ? 17 : 20} color={fg} />}
          <Text
            style={[s.buttonText, { color: fg }, size === 'compact' && { fontSize: 15 }]}
            numberOfLines={1}
            adjustsFontSizeToFit
            minimumFontScale={0.85}
          >
            {title}
          </Text>
        </View>
      )}
    </Pressable>
  )
}

/** Choix unique sous forme de « pastilles » faciles à toucher. */
export function Chips<T extends string>({ options, value, onChange }: {
  options: { value: T; label: string }[]
  value: T | null
  onChange: (v: T) => void
}) {
  const { s } = useTheme()
  return (
    <View style={s.chips}>
      {options.map((o) => {
        const active = o.value === value
        return (
          <Pressable
            key={o.value}
            accessibilityRole="radio"
            accessibilityState={{ selected: active }}
            onPress={() => onChange(o.value)}
            style={[s.chip, active && s.chipActive]}
          >
            <Text style={[s.chipText, active && s.chipTextActive]}>{o.label}</Text>
          </Pressable>
        )
      })}
    </View>
  )
}

export function Section({ title, hint, children }: { title: string; hint?: string; children: ReactNode }) {
  const { s } = useTheme()
  return (
    <View style={s.section}>
      <Text style={s.sectionTitle}>{title}</Text>
      {hint && <Text style={s.hint}>{hint}</Text>}
      {children}
    </View>
  )
}

export function Card({ children, style }: { children: ReactNode; style?: ViewStyle }) {
  const { s } = useTheme()
  return <View style={[s.card, style]}>{children}</View>
}

// ----- Cartes façon « liste de tâches » : tuile d'icône, titre, pastille d'état, description, pied coloré -----

export function IconTile({ icon, tone = 'brand', size = 44 }: { icon: IconName; tone?: Tone; size?: number }) {
  const { tones } = useTheme()
  return (
    <View style={{ width: size, height: size, borderRadius: 12, backgroundColor: tones[tone].soft, alignItems: 'center', justifyContent: 'center' }}>
      <Icon name={icon} color={tones[tone].fg} size={size * 0.5} />
    </View>
  )
}

export function Pill({ label, tone = 'brand' }: { label: string; tone?: Tone }) {
  const { tones } = useTheme()
  return (
    <View style={{ backgroundColor: tones[tone].soft, borderRadius: 8, paddingHorizontal: 10, paddingVertical: 4 }}>
      <Text style={{ color: tones[tone].fg, fontSize: 13, fontWeight: '700' }}>{label}</Text>
    </View>
  )
}

export function ItemCard({ icon, tone = 'brand', title, pill, description, footer, footerTone = 'brand', right, style, index = 0 }: {
  icon: IconName
  tone?: Tone
  title: string
  pill?: { label: string; tone: Tone }
  description?: ReactNode
  footer?: string
  footerTone?: Tone
  right?: ReactNode
  style?: ViewStyle
  /** rang dans la liste : décale l'apparition (effet cascade) */
  index?: number
}) {
  const { s, tones } = useTheme()
  return (
    <Appear index={index}>
      <View style={[s.card, { flexDirection: 'row', gap: 14 }, style]}>
        <IconTile icon={icon} tone={tone} />
        <View style={{ flex: 1 }}>
          <View style={{ flexDirection: 'row', alignItems: 'flex-start', gap: 8 }}>
            <Text style={s.itemTitle}>{title}</Text>
            {pill && <Pill label={pill.label} tone={pill.tone} />}
          </View>
          {description !== undefined && <Text style={s.itemDesc}>{description}</Text>}
          {footer && <Text style={[s.itemFooter, { color: tones[footerTone].fg }]}>{footer}</Text>}
        </View>
        {right}
      </View>
    </Appear>
  )
}

/** Carte de mise en avant pleine couleur (bandeau du haut d'écran). */
export function HeroCard({ title, text, badge, tone = 'brand', index = 0 }: { title: string; text: string; badge?: string; tone?: 'brand' | 'danger'; index?: number }) {
  const { colors, s } = useTheme()
  const bg = tone === 'danger' ? colors.dangerSolid : colors.brand
  return (
    <Appear index={index} from={{ y: 10 }}>
      <View style={[s.hero, { backgroundColor: bg }]}>
        <View pointerEvents="none" style={[s.heroGlow, { backgroundColor: tone === 'danger' ? '#D9434F' : '#2FA35A' }]} />
        <View style={{ flex: 1 }}>
          <View style={{ flexDirection: 'row', alignItems: 'center', gap: 12 }}>
            <Text style={{ flex: 1, color: '#fff', fontSize: 19, fontWeight: '800' }}>{title}</Text>
            {badge && (
              <View style={{ backgroundColor: '#fff', borderRadius: 12, paddingHorizontal: 12, paddingVertical: 8 }}>
                <Text style={{ color: bg, fontWeight: '800', fontSize: 15 }}>{badge}</Text>
              </View>
            )}
          </View>
          <Text style={{ color: 'rgba(255,255,255,0.92)', fontSize: 15, marginTop: 6, lineHeight: 21 }}>{text}</Text>
        </View>
      </View>
    </Appear>
  )
}

/** Tuile de chiffre clé, fond teinté. */
export function StatTile({ value, label, tone = 'brand', index = 0 }: { value: string | number; label: string; tone?: Tone; index?: number }) {
  const { colors, tones } = useTheme()
  return (
    <Appear index={index} style={{ flex: 1 }}>
      <View style={{ flex: 1, backgroundColor: tones[tone].soft, borderRadius: 14, paddingVertical: 14, alignItems: 'center' }}>
        <Text style={{ color: tones[tone].fg, fontSize: 24, fontWeight: '800' }}>{value}</Text>
        <Text style={{ color: colors.muted, fontSize: 13, marginTop: 2, textAlign: 'center' }}>{label}</Text>
      </View>
    </Appear>
  )
}

/** Tuile carrée sélectionnable (icône + libellé), grille de choix. */
export function ChoiceTile({ icon, label, selected, onPress, tone = 'brand', index = 0 }: {
  icon: IconName
  label: string
  selected: boolean
  onPress: () => void
  tone?: Tone
  index?: number
}) {
  const { colors, s, tones } = useTheme()
  return (
    <Appear index={index} style={{ width: '48%' }}>
      <Pressable
        accessibilityRole="radio"
        accessibilityState={{ selected }}
        onPress={onPress}
        style={({ pressed }) => [
          s.choice,
          { width: '100%' },
          selected && { borderColor: colors.brand, backgroundColor: colors.brandSoft, borderWidth: 2 },
          { opacity: pressed ? 0.85 : 1, transform: [{ scale: pressed ? 0.97 : 1 }] },
        ]}
      >
        <Icon name={icon} size={30} color={selected ? tones.brand.fg : tones[tone].fg} />
        <Text style={{ color: colors.text, fontSize: 15, fontWeight: selected ? '800' : '600', textAlign: 'center', marginTop: 8 }}>{label}</Text>
      </Pressable>
    </Appear>
  )
}

/** Ligne de réglage : tuile d'icône, titre, aide, contrôle à droite. */
export function SettingRow({ icon, tone = 'neutral', title, hint, right, index = 0 }: { icon: IconName; tone?: Tone; title: string; hint?: string; right?: ReactNode; index?: number }) {
  const { s } = useTheme()
  return (
    <Appear index={index}>
      <View style={[s.card, { flexDirection: 'row', alignItems: 'center', gap: 14, marginBottom: 10 }]}>
        <IconTile icon={icon} tone={tone} size={40} />
        <View style={{ flex: 1 }}>
          <Text style={s.itemTitle}>{title}</Text>
          {hint && <Text style={[s.itemDesc, { marginTop: 2 }]}>{hint}</Text>}
        </View>
        {right}
      </View>
    </Appear>
  )
}

export function Notice({ children, kind = 'error' }: { children: ReactNode; kind?: 'error' | 'info' | 'warn' }) {
  const { s, tones } = useTheme()
  const t = tones[kind === 'error' ? 'danger' : kind === 'warn' ? 'warn' : 'brand']
  return (
    <View style={[s.notice, { backgroundColor: t.soft }]}>
      <Text style={{ color: t.fg, fontSize: 15 }}>{children}</Text>
    </View>
  )
}

/** Fond commun à tous les écrans : teinte claire (ou sombre) + halos vert et orange. */
export function Backdrop() {
  const { colors, s } = useTheme()
  return (
    <>
      <View pointerEvents="none" style={[s.blob, { top: -120, right: -90, width: 320, height: 320, backgroundColor: colors.blobA }]} />
      <View pointerEvents="none" style={[s.blob, { top: 160, left: -140, width: 300, height: 300, backgroundColor: colors.blobB }]} />
    </>
  )
}

export function Loading() {
  const { colors } = useTheme()
  return <ActivityIndicator style={{ marginVertical: 24 }} color={colors.brand} size="large" />
}
