import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../status.dart';
import '../widgets/status_tag.dart';
import 'lead_detail.dart';

class LeadsScreen extends StatefulWidget {
  const LeadsScreen({super.key, required this.onLoggedOut});
  final VoidCallback onLoggedOut;
  @override
  State<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends State<LeadsScreen> {
  final _search = TextEditingController();
  String _status = '';
  List<Map<String, dynamic>>? _rows;
  Map<String, dynamic>? _batch;
  int? _busyId;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await Api.instance.leads(status: _status, q: _search.text.trim());
      final b = await Api.instance.batchStatus();
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _batch = b;
      });
      _poll?.cancel();
      if (b['running'] == true) _poll = Timer(const Duration(seconds: 2), _load);
    } on ApiError catch (e) {
      _handle(e);
    }
  }

  void _handle(ApiError e) {
    if (e.loggedOut) return widget.onLoggedOut();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
  }

  String _name(Map l) => (l['business_name'] as String?)?.isNotEmpty == true ? l['business_name'] as String : '${l['first_name']}';

  Future<void> _call(Map<String, dynamic> l) async {
    setState(() => _busyId = l['id'] as int);
    try {
      final r = await Api.instance.call(l['id'] as int);
      if (!mounted) return;
      final msg = r['mock'] == true ? 'Test call done for ${_name(l)}: ${statusOf(r['lead_status'] as String?).label}' : 'Calling ${_name(l)}…';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      await _load();
    } on ApiError catch (e) {
      _handle(e);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _allow(Map<String, dynamic> l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Allow calls?'),
        content: Text('Only allow calls if ${_name(l)} agreed to be called.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Allow calls')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.instance.consent(l['id'] as int, callOk: true, whatsappOk: l['whatsapp_ok'] == true);
      await _load();
    } on ApiError catch (e) {
      _handle(e);
    }
  }

  bool _uploading = false;

  Future<void> _uploadCsv() async {
    // file_picker 13: static pickFile(), bytes via readAsBytes().
    final f = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );
    if (f == null) return;
    List<int> bytes;
    try {
      bytes = await f.readAsBytes();
    } catch (_) {
      _handle(ApiError('Could not read ${f.name}. Try saving it to the phone first.'));
      return;
    }
    setState(() => _uploading = true);
    try {
      final r = await Api.instance.uploadCsv(f.name, bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added ${r['added']} leads. Skipped ${r['skipped']} (blank or already in the list).')),
      );
      await _load();
    } on ApiError catch (e) {
      _handle(e);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _startBatch() async {
    try {
      await Api.instance.startBatch();
      await _load();
    } on ApiError catch (e) {
      _handle(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        Row(children: [
          Expanded(
            child: Text('Columns: phone, first_name, last_name, business_name, business_type, city, notes',
                style: const TextStyle(fontSize: 12, color: Colors.black45)),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _uploading ? null : _uploadCsv,
            icon: const Icon(Icons.upload_file, size: 18),
            label: Text(_uploading ? 'Uploading…' : 'Upload CSV'),
          ),
        ]),
        const SizedBox(height: 10),
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _load(),
          decoration: const InputDecoration(
            hintText: 'Search name, business, city or phone',
            prefixIcon: Icon(Icons.search),
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            _chip('', 'All', null),
            for (final s in statuses) _chip(s.key, s.label, s.color),
          ]),
        ),
        const SizedBox(height: 12),
        if (_batch != null) _batchCard(_batch!),
        const SizedBox(height: 12),
        if (_rows == null) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())),
        if (_rows != null && _rows!.isEmpty)
          Padding(
            padding: const EdgeInsets.all(30),
            child: Text(
              _status.isNotEmpty || _search.text.isNotEmpty ? 'No leads match this filter.' : 'No leads yet. Upload a CSV from the web portal.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
          ),
        for (final l in _rows ?? <Map<String, dynamic>>[]) _leadCard(l),
      ]),
    );
  }

  Widget _chip(String key, String label, Color? dot) {
    final on = _status == key;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        selected: on,
        showCheckmark: false,
        avatar: dot == null ? null : CircleAvatar(backgroundColor: dot, radius: 5),
        label: Text(label),
        labelStyle: TextStyle(color: on ? Colors.white : ink, fontSize: 13),
        selectedColor: ink,
        backgroundColor: Colors.white,
        onSelected: (_) {
          setState(() => _status = key);
          _load();
        },
      ),
    );
  }

  Widget _batchCard(Map<String, dynamic> b) {
    final running = b['running'] == true;
    final total = (b['total'] as num).toInt();
    final done = (b['done'] as num).toInt();
    final ready = (b['ready_to_call'] as num).toInt();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E6ED))),
      child: running
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Calling $done of $total${(b['current'] as String).isNotEmpty ? ' · now: ${b['current']}' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: total == 0 ? 0 : done / total, minHeight: 6, borderRadius: BorderRadius.circular(6)),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () async {
                    try {
                      await Api.instance.stopBatch();
                      await _load();
                    } on ApiError catch (e) {
                      _handle(e);
                    }
                  },
                  child: const Text('Stop after this call'),
                ),
              ),
            ])
          : Row(children: [
              Expanded(
                child: Text(
                  ready > 0 ? '$ready leads ready to call' : 'No leads ready. Allow calls on leads not called yet.',
                  style: TextStyle(color: ready > 0 ? ink : Colors.black54),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(onPressed: ready > 0 ? _startBatch : null, child: Text('Call next ${ready > 0 && ready < 20 ? ready : 20}')),
            ]),
    );
  }

  Widget _leadCard(Map<String, dynamic> l) {
    final id = l['id'] as int;
    final summary = (l['last_summary'] as String?) ?? '';
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFE2E6ED))),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeadDetailScreen(id: id)));
          _load();
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_name(l), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 2),
                Text([l['first_name'], l['city']].where((x) => x != null && '$x'.isNotEmpty).join(', '),
                    style: const TextStyle(color: Colors.black54, fontSize: 13)),
                const SizedBox(height: 8),
                StatusTag(l['status'] as String?),
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(summary, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                ],
              ]),
            ),
            const SizedBox(width: 10),
            l['call_ok'] == true
                ? OutlinedButton(
                    onPressed: _busyId == id ? null : () => _call(l),
                    child: Text(_busyId == id ? 'Calling…' : 'AI call'),
                  )
                : TextButton(onPressed: () => _allow(l), child: const Text('Allow calls')),
          ]),
        ),
      ),
    );
  }
}
