import { useEffect, useRef, useState } from 'react'
import BatchBar from '../components/BatchBar.jsx'
import { Link, useSearchParams } from 'react-router-dom'
import { api, STATUSES } from '../api'
import StatusTag from '../components/StatusTag.jsx'

export default function Leads() {
  const [params, setParams] = useSearchParams()
  const status = params.get('status') || ''
  const [q, setQ] = useState('')
  const [rows, setRows] = useState(null)
  const [msg, setMsg] = useState(null)
  const [busyId, setBusyId] = useState(null)
  const fileRef = useRef()

  const load = () => api.leads({ status, q }).then(setRows).catch((e) => setMsg({ err: e.message }))
  useEffect(() => { load() }, [status])

  async function onUpload(e) {
    const f = e.target.files[0]
    if (!f) return
    try {
      const r = await api.upload(f)
      setMsg({ ok: `Added ${r.added} leads. Skipped ${r.skipped} (blank or already in the list).` })
      load()
    } catch (er) { setMsg({ err: er.message }) }
    e.target.value = ''
  }

  async function callLead(l) {
    setBusyId(l.id); setMsg(null)
    try {
      const r = await api.call(l.id)
      setMsg({ ok: r.mock ? `Test call done for ${l.business_name || l.first_name}: ${r.lead_status}.` : `Calling ${l.business_name || l.first_name}…` })
      load()
    } catch (er) { setMsg({ err: er.message }) } finally { setBusyId(null) }
  }

  async function allowCalls(l) {
    try { await api.consent(l.id, true, l.whatsapp_ok); load() } catch (er) { setMsg({ err: er.message }) }
  }

  return (
    <div className="page">
      <header className="page-head">
        <h1>Leads</h1>
        <div className="actions">
          <button className="btn" onClick={() => api.exportCsv()}>Export CSV</button>
          <button className="btn primary" onClick={() => fileRef.current.click()}>Upload CSV</button>
          <input ref={fileRef} type="file" accept=".csv" hidden onChange={onUpload} />
        </div>
      </header>

      <div className="toolbar">
        <form onSubmit={(e) => { e.preventDefault(); load() }}>
          <input className="search" placeholder="Search name, business, city or phone" value={q} onChange={(e) => setQ(e.target.value)} />
        </form>
        <div className="pills">
          <button className={!status ? 'pill on' : 'pill'} onClick={() => setParams({})}>All</button>
          {STATUSES.map((s) => (
            <button key={s.key} className={status === s.key ? 'pill on' : 'pill'} onClick={() => setParams({ status: s.key })}>
              <span className={`dot s-${s.key}`} />{s.label}
            </button>
          ))}
        </div>
      </div>

      <BatchBar onProgress={load} onError={(e) => setMsg({ err: e })} />

      {msg && <div className={msg.err ? 'error' : 'notice'}>{msg.err || msg.ok}</div>}

      {!rows ? <div className="muted">Loading…</div> : rows.length === 0 ? (
        <div className="empty big">
          {status || q ? 'No leads match this filter.' : 'No leads yet. Upload a CSV with phone, first_name, last_name, business_name, business_type, city, notes.'}
        </div>
      ) : (
        <div className="table-wrap">
          <table>
            <thead>
              <tr><th>Business</th><th>Contact</th><th>City</th><th>Status</th><th>Last call</th><th></th></tr>
            </thead>
            <tbody>
              {rows.map((l) => (
                <tr key={l.id}>
                  <td><Link to={`/leads/${l.id}`} className="strong">{l.business_name || '—'}</Link><div className="sub">{l.business_type}</div></td>
                  <td>{l.first_name} {l.last_name}<div className="sub num">{l.phone}</div></td>
                  <td>{l.city}</td>
                  <td><StatusTag status={l.status} /></td>
                  <td className="summary">{l.last_summary || <span className="muted">Not called</span>}</td>
                  <td className="row-act">
                    {l.call_ok ? (
                      <button className="btn small" disabled={busyId === l.id} onClick={() => callLead(l)}>
                        {busyId === l.id ? 'Calling…' : 'AI call'}
                      </button>
                    ) : (
                      <button className="btn small ghost" onClick={() => allowCalls(l)} title="Only for numbers that agreed to be called">Allow calls</button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  )
}
