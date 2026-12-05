// Icônes Lucide (lucide-react-native, rendu via react-native-svg).
import {
  Activity,
  Bell,
  BellRing,
  BookOpen,
  Calendar,
  Check,
  ChevronRight,
  CircleDot,
  CirclePlus,
  Droplets,
  Info,
  ListOrdered,
  LogOut,
  type LucideIcon,
  MapPin,
  Moon,
  Plus,
  Megaphone,
  ShieldCheck,
  Sun,
  Thermometer,
  UserRound,
  Users,
  Wind,
  Volume2,
  Square,
  Send,
  WifiOff,
  Languages,
  House,
  ArrowLeftRight,
} from 'lucide-react-native'

const ICONS = {
  thermometer: Thermometer,
  cough: Wind,
  droplet: Droplets,
  rash: CircleDot,
  pulse: Activity,
  bell: Bell,
  alert: BellRing,
  megaphone: Megaphone,
  shield: ShieldCheck,
  calendar: Calendar,
  users: Users,
  info: Info,
  list: ListOrdered,
  check: Check,
  chevron: ChevronRight,
  report: CirclePlus,
  zone: MapPin,
  rules: BookOpen,
  profile: UserRound,
  logout: LogOut,
  moon: Moon,
  sun: Sun,
  plus: Plus,
  volume: Volume2,
  stop: Square,
  send: Send,
  offline: WifiOff,
  language: Languages,
  home: House,
  swap: ArrowLeftRight,
} satisfies Record<string, LucideIcon>

export type IconName = keyof typeof ICONS

export function Icon({ name, size = 22, color, strokeWidth = 2 }: { name: IconName; size?: number; color: string; strokeWidth?: number }) {
  const Cmp = ICONS[name]
  return <Cmp size={size} color={color} strokeWidth={strokeWidth} />
}

/** Icône associée à chaque syndrome (code du référentiel). */
export function syndromeIcon(code: string | undefined): IconName {
  switch (code) {
    case 'fever_rash': return 'rash'
    case 'fever_cough': return 'cough'
    case 'acute_diarrhea': return 'droplet'
    case 'fever_only': return 'thermometer'
    default: return 'pulse'
  }
}
