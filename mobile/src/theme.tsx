// Thème clair / sombre de l'application ASC, aux couleurs du logo (vert + orange).
// Le choix est mémorisé sur l'appareil ; à défaut, on suit le réglage du téléphone.
import AsyncStorage from '@react-native-async-storage/async-storage'
import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'
import { StyleSheet, useColorScheme } from 'react-native'
import type { VigilanceLevel } from './api'

export type ThemeMode = 'light' | 'dark'

const light = {
  navy: '#0F2417', // encre (titres)
  brand: '#1A8540', // vert du logo (texte blanc lisible)
  brandDark: '#156D34', // vert pour texte sur fond clair
  brandSoft: '#DDF1E3',
  logoGreen: '#1E8B3C',
  accent: '#F39200', // orange du logo
  accentText: '#B86E00',
  accentSoft: '#FDEBD0',
  bg: '#EEF7F0',
  blobA: '#CDEBD5',
  blobB: '#FDE7C8',
  surface: '#FFFFFF',
  glass: 'rgba(255,255,255,0.82)',
  field: '#F4F9F5',
  line: '#D6E7DB',
  text: '#0F2417',
  muted: '#5E6F64',
  neutralSoft: '#EEF2EF',
  danger: '#B4232F',
  dangerSoft: '#FBE7E9',
  dangerSolid: '#B4232F', // fond plein (texte blanc)
  warn: '#9A5B00',
  warnSoft: '#FDF1DC',
  ok: '#1F7A3F',
  okSoft: '#E5F4EA',
  shadow: '#0F2417',
}
export type Palette = typeof light

const dark: Palette = {
  navy: '#EAF3EC',
  brand: '#1A8540',
  brandDark: '#5FD38A',
  brandSoft: '#183A25',
  logoGreen: '#3CC46C',
  accent: '#F39200',
  accentText: '#F5A623',
  accentSoft: '#3A2A10',
  bg: '#0C130E',
  blobA: '#123020',
  blobB: '#2B200C',
  surface: '#152019',
  glass: 'rgba(21,32,25,0.9)',
  field: '#1B2820',
  line: '#26372C',
  text: '#EAF3EC',
  muted: '#9BAFA2',
  neutralSoft: '#202C24',
  danger: '#FF7A7A',
  dangerSoft: '#3A1D20',
  dangerSolid: '#B4232F',
  warn: '#F5B544',
  warnSoft: '#3A2E14',
  ok: '#5FD38A',
  okSoft: '#173322',
  shadow: '#000000',
}

export type Tone = 'brand' | 'accent' | 'warn' | 'danger' | 'neutral'
export const VIGILANCE_TONE: Record<VigilanceLevel, Tone> = { low: 'brand', moderate: 'warn', high: 'danger' }
const VIGILANCE_LABELS: Record<VigilanceLevel, string> = { low: 'Vigilance faible', moderate: 'Vigilance modérée', high: 'Vigilance élevée' }

function build(mode: ThemeMode) {
  const c = mode === 'dark' ? dark : light
  const tones: Record<Tone, { fg: string; soft: string }> = {
    brand: { fg: mode === 'dark' ? c.brandDark : c.brand, soft: c.brandSoft },
    accent: { fg: c.accentText, soft: c.accentSoft },
    warn: { fg: c.warn, soft: c.warnSoft },
    danger: { fg: c.danger, soft: c.dangerSoft },
    neutral: { fg: c.muted, soft: c.neutralSoft },
  }
  const vigilance = Object.fromEntries(
    (Object.keys(VIGILANCE_TONE) as VigilanceLevel[]).map((k) => [k, { label: VIGILANCE_LABELS[k], color: tones[VIGILANCE_TONE[k]].fg, soft: tones[VIGILANCE_TONE[k]].soft }]),
  ) as Record<VigilanceLevel, { label: string; color: string; soft: string }>
  const s = StyleSheet.create({
    blob: { position: 'absolute', borderRadius: 999, opacity: 0.9 },
    button: { minHeight: 50, borderRadius: 999, paddingHorizontal: 18, alignItems: 'center', justifyContent: 'center', borderWidth: 1 },
    buttonText: { fontSize: 16, fontWeight: '700' },
    chips: { flexDirection: 'row', flexWrap: 'wrap', gap: 8 },
    chip: { minHeight: 46, paddingHorizontal: 14, borderRadius: 23, borderWidth: 1.5, borderColor: c.line, backgroundColor: c.surface, justifyContent: 'center' },
    chipActive: { backgroundColor: c.brand, borderColor: c.brand },
    chipText: { fontSize: 16, color: c.text },
    chipTextActive: { color: '#fff', fontWeight: '700' },
    section: { marginBottom: 20 },
    sectionTitle: { fontSize: 17, fontWeight: '700', color: c.navy, marginBottom: 8 },
    hint: { fontSize: 14, color: c.muted, marginBottom: 8 },
    card: {
      backgroundColor: c.surface, borderRadius: 16, padding: 16, borderWidth: 1, borderColor: c.line, marginBottom: 12,
      shadowColor: c.shadow, shadowOpacity: mode === 'dark' ? 0.3 : 0.04, shadowRadius: 10, shadowOffset: { width: 0, height: 4 }, elevation: 1,
    },
    itemTitle: { flex: 1, fontSize: 17, fontWeight: '700', color: c.text },
    itemDesc: { fontSize: 15, color: c.muted, marginTop: 6, lineHeight: 21 },
    itemFooter: { fontSize: 14, fontWeight: '800', marginTop: 10 },
    hero: { borderRadius: 18, padding: 18, marginBottom: 14, flexDirection: 'row', alignItems: 'center', gap: 14, overflow: 'hidden' },
    heroGlow: { position: 'absolute', width: 220, height: 220, borderRadius: 110, right: -60, top: -110, opacity: 0.8 },
    choice: {
      width: '48%', minHeight: 104, backgroundColor: c.surface, borderRadius: 16, borderWidth: 1, borderColor: c.line,
      alignItems: 'center', justifyContent: 'center', padding: 12,
    },
    notice: { borderRadius: 14, padding: 12, marginBottom: 12 },
    input: { minHeight: 54, borderWidth: 1.5, borderColor: c.line, borderRadius: 16, paddingHorizontal: 16, fontSize: 17, backgroundColor: c.field, color: c.text },
    muted: { color: c.muted, fontSize: 14 },
    title: { fontSize: 22, fontWeight: '800', color: c.navy },
  })
  return { mode, colors: c, tones, vigilance, s }
}

export type Theme = ReturnType<typeof build> & { toggle: () => void; setMode: (m: ThemeMode) => void }

const THEMES = { light: build('light'), dark: build('dark') }
const KEY = 'vigie_theme'
const ThemeContext = createContext<Theme | null>(null)

export function ThemeProvider({ children }: { children: ReactNode }) {
  const system = useColorScheme()
  const [chosen, setChosen] = useState<ThemeMode | null>(null)

  useEffect(() => {
    AsyncStorage.getItem(KEY)
      .then((v) => {
        if (v === 'light' || v === 'dark') setChosen(v)
      })
      .catch(() => {})
  }, [])

  const setMode = useCallback((m: ThemeMode) => {
    setChosen(m)
    AsyncStorage.setItem(KEY, m).catch(() => {})
  }, [])

  const mode: ThemeMode = chosen ?? (system === 'dark' ? 'dark' : 'light')
  const value = useMemo<Theme>(
    () => ({ ...THEMES[mode], setMode, toggle: () => setMode(mode === 'dark' ? 'light' : 'dark') }),
    [mode, setMode],
  )
  return <ThemeContext.Provider value={value}>{children}</ThemeContext.Provider>
}

export function useTheme() {
  const ctx = useContext(ThemeContext)
  if (!ctx) throw new Error('useTheme doit être utilisé dans <ThemeProvider>')
  return ctx
}
