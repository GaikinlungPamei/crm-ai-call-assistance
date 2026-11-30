import 'package:material_ui/material_ui.dart';

/// Same statuses and colours as the web portal.
class LeadStatus {
  const LeadStatus(this.key, this.label, this.color);
  final String key;
  final String label;
  final Color color;
}

const statuses = <LeadStatus>[
  LeadStatus('new', 'Not called', Color(0xFFB8BFCC)),
  LeadStatus('positive', 'Positive', Color(0xFF1F8A5B)),
  LeadStatus('schedule', 'Meeting set', Color(0xFF2B66D9)),
  LeadStatus('reschedule', 'Call back', Color(0xFFC98A12)),
  LeadStatus('converted', 'Converted', Color(0xFF6C4AD0)),
  LeadStatus('negative', 'Not interested', Color(0xFF6F7889)),
];

LeadStatus statusOf(String? key) =>
    statuses.firstWhere((s) => s.key == key, orElse: () => statuses.first);

const ink = Color(0xFF1C2433);
const accent = Color(0xFF2B5BD7);
const paper = Color(0xFFF5F7FA);
