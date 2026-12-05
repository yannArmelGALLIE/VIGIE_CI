// P-B3 : état de la file hors connexion (signalements gardés sur le téléphone sans réseau).
import { useOutbox } from '../offline'
import { Button, SettingRow } from '../ui'

export function OfflineRows({ index = 0 }: { index?: number }) {
  const { count, retry } = useOutbox()
  return (
    <SettingRow
      index={index}
      icon="offline"
      tone={count ? 'warn' : 'neutral'}
      title={count ? `${count} signalement(s) en attente d’envoi` : 'Aucun signalement en attente'}
      hint="Sans réseau, les signalements sont gardés sur le téléphone puis envoyés automatiquement."
      right={count ? <Button title="Envoyer" size="compact" kind="ghost" onPress={() => { retry() }} /> : undefined}
    />
  )
}
