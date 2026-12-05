import type { ReactNode } from 'react'
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom'
import type { Role } from './api/types'
import { AuthProvider, useAuth } from './auth/AuthContext'
import { Layout } from './components/Layout'
import { Loading } from './components/ui'
import { Districts } from './pages/admin/Districts'
import { Localities } from './pages/admin/Localities'
import { Syndromes } from './pages/admin/Syndromes'
import { Users } from './pages/admin/Users'
import { Login } from './pages/Login'
import { Profil } from './pages/Profil'
import { AlertDetail } from './pages/supervisor/AlertDetail'
import { Alerts } from './pages/supervisor/Alerts'
import { Dashboard } from './pages/supervisor/Dashboard'
import { Messages } from './pages/supervisor/Messages'
import { Reports } from './pages/supervisor/Reports'
import { Settings } from './pages/supervisor/Settings'
import { homeFor } from './lib/routes'

function RequireRole({ roles, children }: { roles: Role[]; children: ReactNode }) {
  const { user, ready } = useAuth()
  if (!ready) return <Loading />
  if (!user) return <Navigate to="/connexion" replace />
  if (!roles.includes(user.role)) return <Navigate to={homeFor(user.role)} replace />
  return <>{children}</>
}

function Home() {
  const { user, ready } = useAuth()
  if (!ready) return <Loading />
  return <Navigate to={user ? homeFor(user.role) : '/connexion'} replace />
}

export default function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <Routes>
          <Route path="/connexion" element={<Login />} />
          <Route
            element={
              <RequireRole roles={['admin', 'supervisor', 'asc']}>
                <Layout />
              </RequireRole>
            }
          >
            <Route path="/profil" element={<Profil />} />
            <Route path="/admin" element={<RequireRole roles={['admin']}><Navigate to="/admin/comptes" replace /></RequireRole>} />
            <Route path="/admin/comptes" element={<RequireRole roles={['admin']}><Users /></RequireRole>} />
            <Route path="/admin/districts" element={<RequireRole roles={['admin']}><Districts /></RequireRole>} />
            <Route path="/admin/localites" element={<RequireRole roles={['admin']}><Localities /></RequireRole>} />
            <Route path="/admin/syndromes" element={<RequireRole roles={['admin']}><Syndromes /></RequireRole>} />
            <Route path="/supervision" element={<RequireRole roles={['supervisor']}><Dashboard /></RequireRole>} />
            <Route path="/supervision/alertes" element={<RequireRole roles={['supervisor']}><Alerts /></RequireRole>} />
            <Route path="/supervision/alertes/:id" element={<RequireRole roles={['supervisor']}><AlertDetail /></RequireRole>} />
            <Route path="/supervision/signalements" element={<RequireRole roles={['supervisor']}><Reports /></RequireRole>} />
            <Route path="/supervision/messages" element={<RequireRole roles={['supervisor']}><Messages /></RequireRole>} />
            <Route path="/supervision/parametres" element={<RequireRole roles={['supervisor']}><Settings /></RequireRole>} />
          </Route>
          <Route path="*" element={<Home />} />
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  )
}
