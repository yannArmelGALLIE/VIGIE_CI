import { useState, type FormEvent } from 'react'
import { api, errorMessage } from '../../api/client'
import type { Role, User, UserInput } from '../../api/types'
import { useAuth } from '../../auth/AuthContext'
import { Badge, Empty, Field, LoadError, Loading, Modal, Notice, PageHeader, Pagination } from '../../components/ui'
import { useAsync, useReferentials } from '../../lib/hooks'
import { fmtDateTime, ROLE_LABELS } from '../../lib/labels'

export function Users() {
  const { user: me } = useAuth()
  const [page, setPage] = useState(1)
  const [role, setRole] = useState<Role | ''>('')
  const [q, setQ] = useState('')
  const [editing, setEditing] = useState<User | 'new' | null>(null)
  const refs = useReferentials({ includeInactive: true })
  const users = useAsync(() => api.users({ page, page_size: 20, role, q }), [page, role, q])

  async function toggle(u: User) {
    try {
      await api.updateUser(u.id, { is_active: !u.is_active })
      users.reload()
    } catch (e) {
      alert(errorMessage(e))
    }
  }

  return (
    <>
      <PageHeader
        title="Comptes"
        subtitle="Agents de santé communautaire, superviseurs et administrateurs."
        actions={<button className="btn primary" onClick={() => setEditing('new')}>+ Nouveau compte</button>}
      />
      <div className="filters">
        <input placeholder="Rechercher (nom, identifiant)" value={q} onChange={(e) => { setQ(e.target.value); setPage(1) }} />
        <select value={role} onChange={(e) => { setRole(e.target.value as Role | ''); setPage(1) }}>
          <option value="">Tous les rôles</option>
          {(Object.keys(ROLE_LABELS) as Role[]).map((r) => <option key={r} value={r}>{ROLE_LABELS[r]}</option>)}
        </select>
      </div>
      <LoadError error={users.error ?? refs.error} service="Auth" onRetry={users.reload} />
      {users.loading && !users.data ? <Loading /> : users.data && users.data.items.length === 0 ? (
        <Empty>Aucun compte ne correspond.</Empty>
      ) : users.data && (
        <>
          <table className="table">
            <thead>
              <tr><th>Nom</th><th>Identifiant</th><th>Rôle</th><th>Rattachement</th><th>État</th><th>Créé le</th><th /></tr>
            </thead>
            <tbody>
              {users.data.items.map((u) => (
                <tr key={u.id} className={u.is_active ? '' : 'inactive'}>
                  <td>{u.full_name}</td>
                  <td><code>{u.username}</code></td>
                  <td>{ROLE_LABELS[u.role]}</td>
                  <td>
                    {u.district_id ? refs.districtName(u.district_id) : '—'}
                    {u.locality_id && <small className="muted"> · {refs.localityName(u.locality_id)}</small>}
                  </td>
                  <td>{u.is_active ? <Badge tone="ok">Actif</Badge> : <Badge tone="off">Désactivé</Badge>}</td>
                  <td className="muted">{fmtDateTime(u.created_at)}</td>
                  <td className="row-actions">
                    <button className="btn ghost small" onClick={() => setEditing(u)}>Modifier</button>
                    {u.id !== me?.id && (
                      <button className="btn ghost small" onClick={() => toggle(u)}>
                        {u.is_active ? 'Désactiver' : 'Réactiver'}
                      </button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          <Pagination page={users.data.page} totalPages={users.data.total_pages} onChange={setPage} />
        </>
      )}
      {editing && (
        <UserForm
          user={editing === 'new' ? null : editing}
          refs={refs}
          onClose={() => setEditing(null)}
          onSaved={() => { setEditing(null); users.reload() }}
        />
      )}
    </>
  )
}

function UserForm({ user, refs, onClose, onSaved }: {
  user: User | null
  refs: ReturnType<typeof useReferentials>
  onClose: () => void
  onSaved: () => void
}) {
  const [form, setForm] = useState({
    username: user?.username ?? '',
    full_name: user?.full_name ?? '',
    password: '',
    role: (user?.role ?? 'asc') as Role,
    district_id: user?.district_id ?? '',
    locality_id: user?.locality_id ?? '',
  })
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const set = (patch: Partial<typeof form>) => setForm((f) => ({ ...f, ...patch }))
  const districtLocalities = refs.localities.filter((l) => l.district_id === form.district_id && l.is_active)

  async function submit(e: FormEvent) {
    e.preventDefault()
    setBusy(true)
    setError(null)
    const body: UserInput = {
      username: form.username.trim(),
      full_name: form.full_name.trim(),
      role: form.role,
      district_id: form.role === 'admin' ? null : form.district_id || null,
      locality_id: form.role === 'asc' ? form.locality_id || null : null,
    }
    if (form.password) body.password = form.password
    try {
      if (user) await api.updateUser(user.id, body)
      else await api.createUser(body)
      onSaved()
    } catch (err) {
      setError(errorMessage(err))
    } finally {
      setBusy(false)
    }
  }

  return (
    <Modal title={user ? 'Modifier le compte' : 'Nouveau compte'} onClose={onClose}>
      <form className="form" onSubmit={submit}>
        {error && <Notice>{error}</Notice>}
        <Field label="Nom complet">
          <input value={form.full_name} onChange={(e) => set({ full_name: e.target.value })} required maxLength={150} />
        </Field>
        <Field label="Nom d’utilisateur" hint="3 à 100 caractères : lettres, chiffres, . _ -">
          <input value={form.username} onChange={(e) => set({ username: e.target.value })} required pattern="[A-Za-z0-9._\-]{3,100}" />
        </Field>
        <Field label={user ? 'Nouveau mot de passe (facultatif)' : 'Mot de passe'} hint="8 caractères minimum">
          <input type="password" value={form.password} onChange={(e) => set({ password: e.target.value })}
            required={!user} minLength={8} maxLength={128} autoComplete="new-password" />
        </Field>
        <Field label="Rôle">
          <select value={form.role} onChange={(e) => set({ role: e.target.value as Role, locality_id: '' })}>
            {(Object.keys(ROLE_LABELS) as Role[]).map((r) => <option key={r} value={r}>{ROLE_LABELS[r]}</option>)}
          </select>
        </Field>
        {form.role !== 'admin' && (
          <Field label="District">
            <select value={form.district_id} onChange={(e) => set({ district_id: e.target.value, locality_id: '' })} required>
              <option value="">Choisir…</option>
              {refs.districts.filter((d) => d.is_active || d.id === form.district_id).map((d) => (
                <option key={d.id} value={d.id}>{d.name}</option>
              ))}
            </select>
          </Field>
        )}
        {form.role === 'asc' && (
          <Field label="Localité d’intervention">
            <select value={form.locality_id} onChange={(e) => set({ locality_id: e.target.value })} required disabled={!form.district_id}>
              <option value="">Choisir…</option>
              {districtLocalities.map((l) => <option key={l.id} value={l.id}>{l.name}</option>)}
            </select>
          </Field>
        )}
        <div className="form-actions">
          <button type="button" className="btn ghost" onClick={onClose}>Annuler</button>
          <button className="btn primary" disabled={busy}>{busy ? 'Enregistrement…' : 'Enregistrer'}</button>
        </div>
      </form>
    </Modal>
  )
}
