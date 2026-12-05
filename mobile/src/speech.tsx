// P-B1 : lecture à voix haute (synthèse vocale du téléphone, hors ligne si la voix est installée)
// pour les personnes qui lisent difficilement.
import * as Speech from 'expo-speech'
import { useEffect, useState } from 'react'
import { Pressable, Text } from 'react-native'
import { Icon } from './icons'
import { useTheme } from './theme'

let current: string | null = null
const listeners = new Set<(id: string | null) => void>()
const setCurrent = (id: string | null) => {
  current = id
  listeners.forEach((l) => l(id))
}

export function speak(id: string, text: string, language = 'fr-FR') {
  Speech.stop()
  if (current === id) {
    setCurrent(null)
    return
  }
  setCurrent(id)
  Speech.speak(text, { language, rate: 0.92, onDone: () => setCurrent(null), onStopped: () => setCurrent(null), onError: () => setCurrent(null) })
}

export function stopSpeaking() {
  Speech.stop()
  setCurrent(null)
}

/** Bouton « Écouter / Arrêter ». */
export function ListenButton({ id, text, label = 'Écouter', language }: { id: string; text: string; label?: string; language?: string }) {
  const { colors } = useTheme()
  const [playing, setPlaying] = useState(current === id)
  useEffect(() => {
    const l = (cur: string | null) => setPlaying(cur === id)
    listeners.add(l)
    return () => { listeners.delete(l) }
  }, [id])
  useEffect(() => () => { if (current === id) stopSpeaking() }, [id])
  return (
    <Pressable
      onPress={() => speak(id, text, language)}
      accessibilityRole="button"
      accessibilityLabel={playing ? 'Arrêter la lecture' : `${label} à voix haute`}
      hitSlop={6}
      style={({ pressed }) => ({
        flexDirection: 'row', alignItems: 'center', gap: 6, alignSelf: 'flex-start', marginTop: 10, paddingHorizontal: 12, minHeight: 38,
        borderRadius: 999, backgroundColor: playing ? colors.accentSoft : colors.brandSoft, opacity: pressed ? 0.8 : 1,
      })}
    >
      <Icon name={playing ? 'stop' : 'volume'} size={16} color={playing ? colors.accentText : colors.brandDark} />
      <Text style={{ color: playing ? colors.accentText : colors.brandDark, fontWeight: '700', fontSize: 14 }}>{playing ? 'Arrêter' : label}</Text>
    </Pressable>
  )
}
