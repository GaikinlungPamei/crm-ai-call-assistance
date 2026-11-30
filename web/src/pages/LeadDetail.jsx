import { useEffect, useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import { api } from '../api'
import StatusTag from '../components/StatusTag.jsx'

const fmt = (d) => d ? new Date(d).toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' }) : ''

export default function LeadDetail() {
  const { id } = useParams()
  const [l, setL] = useState(null)
  const [err, setErr] = useState('')
  const [busy, setBusy] = useState(false)
  const [open, setOpen] = useState(null)

  const load = () => api.lead(id).then(setL).catch((e) => setErr(e.message))
  useEffect(() => { load() }, [id])

  async function call() {
    setBusy(true); setErr('')
    try { await api.call(id); await load() } catch (e) { setErr(e.message) } finally { setBusy(false) }
  }
  async function consent(call_ok, whatsapp_ok) {
    try { await api.consent(id, call_ok, whatsapp_ok); load() } catch (e) { setErr(e.message) }
  }

  if (!l) return err ? <div className="error">{err}</div> : <div className="muted">Loading…</div>

  return (
    <div className="page">
      <Link to="/leads" className="back">Back to leads</Link>
      <header className="page-head">
        <div>
          <h1>{l.business_name || `${l.first_name} ${l.last_name}`}</h1>
          <div className="muted">{[l.business_type, l.city].filter(Boolean).join(', ')}</div>
        </div>
        <div className="actions">
          <StatusTag status={l.status} />
          <button className="btn primary" disabled={!l.call_ok || busy} onClick={call}
            title={l.call_ok ? '' : 'Allow calls first'}>{busy ? 'Calling…' : 'AI call'}</button>
        </div>
      </header>
      {err && <div className="error">{err}</div>}

      <div className="detail">
        <section className="panel facts">
          <h2>Contact</h2>
          <dl>
            <dt>Name</dt><dd>{l.first_name} {l.last_name}</dd>
            <dt>Phone</dt><dd className="num">{l.phone}</dd>
            <dt>Notes</dt><dd>{l.notes || '—'}</dd>
          </dl>
          <h2>Permission</h2>
          <label className="check"><input type="checkbox" checked={l.call_ok} onChange={(e) => consent(e.target.checked, l.whatsapp_ok)} />OK to call</label>
          <label className="check"><input type="checkbox" checked={l.whatsapp_ok} onChange={(e) => consent(l.call_ok, e.target.checked)} />OK to send WhatsApp</label>
        </section>

        <section className="panel">
          <h2>Calls</h2>
          {l.call_history.length === 0 ? <div className="empty">No calls yet.</div> : (
            <ol className="timeline">
              {l.call_history.map((c) => (
                <li key={c.id}>
                  <div className="tl-head">
                    <span>{fmt(c.created_at)}</span>
                    <span className="muted">{c.sarvam_status || c.state}{c.duration_sec ? `, ${c.duration_sec}s` : ''}</span>
                  </div>
                  <p className="tl-sum">{c.summary || 'No summary.'}</p>
                  <div className="tl-meta">
                    {c.requirement && <span>Needs: {c.requirement}</span>}
                    {c.next_call_text && <span>Next: {c.next_call_text}</span>}
                    {c.whatsapp_result && <span>WhatsApp: {c.whatsapp_result}</span>}
                  </div>
                  {c.transcript && (
                    <button className="link" onClick={() => setOpen(open === c.id ? null : c.id)}>
                      {open === c.id ? 'Hide transcript' : 'Show transcript'}
                    </button>
                  )}
                  {open === c.id && <pre className="transcript">{c.transcript}</pre>}
                </li>
              ))}
            </ol>
          )}
        </section>
      </div>
    </div>
  )
}
