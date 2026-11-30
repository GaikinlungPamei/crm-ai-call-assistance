import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../status.dart';
import 'lead_detail.dart';

class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key, required this.onLoggedOut});
  final VoidCallback onLoggedOut;
  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _hot = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = Api.instance;
      final s = await api.stats();
      final sch = await api.leads(status: 'schedule');
      final pos = await api.leads(status: 'positive');
      if (!mounted) return;
      setState(() {
        _stats = s;
        _hot = [...sch, ...pos].take(8).toList();
        _error = null;
      });
    } on ApiError catch (e) {
      if (e.loggedOut) return widget.onLoggedOut();
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _stats;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        if (_error != null) _ErrorBox(_error!),
        if (s == null && _error == null) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())),
        if (s != null) ..._content(s),
      ]),
    );
  }

  List<Widget> _content(Map<String, dynamic> s) {
    final byStatus = Map<String, dynamic>.from(s['by_status'] as Map);
    final total = (s['total_leads'] as num).toInt();
    final notCalled = (byStatus['new'] as num? ?? 0).toInt();
    final days = (s['calls_by_day'] as List).cast<Map>();
    final maxDay = days.fold<int>(1, (m, d) => (d['calls'] as num).toInt() > m ? (d['calls'] as num).toInt() : m);

    return [
      Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Text('${total - notCalled}', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: ink, height: 1)),
        const SizedBox(width: 8),
        Text('of $total leads called', style: const TextStyle(fontSize: 16, color: Colors.black54)),
      ]),
      const SizedBox(height: 14),
      if (total > 0)
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 40,
            child: Row(children: [
              for (final st in statuses)
                if ((byStatus[st.key] as num? ?? 0) > 0)
                  Expanded(flex: (byStatus[st.key] as num).toInt(), child: Container(color: st.color, margin: const EdgeInsets.only(right: 2))),
            ]),
          ),
        ),
      const SizedBox(height: 12),
      Wrap(spacing: 18, runSpacing: 8, children: [
        for (final st in statuses)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 9, height: 9, decoration: BoxDecoration(color: st.color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text('${byStatus[st.key] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(width: 4),
            Text(st.label, style: const TextStyle(color: Colors.black54)),
          ]),
      ]),
      const SizedBox(height: 20),
      _Panel(title: 'Calls, last 7 days', children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _Figure('${s['calls_today']}', 'today'),
          _Figure('${s['total_calls']}', 'all time'),
          _Figure('${s['connected_calls']}', 'answered'),
          _Figure('${s['whatsapp_sent']}', 'WhatsApp'),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          height: 110,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final d in days)
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text((d['calls'] as num) > 0 ? '${d['calls']}' : '', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                  const SizedBox(height: 2),
                  Container(
                    width: 22,
                    height: 2 + 70 * (d['calls'] as num).toDouble() / maxDay,
                    decoration: const BoxDecoration(color: ink, borderRadius: BorderRadius.vertical(top: Radius.circular(3))),
                  ),
                  const SizedBox(height: 4),
                  Text(_weekday(d['day'] as String), style: const TextStyle(fontSize: 11, color: Colors.black45)),
                ]),
              ),
          ]),
        ),
      ]),
      const SizedBox(height: 16),
      _Panel(title: 'Follow up next', children: [
        if (_hot.isEmpty) const Text('No interested leads yet. They show here after a positive call.', style: TextStyle(color: Colors.black54)),
        for (final l in _hot)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(width: 10, height: 10, decoration: BoxDecoration(color: statusOf(l['status'] as String?).color, shape: BoxShape.circle)),
            minLeadingWidth: 10,
            title: Text((l['business_name'] as String?)?.isNotEmpty == true ? l['business_name'] as String : l['first_name'] as String,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text((l['last_summary'] as String?) ?? ''),
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeadDetailScreen(id: l['id'] as int)));
              _load();
            },
          ),
      ]),
    ];
  }

  String _weekday(String iso) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[DateTime.parse(iso).weekday - 1];
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.value, this.label);
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black45)),
      ]);
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E6ED))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 12),
          ...children,
        ]),
      );
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFDEEEE), borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: const TextStyle(color: Color(0xFF9B2C2C))),
      );
}
