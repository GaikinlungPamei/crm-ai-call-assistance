import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { api, auth } from '../api'

export default function Login() {
  const nav = useNavigate()
  const [email, setEmail] = useState('admin@gravity.local')
  const [password, setPassword] = useState('')
  const [err, setErr] = useState('')
  const [busy, setBusy] = useState(false)

  async function submit(e) {
    e.preventDefault()
    if (!password) { setErr('Enter your password.'); return }
    setBusy(true); setErr('')
    try {
      const r = await api.login(email, password)
      auth.save(r.token, r.email)
      nav('/')
    } catch (e) { setErr(e.message) } finally { setBusy(false) }
  }

  return (
    <div className="login">
      <form onSubmit={submit} className="login-box">
        <div className="brand big">Gravity<span>CRM</span></div>
        <p className="muted">Log in to see calls and leads.</p>
        <label>Email<input value={email} onChange={(e) => { setEmail(e.target.value); setErr('') }} autoComplete="username" /></label>
        <label>Password<input type="password" value={password} onChange={(e) => { setPassword(e.target.value); setErr('') }} autoComplete="current-password" /></label>
        {err && <div className="error">{err}</div>}
        <button className="btn primary" disabled={busy}>{busy ? 'Logging in…' : 'Log in'}</button>
      </form>
    </div>
  )
}
