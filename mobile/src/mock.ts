// API simulée pour le mode démo (aucun serveur ni base de données).
// Données FICTIVES. Les questions et règles d'orientation ci-dessous ne sont PAS
// un protocole médical validé : elles servent uniquement à montrer l'interface.
import type {
  CurrentUser,
  Locality,
  OrientationRules,
  Page,
  PreventionMessage,
  Report,
  ReportCreated,
  ReportInput,
  Syndrome,
  VigilanceLevel,
} from './api'

const DISTRICT = 'district-bouake-demo'
const KOKO = 'loc-koko'
const DAY = 86_400_000

export const DEMO_ASC: CurrentUser = {
  id: 'user-asc_demo',
  username: 'asc_demo',
  full_name: 'Moussa Koné',
  role: 'asc',
  district_id: DISTRICT,
  locality_id: KOKO,
}

const LOC_NAMES = ['Air France', 'Ahougnansou', 'Belleville', 'Broukro', 'Dar-Es-Salam', 'Kennedy', 'Koko', 'Nimbo', 'Sokoura']
const locId = (name: string) => `loc-${name.toLowerCase().replace(/[^a-z]/g, '')}`
const localities: Locality[] = [
  ...LOC_NAMES.map((name) => ({ id: locId(name), district_id: DISTRICT, name, is_active: true })),
  ...['Korhogo Centre', 'Petit Paris'].map((name) => ({ id: locId(name), district_id: 'district-korhogo-demo', name, is_active: true })),
]

const syndromes: Syndrome[] = [
  { id: 'syn-fever-rash', code: 'fever_rash', name: 'Fièvre avec éruption', description: 'Fièvre accompagnée d’une éruption cutanée.', is_active: true },
  { id: 'syn-fever-cough', code: 'fever_cough', name: 'Fièvre et toux', description: 'Fièvre accompagnée de toux.', is_active: true },
  { id: 'syn-acute-diarrhea', code: 'acute_diarrhea', name: 'Diarrhée aiguë', description: 'Selles liquides fréquentes d’apparition récente.', is_active: true },
  { id: 'syn-fever-only', code: 'fever_only', name: 'Fièvre seule', description: 'Fièvre sans autre signe associé déclaré.', is_active: true },
]

const DISCLAIMER =
  'Démonstration : règles fictives, non validées par une autorité sanitaire. Cet outil ne pose pas de diagnostic ; en cas de doute, orientez vers le centre de santé.'

const rules: OrientationRules = {
  version: 'demo-0 (fictif, non validé)',
  source_urls: [],
  questions: [
    { key: 'difficulty_breathing', label: 'Difficulté à respirer ?', syndrome_codes: ['fever_cough', 'fever_only', 'fever_rash'] },
    { key: 'unable_to_drink', label: 'Incapable de boire ou de s’alimenter ?', syndrome_codes: ['fever_cough', 'fever_only', 'fever_rash', 'acute_diarrhea'] },
    { key: 'unusual_drowsiness', label: 'Somnolence ou confusion inhabituelle ?', syndrome_codes: ['fever_cough', 'fever_only', 'fever_rash', 'acute_diarrhea'] },
    { key: 'blood_in_stool', label: 'Présence de sang dans les selles ?', syndrome_codes: ['acute_diarrhea'] },
  ],
  levels: [
    { code: 'low', label: 'Vigilance faible', message: 'Surveiller l’évolution et revenir signaler en cas d’aggravation. (exemple fictif)' },
    { code: 'moderate', label: 'Vigilance modérée', message: 'Consulter au centre de santé dans les prochaines 24 heures. (exemple fictif)' },
    { code: 'high', label: 'Vigilance élevée', message: 'Se rendre sans délai au centre de santé le plus proche ou appeler les secours (SAMU 185, pompiers 180). (exemple fictif)' },
  ],
  rules: [
    { priority: 1, description: 'Au moins une réponse « oui » à une question de signe de danger → vigilance élevée.', level: 'high' },
    { priority: 2, description: 'Trois personnes ou plus touchées dans le foyer → vigilance modérée.', level: 'moderate' },
    { priority: 3, description: 'Sinon → vigilance faible.', level: 'low' },
  ],
  disclaimer: DISCLAIMER,
}

function vigilanceOf(input: Pick<ReportInput, 'severity_answers' | 'household_count'> & { syndrome_id?: string }): VigilanceLevel {
  const code = syndromes.find((x) => x.id === input.syndrome_id)?.code
  const keys = new Set(rules.questions.filter((q) => !code || q.syndrome_codes.includes(code)).map((q) => q.key))
  if (Object.entries(input.severity_answers).some(([k, v]) => v && keys.has(k))) return 'high'
  if (input.household_count >= 3) return 'moderate'
  return 'low'
}

const isoDay = (t: number) => new Date(t).toISOString().slice(0, 10)
const now = Date.now()

const reports: Report[] = [
  ['syn-acute-diarrhea', 1, '0-4', 'female', 2, { unable_to_drink: true }],
  ['syn-acute-diarrhea', 2, '5-14', 'male', 3, {}],
  ['syn-fever-cough', 3, '25-44', 'female', 1, {}],
  ['syn-acute-diarrhea', 4, '45-64', 'male', 1, {}],
  ['syn-fever-only', 6, '15-24', 'unspecified', 1, {}],
  ['syn-fever-rash', 9, '0-4', 'male', 2, {}],
].map(([syndrome_id, ago, age_group, sex, household_count, severity_answers], i) => {
  const answers = severity_answers as Record<string, boolean>
  const created = now - (ago as number) * DAY
  return {
    id: `rep-demo-${i + 1}`,
    syndrome_id: syndrome_id as string,
    locality_id: KOKO,
    onset_date: isoDay(created - DAY),
    age_group: age_group as string,
    sex: sex as string,
    household_count: household_count as number,
    severity_answers: answers,
    vigilance_level: vigilanceOf({ severity_answers: answers, household_count: household_count as number }),
    source: 'asc' as const,
    created_at: new Date(created).toISOString(),
  }
})

const messages: PreventionMessage[] = [
  {
    id: 'msg-demo-1',
    title: 'Hausse des diarrhées à Koko',
    content:
      'Une augmentation des signalements de diarrhée aiguë est observée dans votre zone. Rappelez aux familles de se laver les mains au savon, de boire une eau traitée ou bouillie et de consulter rapidement en cas de signes de déshydratation. (message de démonstration)',
    syndrome_id: 'syn-acute-diarrhea',
    alert_id: 'alert-demo-koko',
    source_url: null,
    published_at: new Date(now - DAY / 2).toISOString(),
    is_priority: true,
  },
  {
    id: 'msg-demo-2',
    title: 'Fièvre et toux : gestes barrières',
    content:
      'Encouragez à couvrir la bouche en toussant, à aérer les pièces et à consulter si la fièvre dure plus de deux jours. (message de démonstration)',
    syndrome_id: 'syn-fever-cough',
    alert_id: null,
    source_url: null,
    published_at: new Date(now - 6 * DAY).toISOString(),
    is_priority: false,
  },
]
// Localités ciblées par chaque message (le premier ne concerne que Koko).
const targets: Record<string, string[]> = { 'msg-demo-1': [KOKO], 'msg-demo-2': localities.filter((l) => l.district_id === DISTRICT).map((l) => l.id) }


export class MockError extends Error {
  status: number
  code: string
  constructor(status: number, code: string, message: string) {
    super(message)
    this.status = status
    this.code = code
  }
}

const page = <T,>(items: T[]): Page<T> => ({ items, total: items.length, page: 1, page_size: Math.max(20, items.length), total_pages: items.length ? 1 : 0 })

type Query = Record<string, string | number | undefined>

export function mockRequest(method: string, path: string, body: unknown, query: Query = {}): unknown {
  const route = `${method} ${path}`
  switch (route) {
    case 'GET /auth/me':
      return DEMO_ASC
    case 'GET /localities':
      return query.district_id ? localities.filter((l) => l.district_id === query.district_id) : localities
    case 'GET /syndromes':
      return syndromes
    case 'GET /orientation/rules':
      return rules
    case 'GET /reports':
      return page([...reports].sort((a, b) => b.created_at.localeCompare(a.created_at)))
    case 'GET /prevention/messages':
      return page(messages.filter((m) => targets[m.id]?.includes(String(query.locality_id))))
    case 'POST /reports': {
      const input = body as ReportInput
      if (!input?.syndrome_id || !input.locality_id || !input.onset_date || !input.age_group || !input.sex) {
        throw new MockError(422, 'VALIDATION_ERROR', 'Formulaire incomplet.')
      }
      const level = vigilanceOf(input)
      const report: Report = {
        id: `rep-demo-${reports.length + 1}`,
        ...input,
        vigilance_level: level,
        source: 'asc',
        created_at: new Date().toISOString(),
      }
      reports.push(report)
      const created: ReportCreated = {
        id: report.id,
        source: report.source,
        vigilance_level: level,
        orientation: { message: rules.levels.find((l) => l.code === level)!.message, disclaimer: DISCLAIMER },
        created_at: report.created_at,
      }
      return created
    }
    default:
      throw new MockError(404, 'NOT_FOUND', `Route non disponible en mode démo : ${route}`)
  }
}
