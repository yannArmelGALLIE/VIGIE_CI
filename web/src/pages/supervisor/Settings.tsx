import { useEffect, useState, type FormEvent } from 'react'
import { api, errorMessage } from '../../api/client'
import { Field, LoadError, Loading, Notice, PageHeader } from '../../components/ui'
import { useAsync } from '../../lib/hooks'
import { fmtDateTime } from '../../lib/labels'

export function Settings() {
  const settings = useAsync(() => api.alertSettings(), [])
  const [form, setForm] = useState({ window_days: 7, multiplier: 2, minimum_reports: 5 })
  const [msg, setMsg] = useState<{ kind: 'success' | 'error'; text: string } | null>(null)
  const [busy, setBusy] = useState(false)

  useEffect(() => {
    if (settings.data) {
      const { window_days, multiplier, minimum_reports } = settings.data
      setForm({ window_days, multiplier, minimum_reports })
    }
  }, [settings.data])

  async function submit(e: FormEvent) {
    e.preventDefault()
    setBusy(true)
    setMsg(null)
    try {
      await api.saveAlertSettings(form)
      setMsg({ kind: 'success', text: 'Paramètres enregistrés. Les alertes du district ont été réévaluées.' })
      settings.reload()
    } catch (err) {
      setMsg({ kind: 'error', text: errorMessage(err) })
    } finally {
      setBusy(false)
    }
  }

  const w = form.window_days
  return (
    <>
      <PageHeader title="Règle d’alerte" subtitle="Paramètres de détection de votre district." />
      <LoadError error={settings.error} service="Surveillance" onRetry={settings.reload} />
      {settings.loading && !settings.data ? <Loading /> : (
        <div className="grid-2 wide">
          <form className="card form" onSubmit={submit}>
            {msg && <Notice kind={msg.kind}>{msg.text}</Notice>}
            <Field label="Fenêtre (jours)" hint="De 1 à 9 jours">
              <input type="number" min={1} max={9} step={1} value={form.window_days} required
                onChange={(e) => setForm({ ...form, window_days: Number(e.target.value) })} />
            </Field>
            <Field label="Multiplicateur" hint="Strictement positif">
              <input type="number" min={0.1} step={0.1} value={form.multiplier} required
                onChange={(e) => setForm({ ...form, multiplier: Number(e.target.value) })} />
            </Field>
            <Field label="Minimum de signalements" hint="Au moins 1">
              <input type="number" min={1} step={1} value={form.minimum_reports} required
                onChange={(e) => setForm({ ...form, minimum_reports: Number(e.target.value) })} />
            </Field>
            <div className="form-actions">
              <button className="btn primary" disabled={busy}>{busy ? 'Enregistrement…' : 'Enregistrer et réévaluer'}</button>
            </div>
            {settings.data && <p className="muted small">Dernière modification : {fmtDateTime(settings.data.updated_at)}</p>}
          </form>
          <section className="card">
            <h2>Règle appliquée</h2>
            <p>
              Pour chaque localité et chaque syndrome, au jour J :
            </p>
            <ul>
              <li>Fenêtre récente : du jour J-{w} au jour J-1 ({w} jours).</li>
              <li>Référence : du jour J-{5 * w} au jour J-{w + 1} (4 fenêtres de {w} jours).</li>
              <li>Seuil = max({form.minimum_reports} ; {form.multiplier} × moyenne des 4 fenêtres de référence).</li>
              <li>Alerte si le nombre de signalements récents est supérieur ou égal au seuil.</li>
            </ul>
            <p className="muted small">
              Le jour en cours n’est pas compté. Les alertes déjà émises conservent leurs valeurs de déclenchement.
            </p>
          </section>
        </div>
      )}
    </>
  )
}
