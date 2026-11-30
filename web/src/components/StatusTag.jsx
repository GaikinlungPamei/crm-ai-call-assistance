import { statusLabel } from '../api'

export default function StatusTag({ status }) {
  return <span className={`tag s-${status}`}><i />{statusLabel(status)}</span>
}
