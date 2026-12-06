import { useState, type FormEvent } from 'react'
import { useSearchParams } from 'react-router-dom'
import { api, errorMessage } from '../../api/client'
import type { MessageInput, MessageStatus, PreventionMessage } from '../../api/types'
import { useAuth } from '../../auth/AuthContext'
import { Badge, Empty, Field, LoadError, Loading, Modal, Notice, PageHeader, Pagination, type Tone } from '../../components/ui'
import { useAsync, useReferentials } from '../../lib/hooks'
import { fmtDateTime, MESSAGE_STATUS_LABELS } from '../../lib/labels'

const STATUS_TONE: Record<MessageStatus, Tone> = { draft: 'neutral', published: 'ok', archived: 'off' }

export function Messages() {
  const { user } = useAuth()
  const refs = useReferentials({ districtId: user?.district_id })
  const [params, setParams] = useSearchParams()
  const alertId = params.get('alert')
  const [status, setStatus] = useState<MessageStatus | ''>('')
  const [page, setPage] = useState(1)
  const [editing, setEditing] = useState<PreventionMessage | 'new' | null>(alertId ? 'new' : null)
  const list = useAsync(() => api.messages({ status, page, page_size: 20 }), [status, page])
  const linkedAlert = useAsync(() => (alertId ? api.alert(alertId) : Promise.resolve(null)), [alertId])

  async function setMessageStatus(m: PreventionMessage, next: MessageStatus) {
    try {
      await api.updateMessage(m.id, { status: next })
      list.reload()
    } catch (e) {
      alert(errorMessage(e))
    }
  }

  async function deleteMessage(m: PreventionMessage) {
    const ok = window.confirm(`Supprimer le message « ${m.title} » ?
Il ne sera plus affiché aux ASC ni aux citoyens.`)
    if (!ok) return
    try {
      await api.deleteMessage(m.id)
      list.reload()
    } catch (e) {
      alert(errorMessage(e))
    }
  }

  return (
    <>
      <PageHeader
        title="Messages de prévention"
        subtitle="Rédigés ou validés par le superviseur. Aucun diagnostic, aucun médicament."
        actions={<button className="btn primary" onClick={() => setEditing('new')}>+ Nouveau message</button>}
      />
      <div className="filters">
        <select value={status} onChange={(e) => { setStatus(e.target.value as MessageStatus | ''); setPage(1) }}>
          <option value="">Tous les statuts</option>
          {(Object.keys(MESSAGE_STATUS_LABELS) as MessageStatus[]).map((s) => <option key={s} value={s}>{MESSAGE_STATUS_LABELS[s]}</option>)}
        </select>
      </div>
      <LoadError error={list.error} service="Surveillance" onRetry={list.reload} />
      {list.loading && !list.data ? <Loading /> : list.data && list.data.items.length === 0 ? (
        <Empty>Aucun message.</Empty>
      ) : list.data && (
        <>
          <div className="cards">
            {list.data.items.map((m) => (
              <article key={m.id} className="card message">
                <header>
                  <h3>{m.title}</h3>
                  <Badge tone={STATUS_TONE[m.status]}>{MESSAGE_STATUS_LABELS[m.status]}</Badge>
                  {m.alert_id && <Badge tone="danger">Lié à une alerte</Badge>}
                </header>
                {/* Hauteur de carte fixe : un texte long défile dans cette zone. */}
                <div className="msg-body" tabIndex={0} aria-label={`Texte du message ${m.title}`}>
                  <p className="pre">{m.content}</p>
                </div>
                <p className="muted small">
                  {refs.syndromeName(m.syndrome_id)} · {m.locality_ids.map(refs.localityName).join(', ')}
                  {m.published_at && <> · publié le {fmtDateTime(m.published_at)}</>}
                </p>
                <div className="row-actions">
                  {m.status !== 'archived' && <button className="btn ghost small" onClick={() => setEditing(m)}>Modifier</button>}
                  {m.status === 'draft' && <button className="btn primary small" onClick={() => setMessageStatus(m, 'published')}>Publier</button>}
                  {m.status === 'published' && <button className="btn ghost small" onClick={() => setMessageStatus(m, 'archived')}>Archiver</button>}
                  {m.status !== 'archived' && <button className="btn danger small" onClick={() => deleteMessage(m)}>Supprimer</button>}
                </div>
              </article>
            ))}
          </div>
          <Pagination page={list.data.page} totalPages={list.data.total_pages} onChange={setPage} />
        </>
      )}
      {editing && (
        <MessageForm
          message={editing === 'new' ? null : editing}
          refs={refs}
          alert={editing === 'new' ? linkedAlert.data : null}
          onClose={() => { setEditing(null); if (alertId) setParams({}) }}
          onSaved={() => { setEditing(null); if (alertId) setParams({}); list.reload() }}
        />
      )}
    </>
  )
}

function MessageForm({ message, refs, alert, onClose, onSaved }: {
  message: PreventionMessage | null
  refs: ReturnType<typeof useReferentials>
  alert: { id: string; locality: { id: string }; syndrome: { id: string }; status: string } | null
  onClose: () => void
  onSaved: () => void
}) {
  const [form, setForm] = useState({
    title: message?.title ?? '',
    content: message?.content ?? '',
    syndrome_id: message?.syndrome_id ?? alert?.syndrome.id ?? '',
    locality_ids: message?.locality_ids ?? (alert ? [alert.locality.id] : []),
    source_url: message?.source_url ?? '',
    alert_id: message?.alert_id ?? alert?.id ?? null,
  })
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const set = (patch: Partial<typeof form>) => setForm((f) => ({ ...f, ...patch }))
  const toggleLocality = (id: string) =>
    set({ locality_ids: form.locality_ids.includes(id) ? form.locality_ids.filter((x) => x !== id) : [...form.locality_ids, id] })

  async function save(status: MessageStatus) {
    if (form.locality_ids.length === 0) {
      setError('Choisissez au moins une localité.')
      return
    }
    setBusy(true)
    setError(null)
    const body: MessageInput = {
      title: form.title.trim(),
      content: form.content.trim(),
      syndrome_id: form.syndrome_id,
      locality_ids: form.locality_ids,
      source_url: form.source_url.trim() || null,
      alert_id: form.alert_id,
      status,
    }
    try {
      if (message) await api.updateMessage(message.id, body)
      else await api.createMessage(body)
      onSaved()
    } catch (err) {
      setError(errorMessage(err))
    } finally {
      setBusy(false)
    }
  }

  const submit = (e: FormEvent) => {
    e.preventDefault()
    save('published')
  }

  return (
    <Modal title={message ? 'Modifier le message' : 'Nouveau message de prévention'} onClose={onClose}>
      <form className="form" onSubmit={submit}>
        {error && <Notice>{error}</Notice>}
        {form.alert_id && (
          <Notice kind="info">Message lié à une alerte : il sera prioritaire (« Alerte dans votre zone ») tant que l’alerte est validée.</Notice>
        )}
        <Field label="Titre"><input value={form.title} onChange={(e) => set({ title: e.target.value })} required maxLength={200} /></Field>
        <Field label="Texte" hint="Vocabulaire simple. Pas de diagnostic ni de médicament.">
          <textarea rows={6} value={form.content} onChange={(e) => set({ content: e.target.value })} required />
        </Field>
        <Field label="Syndrome">
          <select value={form.syndrome_id} onChange={(e) => set({ syndrome_id: e.target.value })} required disabled={!!form.alert_id && !message}>
            <option value="">Choisir…</option>
            {refs.syndromes.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
          </select>
        </Field>
        <fieldset className="field">
          <legend>Localités visées</legend>
          <div className="checks">
            {refs.localities.map((l) => (
              <label key={l.id} className="check">
                <input type="checkbox" checked={form.locality_ids.includes(l.id)} onChange={() => toggleLocality(l.id)} /> {l.name}
              </label>
            ))}
          </div>
        </fieldset>
        <Field label="Source (facultatif)" hint="Lien vers la référence sanitaire utilisée">
          <input type="url" value={form.source_url} onChange={(e) => set({ source_url: e.target.value })} placeholder="https://" />
        </Field>
        <div className="form-actions">
          <button type="button" className="btn ghost" onClick={onClose}>Annuler</button>
          <button type="button" className="btn ghost" disabled={busy} onClick={() => save('draft')}>Enregistrer en brouillon</button>
          <button className="btn primary" disabled={busy}>Publier</button>
        </div>
      </form>
    </Modal>
  )
}
