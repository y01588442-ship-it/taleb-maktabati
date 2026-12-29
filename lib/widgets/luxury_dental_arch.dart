import 'package:flutter/material.dart';
import 'realistic_tooth.dart';

/// المخطط السني الكلاسيكي الواضح لتطبيق عَاج (1 ← 32)
/// يستخدم مجسّمات RealisticToothWidget الكاملة (التاج + الجذور + تعدد الإجراءات المتراكبة)
/// بتقسيم متناظر مريح للضغط السريع على الجوال داخل ثيم التيتانيوم الليلي والأزرق الجليدي.
class LuxuryDentalArch extends StatelessWidget {
  final List<int> upperNums;
  final List<int> lowerNums;
  final Map<String, dynamic> teeth;
  final List<dynamic> history;
  final List<ToothProcMeta> allProcedures;
  final Set<int> selectedTeeth;
  final bool multiSelect;
  final List<String> Function(Map<String, dynamic> teeth, List<dynamic> hist, int n) resolveStatuses;
  final void Function(int n) onToothTap;

  const LuxuryDentalArch({
    super.key,
    required this.upperNums,
    required this.lowerNums,
    required this.teeth,
    required this.history,
    required this.allProcedures,
    required this.selectedTeeth,
    required this.multiSelect,
    required this.resolveStatuses,
    required this.onToothTap,
  });

  @override
  Widget build(BuildContext context) {
    int healthyCount = 0;
    int treatedCount = 0;
    int multiCount = 0;
    for (int n = 1; n <= 32; n++) {
      final sts = resolveStatuses(teeth, history, n);
      if (sts.isEmpty) {
        healthyCount++;
      } else {
        treatedCount++;
        if (sts.length > 1) multiCount++;
      }
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1622),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _statChip('سليمة', '$healthyCount', const Color(0xFF10B981))),
              const SizedBox(width: 6),
              Expanded(child: _statChip('متداخلة', '$multiCount', const Color(0xFFF59E0B))),
              const SizedBox(width: 6),
              Expanded(child: _statChip('إجراءات', '$treatedCount', const Color(0xFF38BDF8))),
            ],
          ),
          const SizedBox(height: 10),
          _archSection(
            'الفك العلوي • يمين (1 ← 8)',
            upperNums.sublist(0, 8),
            'يسار (9 ← 16)',
            upperNums.sublist(8, 16),
          ),
          const SizedBox(height: 8),
          _archSection(
            'الفك السفلي • يمين (32 ← 25)',
            lowerNums.sublist(0, 8),
            'يسار (24 ← 17)',
            lowerNums.sublist(8, 16),
          ),
        ],
      ),
    );
  }

  Widget _statChip(String label, String val, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withOpacity(0.38)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(
            '$label: $val',
            style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  Widget _archSection(String titleRight, List<int> rightHalf, String titleLeft, List<int> leftHalf) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF131D2B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2B3A4D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(titleRight, style: const TextStyle(color: Color(0xFF7DD3FC), fontSize: 10.5, fontWeight: FontWeight.w900)),
              Text(titleLeft, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          _toothRow(rightHalf),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Divider(color: const Color(0xFF38BDF8).withOpacity(0.22), height: 1),
          ),
          _toothRow(leftHalf),
        ],
      ),
    );
  }

  Widget _toothRow(List<int> nums) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: nums.map((n) {
        final sts = resolveStatuses(teeth, history, n);
        final selected = selectedTeeth.contains(n);
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: GestureDetector(
              onTap: () => onToothTap(n),
              child: RealisticToothWidget(
                number: n,
                statuses: sts,
                allProcedures: allProcedures,
                selected: selected,
                width: 38,
                height: 62,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
