import { useState, type FormEvent } from 'react'
import { Navigate, useNavigate } from 'react-router-dom'
import { errorMessage } from '../api/client'
import { useAuth } from '../auth/AuthContext'
import { Eye, EyeOff, Lock, User } from 'lucide-react'
import { BrandLogo } from '../components/Icons'
import { homeFor } from '../lib/routes'
import { ThemeToggle } from '../components/ThemeToggle'

export function Login() {
  const { user, login } = useAuth()
  const navigate = useNavigate()
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [showPassword, setShowPassword] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  if (user) return <Navigate to={homeFor(user.role)} replace />

  async function submit(e: FormEvent) {
    e.preventDefault()
    setBusy(true)
    setError(null)
    try {
      const u = await login(username.trim(), password)
      if (u.role === 'asc') {
        setError('Les agents de santé communautaire utilisent l’application mobile.')
      }
      navigate(homeFor(u.role), { replace: true })
    } catch (err) {
      setError(errorMessage(err))
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className="auth-page">
      <div className="auth-card">
        <section className="auth-form-side">
          <ThemeToggle className="icon-btn auth-theme" />
          <div className="auth-brand">
            <BrandLogo size={26} />
          </div>

          <form className="auth-form" onSubmit={submit}>
            <h1>Connexion à votre espace</h1>
            <p className="auth-sub">Entrez vos identifiants professionnels</p>

            {error && <div className="auth-error" role="alert">{error}</div>}

            <label className="auth-field">
              <span>Identifiant</span>
              <div className="auth-input">
                <User size={18} />
                <input value={username} onChange={(e) => setUsername(e.target.value)} placeholder="Votre nom d’utilisateur"
                  autoComplete="username" required autoFocus />
              </div>
            </label>
            <label className="auth-field">
              <span>Mot de passe</span>
              <div className="auth-input">
                <Lock size={18} />
                <input type={showPassword ? 'text' : 'password'} value={password} onChange={(e) => setPassword(e.target.value)}
                  placeholder="••••••••" autoComplete="current-password" required />
                <button type="button" className="auth-eye" onClick={() => setShowPassword((v) => !v)}
                  aria-label={showPassword ? 'Masquer le mot de passe' : 'Afficher le mot de passe'}>
                  {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </div>
            </label>

            <button className="auth-submit" disabled={busy}>{busy ? 'Connexion…' : 'Se connecter'}</button>
          </form>

          <p className="auth-foot">Accès réservé aux superviseurs de district et aux administrateurs. Les ASC utilisent l’application mobile.</p>
        </section>

        <section className="auth-visual-side" aria-hidden>
          <div className="auth-visual-head">
            <div className="auth-visual-brand"><span className="brand-chip"><BrandLogo size={18} on="light" /></span> <small>Surveillance communautaire</small></div>
            <h2>Détecter tôt,<br />protéger mieux.</h2>
            <p>Signalements du terrain, alertes explicables et messages de prévention ciblés pour votre district.</p>
          </div>
          <div className="auth-device">
            <div className="auth-device-screen">
              <div className="mini-nav"><i /><i /><i /><i /></div>
              <div className="mini-row">
                <div className="mini-tile"><b>342</b><small>Signalements</small></div>
                <div className="mini-chart">
                  <svg viewBox="0 0 200 70" preserveAspectRatio="none">
                    <path d="M0 55 L20 52 L40 54 L60 48 L80 50 L100 42 L120 30 L140 12 L160 22 L180 34 L200 38" fill="none" stroke="#1a1204" strokeWidth="2.5" />
                  </svg>
                </div>
              </div>
              <div className="mini-row">
                <div className="mini-alert"><span>⚠</span> Koko · Diarrhée aiguë <em>× 4,5</em></div>
              </div>
              <div className="mini-bars"><i style={{ height: '45%' }} /><i style={{ height: '85%' }} /><i style={{ height: '48%' }} /><i style={{ height: '30%' }} /></div>
            </div>
          </div>
        </section>
      </div>
    </div>
  )
}
