import { useEffect, useState } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { api, STATUSES } from '../api'

export default function Dashboard() {
  const nav = useNavigate()
  const [s, setS] = useState(null)
  const [hot, setHot] = useState([])
  const [err, setErr] = useState('')

  useEffect(() => {
    Promise.all([api.stats(), api.leads({ status: 'positive' }), api.leads({ status: 'schedule' })])
      .then(([st, pos, sch]) => { setS(st); setHot([...sch, ...pos].slice(0, 8)) })
      .catch((e) => setErr(e.message))
  }, [])

  if (err) return <div className="error">{err}</div>
  if (!s) return <div className="muted">Loading…</div>

  const total = s.total_leads || 0
  const maxDay = Math.max(1, ...s.calls_by_day.map((d) => d.calls))
  const called = total - (s.by_status.new || 0)

  return (
    <div className="page">
      <header className="page-head">
        <h1>Overview</h1>
        <Link className="btn" to="/leads">Go to leads</Link>
      </header>

      <section className="pipeline">
        <div className="pipe-title">
          <strong>{called}</strong> of {total} leads called
        </div>
        {total === 0 ? (
          <div className="empty">No leads yet. <Link to="/leads">Upload a CSV</Link> to start.</div>
        ) : (
          <>
            <div className="pipe-bar" role="img" aria-label="Leads by status">
              {STATUSES.filter((st) => s.by_status[st.key]).map((st) => (
                <button key={st.key} className={`pipe-seg s-${st.key}`} style={{ flexGrow: s.by_status[st.key] }}
                  onClick={() => nav(`/leads?status=${st.key}`)} title={`${st.label}: ${s.by_status[st.key]}`} />
              ))}
            </div>
            <div className="pipe-legend">
              {STATUSES.map((st) => (
                <button key={st.key} className="legend-item" onClick={() => nav(`/leads?status=${st.key}`)}>
                  <span className={`dot s-${st.key}`} />
                  <span className="lg-n">{s.by_status[st.key] || 0}</span>
                  <span className="lg-l">{st.label}</span>
                </button>
              ))}
            </div>
          </>
        )}
      </section>

      <div className="grid2">
        <section className="panel">
          <h2>Calls, last 7 days</h2>
          <div className="figures">
            <div><b>{s.calls_today}</b><span>today</span></div>
            <div><b>{s.total_calls}</b><span>all time</span></div>
            <div><b>{s.connected_calls}</b><span>answered</span></div>
            <div><b>{s.whatsapp_sent}</b><span>WhatsApp sent</span></div>
          </div>
          <div className="bars">
            {s.calls_by_day.map((d) => (
              <div className="bar-col" key={d.day} title={`${d.day}: ${d.calls} calls`}>
                <span className="bar-n">{d.calls || ''}</span>
                <div className="bar" style={{ height: `${(d.calls / maxDay) * 100}%` }} />
                <span className="bar-d">{new Date(d.day).toLocaleDateString('en-IN', { weekday: 'short' })}</span>
              </div>
            ))}
          </div>
        </section>

        <section className="panel">
          <h2>Follow up next</h2>
          {hot.length === 0 ? (
            <div className="empty">No interested leads yet. They show here after a positive call.</div>
          ) : (
            <ul className="hot">
              {hot.map((l) => (
                <li key={l.id}>
                  <Link to={`/leads/${l.id}`}>
                    <span className={`dot s-${l.status}`} />
                    <span className="hot-name">{l.business_name || l.first_name}</span>
                    <span className="hot-sum">{l.last_summary || '—'}</span>
                  </Link>
                </li>
              ))}
            </ul>
          )}
        </section>
      </div>
    </div>
  )
}
