// P-B3 : file d'attente hors connexion. Un signalement qui ne peut pas partir (pas de réseau)
// est gardé sur le téléphone avec un identifiant unique, puis renvoyé automatiquement
// au retour du réseau. Seuls les champs du contrat sont envoyés ; l'élément est retiré dès l'envoi réussi.
import AsyncStorage from '@react-native-async-storage/async-storage'
import { useCallback, useEffect, useSyncExternalStore } from 'react'
import { AppState } from 'react-native'
import { api, ApiError, type OrientationRules, type ReportInput, type VigilanceLevel } from './api'

const KEY = 'vigie_outbox'
const RULES_KEY = 'vigie_rules_cache'

export interface Pending { client_ref: string; recorded_at: string; payload: ReportInput }

let queue: Pending[] = []
let loaded = false
let flushing = false
const listeners = new Set<() => void>()
const emit = () => listeners.forEach((l) => l())

async function load() {
  if (loaded) return
  loaded = true
  try {
    queue = JSON.parse((await AsyncStorage.getItem(KEY)) ?? '[]')
  } catch {
    queue = []
  }
  emit()
}
const save = () => AsyncStorage.setItem(KEY, JSON.stringify(queue)).catch(() => {})

function newRef() {
  const rnd = () => Math.random().toString(36).slice(2, 10)
  return `off-${Date.now().toString(36)}-${rnd()}${rnd()}`
}

export async function enqueue(payload: ReportInput) {
  await load()
  const item = { client_ref: newRef(), recorded_at: new Date().toISOString(), payload }
  queue = [...queue, item]
  emit()
  await save()
  return item
}

/** Renvoie les signalements en attente ; s'arrête au premier échec réseau. */
export async function flush(): Promise<number> {
  await load()
  if (flushing || queue.length === 0) return 0
  flushing = true
  let sent = 0
  try {
    for (const item of [...queue]) {
      try {
        await api.createReport(item.payload)
      } catch (err) {
        if (err instanceof ApiError && (err.unreachable || err.status >= 500 || err.status === 429)) break
        // Refus définitif (ex. localité désactivée) : on retire l'élément pour ne pas bloquer la file.
      }
      queue = queue.filter((q) => q.client_ref !== item.client_ref)
      sent++
      emit()
      await save()
    }
  } finally {
    flushing = false
  }
  return sent
}

export function useOutbox() {
  const count = useSyncExternalStore(
    (l) => { listeners.add(l); return () => listeners.delete(l) },
    () => queue.length,
  )
  useEffect(() => {
    load().then(() => flush().catch(() => {}))
    // Nouvel essai au retour dans l'application et toutes les 30 s.
    const sub = AppState.addEventListener('change', (st) => { if (st === 'active') flush().catch(() => {}) })
    const timer = setInterval(() => { if (queue.length) flush().catch(() => {}) }, 30_000)
    return () => { sub.remove(); clearInterval(timer) }
  }, [])
  const retry = useCallback(() => flush(), [])
  return { count, retry }
}

// Règles d'orientation gardées sur le téléphone pour orienter même sans réseau.
export const cacheRules = (r: OrientationRules) => AsyncStorage.setItem(RULES_KEY, JSON.stringify(r)).catch(() => {})
export async function cachedRules(): Promise<OrientationRules | null> {
  try {
    const raw = await AsyncStorage.getItem(RULES_KEY)
    return raw ? (JSON.parse(raw) as OrientationRules) : null
  } catch {
    return null
  }
}

/** Orientation provisoire hors réseau, à partir des règles publiées par le serveur (mises en cache). */
export function localLevel(rules: OrientationRules, syndromeCode: string | undefined, answers: Record<string, boolean>, household: number): VigilanceLevel {
  const keys = new Set(rules.questions.filter((q) => !syndromeCode || q.syndrome_codes.includes(syndromeCode)).map((q) => q.key))
  if (Object.entries(answers).some(([k, v]) => v && keys.has(k))) return 'high'
  if (household >= 3) return 'moderate'
  return 'low'
}

/** Lecture avec repli : en cas d'absence de réseau, renvoie la dernière valeur gardée. */
export async function withCache<T>(key: string, fetcher: () => Promise<T>): Promise<T> {
  try {
    const value = await fetcher()
    AsyncStorage.setItem(`vigie_cache_${key}`, JSON.stringify(value)).catch(() => {})
    return value
  } catch (err) {
    if (err instanceof ApiError && err.unreachable) {
      const raw = await AsyncStorage.getItem(`vigie_cache_${key}`).catch(() => null)
      if (raw) return JSON.parse(raw) as T
    }
    throw err
  }
}
