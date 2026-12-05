import { useState, type FormEvent } from 'react'
import { api, errorMessage } from '../../api/client'
import type { Syndrome } from '../../api/types'
import { Badge, Empty, Field, LoadError, Loading, Modal, Notice, PageHeader } from '../../components/ui'
import { useAsync } from '../../lib/hooks'

export function Syndromes() {
  const list = useAsync(() => api.syndromes(true), [])
  const [editing, setEditing] = useState<Syndrome | 'new' | null>(null)

  async function toggle(s: Syndrome) {
    try {
      await api.updateSyndrome(s.id, { is_active: !s.is_active })
      list.reload()
    } catch (e) {
      alert(errorMessage(e))
    }
  }

  return (
    <>
      <PageHeader
        title="Syndromes"
        subtitle="Le code est stable : il sert de clé aux règles d’orientation."
        actions={<button className="btn primary" onClick={() => setEditing('new')}>+ Nouveau syndrome</button>}
      />
      <LoadError error={list.error} service="Auth" onRetry={list.reload} />
      {list.loading && !list.data ? <Loading /> : list.data?.length === 0 ? <Empty>Aucun syndrome.</Empty> : (
        <table className="table">
          <thead><tr><th>Libellé</th><th>Code</th><th>Description</th><th>État</th><th /></tr></thead>
          <tbody>
            {list.data?.map((s) => (
              <tr key={s.id} className={s.is_active ? '' : 'inactive'}>
                <td>{s.name}</td>
                <td><code>{s.code}</code></td>
                <td className="muted">{s.description ?? '—'}</td>
                <td>{s.is_active ? <Badge tone="ok">Actif</Badge> : <Badge tone="off">Inactif</Badge>}</td>
                <td className="row-actions">
                  <button className="btn ghost small" onClick={() => setEditing(s)}>Modifier</button>
                  <button className="btn ghost small" onClick={() => toggle(s)}>{s.is_active ? 'Désactiver' : 'Réactiver'}</button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      )}
      {editing && (
        <SyndromeForm
          syndrome={editing === 'new' ? null : editing}
          onClose={() => setEditing(null)}
          onSaved={() => { setEditing(null); list.reload() }}
        />
      )}
    </>
  )
}

function SyndromeForm({ syndrome, onClose, onSaved }: { syndrome: Syndrome | null; onClose: () => void; onSaved: () => void }) {
  const [form, setForm] = useState({
    code: syndrome?.code ?? '',
    name: syndrome?.name ?? '',
    description: syndrome?.description ?? '',
  })
  const [error, setError] = useState<string | null>(null)
  const set = (patch: Partial<typeof form>) => setForm((f) => ({ ...f, ...patch }))

  async function submit(e: FormEvent) {
    e.preventDefault()
    const body = { code: form.code.trim(), name: form.name.trim(), description: form.description.trim() || null }
    try {
      if (syndrome) await api.updateSyndrome(syndrome.id, body)
      else await api.createSyndrome(body)
      onSaved()
    } catch (err) {
      setError(errorMessage(err))
    }
  }

  return (
    <Modal title={syndrome ? 'Modifier le syndrome' : 'Nouveau syndrome'} onClose={onClose}>
      <form className="form" onSubmit={submit}>
        {error && <Notice>{error}</Notice>}
        <Field label="Libellé"><input value={form.name} onChange={(e) => set({ name: e.target.value })} required maxLength={150} /></Field>
        <Field label="Code" hint="Minuscules, chiffres et « _ » (ex. acute_diarrhea)">
          <input value={form.code} onChange={(e) => set({ code: e.target.value })} required pattern="[a-z0-9_]{2,50}" />
        </Field>
        <Field label="Description (facultatif)">
          <textarea rows={3} value={form.description} onChange={(e) => set({ description: e.target.value })} maxLength={2000} />
        </Field>
        <div className="form-actions">
          <button type="button" className="btn ghost" onClick={onClose}>Annuler</button>
          <button className="btn primary">Enregistrer</button>
        </div>
      </form>
    </Modal>
  )
}
