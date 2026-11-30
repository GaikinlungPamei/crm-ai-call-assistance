import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../status.dart';
import '../widgets/status_tag.dart';

class LeadDetailScreen extends StatefulWidget {
  const LeadDetailScreen({super.key, required this.id});
  final int id;
  @override
  State<LeadDetailScreen> createState() => _LeadDetailScreenState();
}

class _LeadDetailScreenState extends State<LeadDetailScreen> {
  Map<String, dynamic>? _l;
  String? _error;
  bool _busy = false;
  final _open = <int>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final l = await Api.instance.lead(widget.id);
      if (mounted) setState(() => _l = l);
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _call() async {
    setState(() => _busy = true);
    try {
      await Api.instance.call(widget.id);
      await _load();
    } on ApiError catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _consent({required bool callOk, required bool whatsappOk}) async {
    try {
      await Api.instance.consent(widget.id, callOk: callOk, whatsappOk: whatsappOk);
      await _load();
    } on ApiError catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  String _fmt(String? iso) {
    if (iso == null) return '';
    final d = DateTime.parse(iso).toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final l = _l;
    final title = l == null
        ? 'Lead'
        : ((l['business_name'] as String?)?.isNotEmpty == true ? l['business_name'] as String : '${l['first_name']} ${l['last_name']}');
    return Scaffold(
      appBar: AppBar(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
      bottomNavigationBar: l == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.phone_in_talk),
                    onPressed: l['call_ok'] == true && !_busy ? _call : null,
                    label: Text(_busy ? 'Calling…' : (l['call_ok'] == true ? 'AI call' : 'Allow calls first')),
                  ),
                ),
              ),
            ),
      body: l == null
          ? Center(child: _error != null ? Text(_error!) : const CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                Row(children: [
                  Expanded(
                    child: Text([l['business_type'], l['city']].where((x) => x != null && '$x'.isNotEmpty).join(', '),
                        style: const TextStyle(color: Colors.black54)),
                  ),
                  StatusTag(l['status'] as String?),
                ]),
                const SizedBox(height: 16),
                _section('Contact', [
                  _row('Name', '${l['first_name']} ${l['last_name']}'),
                  _row('Phone', '${l['phone']}'),
                  _row('Notes', (l['notes'] as String?)?.isNotEmpty == true ? l['notes'] as String : '—'),
                ]),
                const SizedBox(height: 12),
                _section('Permission', [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('OK to call'),
                    value: l['call_ok'] == true,
                    onChanged: (v) => _consent(callOk: v, whatsappOk: l['whatsapp_ok'] == true),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('OK to send WhatsApp'),
                    value: l['whatsapp_ok'] == true,
                    onChanged: (v) => _consent(callOk: l['call_ok'] == true, whatsappOk: v),
                  ),
                ]),
                const SizedBox(height: 12),
                _section('Calls', [
                  if ((l['call_history'] as List).isEmpty) const Text('No calls yet.', style: TextStyle(color: Colors.black54)),
                  for (final c in (l['call_history'] as List).cast<Map>()) _callItem(Map<String, dynamic>.from(c)),
                ]),
              ]),
            ),
    );
  }

  Widget _callItem(Map<String, dynamic> c) {
    final id = c['id'] as int;
    final meta = <String>[
      if ((c['requirement'] as String?)?.isNotEmpty == true) 'Needs: ${c['requirement']}',
      if ((c['next_call_text'] as String?)?.isNotEmpty == true) 'Next: ${c['next_call_text']}',
      if ((c['whatsapp_result'] as String?)?.isNotEmpty == true) 'WhatsApp: ${c['whatsapp_result']}',
    ];
    final transcript = (c['transcript'] as String?) ?? '';
    return Container(
      padding: const EdgeInsets.only(left: 12, bottom: 14),
      decoration: const BoxDecoration(border: Border(left: BorderSide(color: Color(0xFFE2E6ED), width: 2))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${_fmt(c['created_at'] as String?)}  ·  ${c['sarvam_status'] ?? c['state']}${(c['duration_sec'] ?? 0) > 0 ? ', ${c['duration_sec']}s' : ''}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54)),
        const SizedBox(height: 4),
        Text((c['summary'] as String?)?.isNotEmpty == true ? c['summary'] as String : 'No summary.'),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(meta.join('\n'), style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
        if (transcript.isNotEmpty)
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
            onPressed: () => setState(() => _open.contains(id) ? _open.remove(id) : _open.add(id)),
            child: Text(_open.contains(id) ? 'Hide transcript' : 'Show transcript'),
          ),
        if (_open.contains(id))
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(8)),
            child: Text(transcript, style: const TextStyle(fontSize: 13)),
          ),
      ]),
    );
  }

  Widget _section(String title, List<Widget> children) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E6ED))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 10),
          ...children,
        ]),
      );

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 70, child: Text(k, style: const TextStyle(color: Colors.black45))),
          Expanded(child: Text(v)),
        ]),
      );
}
