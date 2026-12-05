import { useState, type FormEvent } from 'react'
import { api, errorMessage } from '../../api/client'
import type { Locality } from '../../api/types'
import { Badge, Empty, Field, LoadError, Loading, Modal, Notice, PageHeader } from '../../components/ui'
import { useReferentials } from '../../lib/hooks'

export function Localities() {
  const refs = useReferentials({ includeInactive: true })
  const [district, setDistrict] = useState('')
  const [editing, setEditing] = useState<Locality | 'new' | null>(null)
  const rows = refs.localities.filter((l) => !district || l.district_id === district)

  async function toggle(l: Locality) {
    try {
      await api.updateLocality(l.id, { is_active: !l.is_active })
      refs.reload()
    } catch (e) {
      alert(errorMessage(e))
    }
  }

  return (
    <>
      <PageHeader
        title="Localités"
        subtitle="Les coordonnées facultatives décrivent le centre de la localité, jamais une personne."
        actions={<button className="btn primary" onClick={() => setEditing('new')}>+ Nouvelle localité</button>}
      />
      <div className="filters">
        <select value={district} onChange={(e) => setDistrict(e.target.value)}>
          <option value="">Tous les districts</option>
          {refs.districts.map((d) => <option key={d.id} value={d.id}>{d.name}</option>)}
        </select>
      </div>
      <LoadError error={refs.error} service="Auth" onRetry={refs.reload} />
      {refs.loading && !refs.data ? <Loading /> : rows.length === 0 ? <Empty>Aucune localité.</Empty> : (
        <table className="table">
          <thead><tr><th>Localité</th><th>District</th><th>Coordonnées</th><th>État</th><th /></tr></thead>
          <tbody>
            {rows.map((l) => (
              <tr key={l.id} className={l.is_active ? '' : 'inactive'}>
                <td>{l.name}</td>
                <td>{refs.districtName(l.district_id)}</td>
                <td className="muted">{l.latitude != null && l.longitude != null ? `${l.latitude}, ${l.longitude}` : '—'}</td>
                <td>{l.is_active ? <Badge tone="ok">Active</Badge> : <Badge tone="off">Inactive</Badge>}</td>
                <td className="row-actions">
                  <button className="btn ghost small" onClick={() => setEditing(l)}>Modifier</button>
                  <button className="btn ghost small" onClick={() => toggle(l)}>{l.is_active ? 'Désactiver' : 'Réactiver'}</button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      )}
      {editing && (
        <LocalityForm
          locality={editing === 'new' ? null : editing}
          districts={refs.districts}
          defaultDistrict={district}
          onClose={() => setEditing(null)}
          onSaved={() => { setEditing(null); refs.reload() }}
        />
      )}
    </>
  )
}

function LocalityForm({ locality, districts, defaultDistrict, onClose, onSaved }: {
  locality: Locality | null
  districts: { id: string; name: string; is_active: boolean }[]
  defaultDistrict: string
  onClose: () => void
  onSaved: () => void
}) {
  const [form, setForm] = useState({
    name: locality?.name ?? '',
    district_id: locality?.district_id ?? defaultDistrict,
    latitude: locality?.latitude?.toString() ?? '',
    longitude: locality?.longitude?.toString() ?? '',
  })
  const [error, setError] = useState<string | null>(null)
  const set = (patch: Partial<typeof form>) => setForm((f) => ({ ...f, ...patch }))

  async function submit(e: FormEvent) {
    e.preventDefault()
    const body = {
      name: form.name.trim(),
      district_id: form.district_id,
      latitude: form.latitude === '' ? null : Number(form.latitude),
      longitude: form.longitude === '' ? null : Number(form.longitude),
    }
    try {
      if (locality) await api.updateLocality(locality.id, body)
      else await api.createLocality(body)
      onSaved()
    } catch (err) {
      setError(errorMessage(err))
    }
  }

  return (
    <Modal title={locality ? 'Modifier la localité' : 'Nouvelle localité'} onClose={onClose}>
      <form className="form" onSubmit={submit}>
        {error && <Notice>{error}</Notice>}
        <Field label="Nom"><input value={form.name} onChange={(e) => set({ name: e.target.value })} required maxLength={150} /></Field>
        <Field label="District">
          <select value={form.district_id} onChange={(e) => set({ district_id: e.target.value })} required>
            <option value="">Choisir…</option>
            {districts.filter((d) => d.is_active || d.id === form.district_id).map((d) => (
              <option key={d.id} value={d.id}>{d.name}</option>
            ))}
          </select>
        </Field>
        <div className="grid-2">
          <Field label="Latitude (facultatif)">
            <input type="number" step="any" min={-90} max={90} value={form.latitude} onChange={(e) => set({ latitude: e.target.value })} />
          </Field>
          <Field label="Longitude (facultatif)">
            <input type="number" step="any" min={-180} max={180} value={form.longitude} onChange={(e) => set({ longitude: e.target.value })} />
          </Field>
        </div>
        <div className="form-actions">
          <button type="button" className="btn ghost" onClick={onClose}>Annuler</button>
          <button className="btn primary">Enregistrer</button>
        </div>
      </form>
    </Modal>
  )
}
