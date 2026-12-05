import { useState, type FormEvent } from 'react'
import { api, errorMessage } from '../../api/client'
import type { District } from '../../api/types'
import { Badge, Empty, Field, LoadError, Loading, Modal, Notice, PageHeader } from '../../components/ui'
import { useAsync } from '../../lib/hooks'

export function Districts() {
  const list = useAsync(() => api.districts(true), [])
  const [editing, setEditing] = useState<District | 'new' | null>(null)

  async function toggle(d: District) {
    try {
      await api.updateDistrict(d.id, { is_active: !d.is_active })
      list.reload()
    } catch (e) {
      alert(errorMessage(e))
    }
  }

  return (
    <>
      <PageHeader
        title="Districts sanitaires"
        subtitle="Désactiver un district le masque des listes publiques sans supprimer son historique."
        actions={<button className="btn primary" onClick={() => setEditing('new')}>+ Nouveau district</button>}
      />
      <LoadError error={list.error} service="Auth" onRetry={list.reload} />
      {list.loading && !list.data ? <Loading /> : list.data?.length === 0 ? <Empty>Aucun district.</Empty> : (
        <table className="table">
          <thead><tr><th>Nom</th><th>État</th><th /></tr></thead>
          <tbody>
            {list.data?.map((d) => (
              <tr key={d.id} className={d.is_active ? '' : 'inactive'}>
                <td>{d.name}</td>
                <td>{d.is_active ? <Badge tone="ok">Actif</Badge> : <Badge tone="off">Inactif</Badge>}</td>
                <td className="row-actions">
                  <button className="btn ghost small" onClick={() => setEditing(d)}>Renommer</button>
                  <button className="btn ghost small" onClick={() => toggle(d)}>{d.is_active ? 'Désactiver' : 'Réactiver'}</button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      )}
      {editing && (
        <NameForm
          title={editing === 'new' ? 'Nouveau district' : 'Renommer le district'}
          initial={editing === 'new' ? '' : editing.name}
          onClose={() => setEditing(null)}
          onSubmit={async (name) => {
            if (editing === 'new') await api.createDistrict({ name })
            else await api.updateDistrict(editing.id, { name })
            setEditing(null)
            list.reload()
          }}
        />
      )}
    </>
  )
}

function NameForm({ title, initial, onClose, onSubmit }: {
  title: string
  initial: string
  onClose: () => void
  onSubmit: (name: string) => Promise<void>
}) {
  const [name, setName] = useState(initial)
  const [error, setError] = useState<string | null>(null)
  async function submit(e: FormEvent) {
    e.preventDefault()
    try {
      await onSubmit(name.trim())
    } catch (err) {
      setError(errorMessage(err))
    }
  }
  return (
    <Modal title={title} onClose={onClose}>
      <form className="form" onSubmit={submit}>
        {error && <Notice>{error}</Notice>}
        <Field label="Nom"><input value={name} onChange={(e) => setName(e.target.value)} required maxLength={150} autoFocus /></Field>
        <div className="form-actions">
          <button type="button" className="btn ghost" onClick={onClose}>Annuler</button>
          <button className="btn primary">Enregistrer</button>
        </div>
      </form>
    </Modal>
  )
}
