import 'package:flutter/material.dart';
import 'models.dart';
import 'store.dart';

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.color});
  final Widget child;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFE7EAF4)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A1C2541),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: child,
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading({super.key, required this.kicker, required this.title, required this.subtitle, this.trailing});
  final String kicker;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(kicker, style: const TextStyle(color: appPrimary, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
        const SizedBox(height: 6),
        Text(title, style: const TextStyle(color: appInk, fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(subtitle, style: const TextStyle(color: Color(0xFF75809A), height: 1.45, fontSize: 13)),
      ])),
      if (trailing != null) ...[const SizedBox(width: 8), trailing!],
    ]),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(children: [
      Expanded(child: Text(title, style: const TextStyle(color: appInk, fontSize: 17, fontWeight: FontWeight.w800))),
      if (trailing != null) trailing!,
    ]),
  );
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.color, this.icon});
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
      Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    ]),
  );
}

class EmptyMessage extends StatelessWidget {
  const EmptyMessage({super.key, required this.message, this.icon = Icons.event_available_outlined});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Column(children: [
      Icon(icon, size: 34, color: const Color(0xFFAAB3C8)),
      const SizedBox(height: 10),
      Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF8993AB), fontSize: 13)),
    ]),
  );
}

class ScheduleItemTile extends StatelessWidget {
  const ScheduleItemTile({super.key, required this.item, this.ownerName, this.onDelete});
  final ScheduleItem item;
  final String? ownerName;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final color = item.isFixed ? fixedColor : flexibleColor;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Container(width: 4, height: 43, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.title, style: const TextStyle(color: appInk, fontWeight: FontWeight.w700, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text('${formatTimeRange(item.startMinute, item.endMinute)}${ownerName == null ? '' : ' · $ownerName'}',
              style: const TextStyle(color: Color(0xFF8993AB), fontSize: 11)),
        ])),
        StatusPill(label: item.isFixed ? '고정' : '비고정', color: color),
        if (onDelete != null) IconButton(
          icon: const Icon(Icons.close, size: 17),
          tooltip: '일정 삭제',
          onPressed: onDelete,
          visualDensity: VisualDensity.compact,
        ),
      ]),
    );
  }
}

class MeetingTile extends StatelessWidget {
  const MeetingTile({super.key, required this.meeting, required this.groupName, this.onDelete});
  final GroupMeeting meeting;
  final String groupName;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(children: [
      Container(
        width: 39, height: 39,
        decoration: BoxDecoration(color: appPrimary.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.groups_rounded, color: appPrimary, size: 21),
      ),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(meeting.title, style: const TextStyle(color: appInk, fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 3),
        Text('$groupName · ${formatDate(meeting.date)} · ${formatTimeRange(meeting.startMinute, meeting.endMinute)}',
            style: const TextStyle(color: Color(0xFF8993AB), fontSize: 11)),
      ])),
      if (onDelete != null) IconButton(
        onPressed: onDelete,
        icon: const Icon(Icons.close, size: 18),
        tooltip: '확정된 모임 삭제',
      ),
    ]),
  );
}

class GroupChooser extends StatelessWidget {
  const GroupChooser({super.key, required this.store});
  final GroupPlannerStore store;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(children: [
      for (final group in store.groups) ...[
        ChoiceChip(
          label: Text(group.title, overflow: TextOverflow.ellipsis),
          selected: store.activeGroup?.id == group.id,
          onSelected: (_) => store.setActiveGroup(group.id),
          showCheckmark: false,
        ),
        const SizedBox(width: 8),
      ],
    ]),
  );
}

class DemoNotice extends StatelessWidget {
  const DemoNotice({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF6E6),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFFFE7BD)),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.info_outline_rounded, color: Color(0xFFC58424), size: 19),
      const SizedBox(width: 9),
      Expanded(child: Text(
        compact
            ? '시연 모드 · 다른 멤버 일정은 예시 데이터입니다.'
            : '시연용 앱입니다. 다른 멤버의 일정은 예시 데이터이며, 실제 사용자 계정·서버 동기화·AI API는 연결되지 않았습니다.',
        style: const TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF9A691F)),
      )),
    ]),
  );
}
