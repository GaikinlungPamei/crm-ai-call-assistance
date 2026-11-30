const BASE = import.meta.env.VITE_API_URL || 'http://127.0.0.1:8000'

export const auth = {
  get token() { return localStorage.getItem('token') },
  get email() { return localStorage.getItem('email') },
  save(t, e) { localStorage.setItem('token', t); localStorage.setItem('email', e) },
  clear() { localStorage.removeItem('token'); localStorage.removeItem('email') },
}

async function request(path, opts = {}) {
  const headers = { ...(opts.headers || {}) }
  if (auth.token) headers.Authorization = `Bearer ${auth.token}`
  if (opts.json !== undefined) {
    headers['Content-Type'] = 'application/json'
    opts.body = JSON.stringify(opts.json)
  }
  const res = await fetch(BASE + path, { ...opts, headers })
  if (res.status === 401 && path !== '/auth/login') {
    auth.clear()
    window.location.href = '/login'
    throw new Error('Log in again')
  }
  const data = res.headers.get('content-type')?.includes('json') ? await res.json() : await res.text()
  if (!res.ok) throw new Error(data?.detail || `Error ${res.status}`)
  return data
}

export const api = {
  login: (email, password) => request('/auth/login', { method: 'POST', json: { email, password } }),
  stats: () => request('/stats'),
  leads: (params = {}) => request('/leads?' + new URLSearchParams(Object.entries(params).filter(([, v]) => v))),
  lead: (id) => request(`/leads/${id}`),
  upload: (file) => { const f = new FormData(); f.append('file', file); return request('/leads/upload', { method: 'POST', body: f }) },
  call: (id) => request(`/leads/${id}/call`, { method: 'POST' }),
  batch: (limit = 20) => request(`/calls/batch?limit=${limit}`, { method: 'POST' }),
  batchStatus: () => request('/calls/batch'),
  stopBatch: () => request('/calls/batch/stop', { method: 'POST' }),
  consent: (id, call_ok, whatsapp_ok) => request(`/leads/${id}/consent?` + new URLSearchParams({ call_ok, whatsapp_ok }), { method: 'POST' }),
  async exportCsv() {
    const res = await fetch(BASE + '/leads/export.csv', { headers: { Authorization: `Bearer ${auth.token}` } })
    const blob = await res.blob()
    const a = document.createElement('a')
    a.href = URL.createObjectURL(blob); a.download = 'leads_export.csv'; a.click()
  },
}

export const STATUSES = [
  { key: 'new', label: 'Not called' },
  { key: 'positive', label: 'Positive' },
  { key: 'schedule', label: 'Meeting set' },
  { key: 'reschedule', label: 'Call back' },
  { key: 'converted', label: 'Converted' },
  { key: 'negative', label: 'Not interested' },
]
export const statusLabel = (k) => STATUSES.find((s) => s.key === k)?.label || k
