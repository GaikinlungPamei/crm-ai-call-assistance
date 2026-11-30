import { Navigate, NavLink, Route, Routes, useNavigate } from 'react-router-dom'
import { auth } from './api'
import Login from './pages/Login.jsx'
import Dashboard from './pages/Dashboard.jsx'
import Leads from './pages/Leads.jsx'
import LeadDetail from './pages/LeadDetail.jsx'

function Shell({ children }) {
  const nav = useNavigate()
  return (
    <div className="shell">
      <aside className="side">
        <div className="brand">Gravity<span>CRM</span></div>
        <nav>
          <NavLink to="/" end>Overview</NavLink>
          <NavLink to="/leads">Leads</NavLink>
        </nav>
        <div className="side-foot">
          <div className="who">{auth.email}</div>
          <button className="link" onClick={() => { auth.clear(); nav('/login') }}>Log out</button>
        </div>
      </aside>
      <main className="main">{children}</main>
    </div>
  )
}

function Private({ children }) {
  return auth.token ? <Shell>{children}</Shell> : <Navigate to="/login" replace />
}

export default function App() {
  return (
    <Routes>
      <Route path="/login" element={<Login />} />
      <Route path="/" element={<Private><Dashboard /></Private>} />
      <Route path="/leads" element={<Private><Leads /></Private>} />
      <Route path="/leads/:id" element={<Private><LeadDetail /></Private>} />
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  )
}
