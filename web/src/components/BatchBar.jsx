import { useEffect, useRef, useState } from 'react'
import { api } from '../api'

export default function BatchBar({ onProgress, onError }) {
  const [st, setSt] = useState(null)
  const [starting, setStarting] = useState(false)
  const timer = useRef()
  const lastDone = useRef(0)

  async function refresh() {
    try {
      const s = await api.batchStatus()
      setSt(s)
      if (s.done !== lastDone.current) { lastDone.current = s.done; onProgress?.() }
      if (s.running) timer.current = setTimeout(refresh, 2000)
    } catch (e) { onError?.(e.message) }
  }
  useEffect(() => { refresh(); return () => clearTimeout(timer.current) }, [])

  async function start() {
    setStarting(true)
    try { await api.batch(20); lastDone.current = 0; clearTimeout(timer.current); await refresh() }
    catch (e) { onError?.(e.message) }
    finally { setStarting(false) }
  }
  async function stop() {
    try { await api.stopBatch(); await refresh() } catch (e) { onError?.(e.message) }
  }

  if (!st) return null
  const pct = st.total ? Math.round((st.done / st.total) * 100) : 0

  return (
    <div className="batch">
      {st.running ? (
        <>
          <div className="batch-text">
            <strong>Calling {st.done} of {st.total}</strong>
            {st.current && <span className="muted"> · now: {st.current}</span>}
            {st.failed > 0 && <span className="batch-failed"> · {st.failed} failed</span>}
          </div>
          <div className="batch-track" role="progressbar" aria-valuenow={pct} aria-valuemin="0" aria-valuemax="100">
            <div className="batch-fill" style={{ width: `${pct}%` }} />
          </div>
          <button className="btn small" onClick={stop}>Stop after this call</button>
        </>
      ) : (
        <>
          <div className="batch-text">
            {st.ready_to_call > 0
              ? <><strong>{st.ready_to_call}</strong> leads ready to call</>
              : <span className="muted">No leads ready. Allow calls on leads that are not called yet.</span>}
            {st.total > 0 && !st.running && <span className="muted"> · last batch: {st.done - st.failed} called{st.failed ? `, ${st.failed} failed` : ''}</span>}
          </div>
          <button className="btn primary" disabled={!st.ready_to_call || starting} onClick={start}>
            {starting ? 'Starting…' : `Call next ${Math.min(20, st.ready_to_call || 20)}`}
          </button>
        </>
      )}
    </div>
  )
}
