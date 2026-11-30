import 'package:material_ui/material_ui.dart';

import '../status.dart';

class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});
  final String? status;

  @override
  Widget build(BuildContext context) {
    final s = statusOf(status);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 9, height: 9, decoration: BoxDecoration(color: s.color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(s.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
    ]);
  }
}
