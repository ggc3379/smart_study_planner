import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models.dart';
import 'store.dart';
import 'widgets.dart';

const _muted = Color(0xFF7A859C);

bool _isDesktopCalendar(BuildContext context) {
  final platform = Theme.of(context).platform;
  final isDesktop = platform == TargetPlatform.windows ||
      platform == TargetPlatform.macOS || platform == TargetPlatform.linux;
  return isDesktop && MediaQuery.sizeOf(context).width >= 860;
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<void> showScheduleEditor(
  BuildContext context,
  GroupPlannerStore store, {
  required DateTime initialDate,
  String ownerId = GroupPlannerStore.selfId,
  String? groupId,
}) async {
  final controller = TextEditingController();
  var date = justDate(initialDate);
  var start = 840;
  var end = 900;
  var fixed = true;
  String? error;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, changeDialog) => AlertDialog(
        title: const Text('일정 추가'),
        content: SingleChildScrollView(child: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(labelText: '일정 이름', hintText: '예: 팀 회의, 수업, 개인 약속'),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(formatDate(date, weekday: true)),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2024),
                  lastDate: DateTime(2035),
                );
                if (picked != null) changeDialog(() => date = picked);
              },
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: OutlinedButton(
                onPressed: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(hour: start ~/ 60, minute: start % 60),
                  );
                  if (time != null) changeDialog(() => start = time.hour * 60 + time.minute);
                },
                child: Text('시작 ${formatTime(start)}', style: const TextStyle(fontSize: 12)),
              )),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(
                onPressed: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(hour: end ~/ 60, minute: end % 60),
                  );
                  if (time != null) changeDialog(() => end = time.hour * 60 + time.minute);
                },
                child: Text('종료 ${formatTime(end)}', style: const TextStyle(fontSize: 12)),
              )),
            ]),
            const SizedBox(height: 12),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(fixed ? '고정 일정' : '비고정 일정', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(fixed ? '수업·근무처럼 변경하기 어려운 일정' : '운동·자율 공부처럼 조정 가능한 일정', style: const TextStyle(fontSize: 11)),
              value: fixed,
              activeColor: appPrimary,
              onChanged: (value) => changeDialog(() => fixed = value),
            ),
            if (error != null) Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
            ),
          ]),
        )),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('취소')),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) {
                changeDialog(() => error = '일정 이름을 입력해 주세요.');
                return;
              }
              if (end <= start) {
                changeDialog(() => error = '종료 시각은 시작 시각보다 늦어야 합니다.');
                return;
              }
              store.addSchedule(
                title: controller.text,
                date: date,
                startMinute: start,
                endMinute: end,
                isFixed: fixed,
                ownerId: ownerId,
                groupId: groupId,
              );
              Navigator.of(context).pop();
            },
            child: const Text('저장'),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
}

Future<void> showCreateGroupDialog(BuildContext context, GroupPlannerStore store) async {
  final nameController = TextEditingController();
  final descController = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('새 그룹 만들기'),
      content: SizedBox(width: 380, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nameController, autofocus: true,
            decoration: const InputDecoration(labelText: '그룹 이름', hintText: '예: 졸업 작품 팀')),
        const SizedBox(height: 12),
        TextField(controller: descController,
            decoration: const InputDecoration(labelText: '그룹 설명 (선택)', hintText: '예: 매주 회의 일정 조율')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
        FilledButton(onPressed: () {
          if (nameController.text.trim().isEmpty) return;
          store.createGroup(nameController.text, descController.text);
          Navigator.pop(context);
        }, child: const Text('그룹 생성')),
      ],
    ),
  );
  nameController.dispose();
  descController.dispose();
}

Future<void> showAddMemberDialog(
  BuildContext context,
  GroupPlannerStore store,
  PlannerGroup group,
) async {
  final nameController = TextEditingController();
  var preferred = 600;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(builder: (context, update) => AlertDialog(
      title: const Text('시연용 멤버 추가'),
      content: SizedBox(width: 370, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(controller: nameController, decoration: const InputDecoration(labelText: '멤버 이름')),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          value: preferred,
          decoration: const InputDecoration(labelText: '선호 시작 시간'),
          items: const [
            DropdownMenuItem(value: 540, child: Text('09:00부터')),
            DropdownMenuItem(value: 600, child: Text('10:00부터')),
            DropdownMenuItem(value: 720, child: Text('12:00부터')),
            DropdownMenuItem(value: 780, child: Text('13:00부터')),
          ],
          onChanged: (value) { if (value != null) update(() => preferred = value); },
        ),
        const SizedBox(height: 12),
        const Text('실제 초대·계정 연동이 아닌 화면 시연용 멤버입니다.', style: TextStyle(fontSize: 12, color: _muted)),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
        FilledButton(onPressed: () {
          if (nameController.text.trim().isEmpty) return;
          store.addMember(group, nameController.text, preferred);
          Navigator.pop(context);
        }, child: const Text('추가')),
      ],
    )),
  );
  nameController.dispose();
}

Future<void> showRenameDialog(BuildContext context, GroupPlannerStore store) async {
  final controller = TextEditingController(text: store.displayName);
  await showDialog<void>(context: context, builder: (context) => AlertDialog(
    title: const Text('내 표시 이름'),
    content: TextField(controller: controller, autofocus: true,
        decoration: const InputDecoration(labelText: '이름')),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
      FilledButton(onPressed: () {
        store.renameSelf(controller.text);
        Navigator.pop(context);
      }, child: const Text('저장')),
    ],
  ));
  controller.dispose();
}


/// Calendar shared by Home and Group. Only wide/desktop layouts use compact rows.
class _OverviewCalendar extends StatelessWidget {
  const _OverviewCalendar({
    required this.visibleMonth,
    required this.selectedDate,
    required this.today,
    required this.onMonthChanged,
    required this.onDateSelected,
    required this.dayColors,
    this.dayCountLabel,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final DateTime today;
  final ValueChanged<int> onMonthChanged;
  final ValueChanged<DateTime> onDateSelected;
  final List<Color> Function(DateTime) dayColors;
  final String? Function(DateTime)? dayCountLabel;

  @override
  Widget build(BuildContext context) {
    final compactDesktop = _isDesktopCalendar(context);
    final monthStart = DateTime(visibleMonth.year, visibleMonth.month);
    final leading = monthStart.weekday - 1;
    final days = DateTime(visibleMonth.year, visibleMonth.month + 1, 0).day;
    final cells = ((leading + days + 6) ~/ 7) * 7;
    const weekNames = ['월', '화', '수', '목', '금', '토', '일'];

    return SurfaceCard(
      padding: EdgeInsets.all(compactDesktop ? 15 : 16),
      child: Column(children: [
        Row(children: [
          IconButton(
            tooltip: '이전 달',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () => onMonthChanged(-1),
          ),
          Expanded(child: Text(
            '${visibleMonth.year}년 ${visibleMonth.month}월',
            textAlign: TextAlign.center,
            style: const TextStyle(color: appInk, fontWeight: FontWeight.w800, fontSize: 17),
          )),
          TextButton(onPressed: () => onDateSelected(today), child: const Text('오늘')),
          IconButton(
            tooltip: '다음 달',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: () => onMonthChanged(1),
          ),
        ]),
        SizedBox(height: compactDesktop ? 6 : 11),
        Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(child: Center(child: Text(
              weekNames[i],
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: i == 6 ? fixedColor : _muted,
              ),
            ))),
        ]),
        SizedBox(height: compactDesktop ? 6 : 9),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cells,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            crossAxisSpacing: compactDesktop ? 6 : 4,
            mainAxisSpacing: compactDesktop ? 4 : 5,
            childAspectRatio: 0.86,
            mainAxisExtent: compactDesktop ? 46 : null,
          ),
          itemBuilder: (context, index) {
            final date = monthStart.add(Duration(days: index - leading));
            final inMonth = date.month == visibleMonth.month;
            final selected = sameDate(date, selectedDate);
            final isToday = sameDate(date, today);
            final colors = inMonth ? dayColors(date) : <Color>[];
            final countText = inMonth ? dayCountLabel?.call(date) : null;
            return InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: () => onDateSelected(date),
              child: Container(
                decoration: BoxDecoration(
                  color: selected ? appPrimary : (isToday ? const Color(0xFFF0F2FF) : Colors.white),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: selected ? appPrimary : const Color(0xFFE7EAF3),
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('${date.day}', style: TextStyle(
                    color: !inMonth ? const Color(0xFFB8C0CF) : (selected ? Colors.white : appInk),
                    fontWeight: selected || isToday ? FontWeight.w800 : FontWeight.w500,
                    fontSize: 12,
                  )),
                  const SizedBox(height: 3),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (final color in colors.take(3))
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        height: 4,
                        width: 4,
                        decoration: BoxDecoration(
                          color: selected ? Colors.white : color,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ]),
                  if (countText != null) ...[
                    const SizedBox(height: 2),
                    Text(countText, style: TextStyle(
                      color: selected ? Colors.white : _muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    )),
                  ],
                ]),
              ),
            );
          },
        ),
        SizedBox(height: compactDesktop ? 10 : 13),
        const Wrap(spacing: 13, runSpacing: 7, children: [
          _Legend(label: '고정 일정', color: fixedColor),
          _Legend(label: '비고정 일정', color: flexibleColor),
          _Legend(label: '그룹 모임', color: meetingColor),
        ]),
      ]),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store, required this.goTo});
  final GroupPlannerStore store;
  final void Function(int) goTo;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late DateTime selectedDate = widget.store.today;
  late DateTime visibleMonth = DateTime(selectedDate.year, selectedDate.month);

  void _changeMonth(int delta) => setState(() =>
      visibleMonth = DateTime(visibleMonth.year, visibleMonth.month + delta));

  void _selectDate(DateTime date) => setState(() {
    selectedDate = justDate(date);
    visibleMonth = DateTime(date.year, date.month);
  });

  List<Color> _colorsForDate(DateTime date) {
    final items = widget.store.ownSchedulesOn(date);
    final meetings = widget.store.myMeetingsOn(date);
    return [
      if (items.any((item) => item.isFixed)) fixedColor,
      if (items.any((item) => !item.isFixed)) flexibleColor,
      if (meetings.isNotEmpty) meetingColor,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final todayItems = widget.store.ownSchedulesOn(selectedDate);
    final todayMeetings = widget.store.myMeetingsOn(selectedDate);
    final upcoming = widget.store.allUpcomingMeetings();
    return ListView(padding: const EdgeInsets.fromLTRB(18, 20, 18, 28), children: [
      PageHeading(
        kicker: '스마트 그룹플래너  ·  GROUP PLANNER',
        title: '함께 맞추는 우리의 시간',
        subtitle: '${widget.store.displayName}님의 일정과 그룹별 모임 시간을 한곳에서 관리하세요.',
        trailing: IconButton(
          tooltip: '이름 바꾸기',
          onPressed: () => showRenameDialog(context, widget.store),
          icon: const Icon(Icons.account_circle_outlined, color: appPrimary, size: 29),
        ),
      ),
      const SectionHeading(title: '내 캘린더'),
      _OverviewCalendar(
        visibleMonth: visibleMonth,
        selectedDate: selectedDate,
        today: widget.store.today,
        onMonthChanged: _changeMonth,
        onDateSelected: _selectDate,
        dayColors: _colorsForDate,
      ),
      const SizedBox(height: 19),
      SectionHeading(
        title: '${formatDate(selectedDate, weekday: true)} 일정',
        trailing: TextButton.icon(
          onPressed: () => showScheduleEditor(context, widget.store, initialDate: selectedDate),
          icon: const Icon(Icons.add, size: 16), label: const Text('추가'),
        ),
      ),
      SurfaceCard(child: Column(children: [
        if (todayItems.isEmpty && todayMeetings.isEmpty)
          const EmptyMessage(message: '선택한 날짜에 일정이 없습니다.\n일정을 추가해 보세요.'),
        for (final entry in todayItems) ScheduleItemTile(item: entry),
        for (final meeting in todayMeetings)
          MeetingTile(meeting: meeting, groupName: widget.store.groupNameForMeeting(meeting)),
        if (todayItems.isNotEmpty || todayMeetings.isNotEmpty) ...[
          const SizedBox(height: 6),
          TextButton(onPressed: () => widget.goTo(1), child: const Text('내 일정 캘린더 보기')),
        ],
      ])),
      const SizedBox(height: 22),
      Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4F46E5), Color(0xFF776FF3)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFDE68A), size: 27),
          const SizedBox(height: 9),
          const Text('언제 모이는 게 가장 좋을까요?',
              style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          const Text('멤버들의 고정·비고정 일정을 비교해서\n모두에게 적합한 시간을 추천합니다.',
              style: TextStyle(color: Color(0xFFE8E7FF), fontSize: 13, height: 1.5)),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: appPrimary),
            onPressed: () => widget.goTo(3),
            icon: const Icon(Icons.search_rounded, size: 18),
            label: const Text('그룹 모임 시간 찾기'),
          ),
        ]),
      ),
      const SizedBox(height: 22),
      SectionHeading(
        title: '참여 중인 그룹',
        trailing: TextButton.icon(
          onPressed: () => showCreateGroupDialog(context, widget.store),
          icon: const Icon(Icons.add, size: 16), label: const Text('그룹 만들기'),
        ),
      ),
      for (final group in widget.store.groups) Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SurfaceCard(child: InkWell(
          onTap: () { widget.store.setActiveGroup(group.id); widget.goTo(2); },
          borderRadius: BorderRadius.circular(15),
          child: Row(children: [
            Container(
              height: 44, width: 44,
              decoration: BoxDecoration(color: appPrimary.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.groups_rounded, color: appPrimary),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(group.title, style: const TextStyle(color: appInk, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('${group.members.length}명 참여 · ${group.description}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 11)),
            ])),
            const Icon(Icons.chevron_right, color: _muted),
          ]),
        )),
      ),
      const SizedBox(height: 10),
      const SectionHeading(title: '확정된 모임'),
      SurfaceCard(child: Column(children: [
        if (upcoming.isEmpty)
          const EmptyMessage(message: '아직 확정된 모임이 없습니다.\n추천 탭에서 모임을 확정해 보세요.'),
        for (final item in upcoming.take(3))
          MeetingTile(meeting: item, groupName: widget.store.groupNameForMeeting(item)),
      ])),
      const SizedBox(height: 16),
      const DemoNotice(compact: true),
    ]);
  }
}

class PersonalScheduleScreen extends StatefulWidget {
  const PersonalScheduleScreen({super.key, required this.store});
  final GroupPlannerStore store;

  @override
  State<PersonalScheduleScreen> createState() => _PersonalScheduleScreenState();
}

class _PersonalScheduleScreenState extends State<PersonalScheduleScreen> {
  late DateTime selectedDate = widget.store.today;
  late DateTime shownMonth = DateTime(selectedDate.year, selectedDate.month);

  void _changeMonth(int delta) {
    setState(() => shownMonth = DateTime(shownMonth.year, shownMonth.month + delta));
  }

  Widget _calendar() {
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    final firstDay = DateTime(shownMonth.year, shownMonth.month);
    final leading = firstDay.weekday - 1;
    final lastDay = DateTime(shownMonth.year, shownMonth.month + 1, 0).day;
    final cells = ((leading + lastDay + 6) ~/ 7) * 7;
    return SurfaceCard(child: Column(children: [
      Row(children: [
        IconButton(
          tooltip: '이전 달',
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _changeMonth(-1),
        ),
        Expanded(child: Text('${shownMonth.year}년 ${shownMonth.month}월',
            textAlign: TextAlign.center,
            style: const TextStyle(color: appInk, fontWeight: FontWeight.w800, fontSize: 17))),
        TextButton(onPressed: () => setState(() {
          selectedDate = widget.store.today;
          shownMonth = DateTime(selectedDate.year, selectedDate.month);
        }), child: const Text('오늘')),
        IconButton(
          tooltip: '다음 달',
          icon: const Icon(Icons.chevron_right),
          onPressed: () => _changeMonth(1),
        ),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        for (var i = 0; i < 7; i++) Expanded(child: Center(child: Text(weekdays[i],
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                color: i == 6 ? fixedColor : _muted)))),
      ]),
      const SizedBox(height: 8),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: cells,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7, crossAxisSpacing: 4,
          mainAxisSpacing: _isDesktopCalendar(context) ? 4 : 5,
          childAspectRatio: 0.86,
          mainAxisExtent: _isDesktopCalendar(context) ? 46 : null,
        ),
        itemBuilder: (context, index) {
          final date = firstDay.add(Duration(days: index - leading));
          final currentMonth = date.month == shownMonth.month;
          final selected = sameDate(date, selectedDate);
          final isToday = sameDate(date, widget.store.today);
          final own = widget.store.ownSchedulesOn(date);
          final meetings = widget.store.myMeetingsOn(date);
          final hasFixed = own.any((event) => event.isFixed);
          final hasFlexible = own.any((event) => !event.isFixed);
          return InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() {
              selectedDate = date;
              if (!currentMonth) shownMonth = DateTime(date.year, date.month);
            }),
            child: Container(
              decoration: BoxDecoration(
                color: selected ? appPrimary.withValues(alpha: 0.11) : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: selected ? appPrimary : const Color(0xFFE8EAF2), width: selected ? 1.4 : 1),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('${date.day}', style: TextStyle(
                  fontSize: 12, fontWeight: selected || isToday ? FontWeight.w800 : FontWeight.w500,
                  color: currentMonth ? appInk : const Color(0xFFB9C1D2),
                )),
                const SizedBox(height: 5),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (hasFixed) _dot(fixedColor),
                  if (hasFlexible) _dot(flexibleColor),
                  if (meetings.isNotEmpty) _dot(meetingColor),
                  if (!hasFixed && !hasFlexible && meetings.isEmpty && isToday) _dot(appPrimary),
                ]),
              ]),
            ),
          );
        },
      ),
      const SizedBox(height: 13),
      const Wrap(spacing: 12, runSpacing: 7, children: [
        _Legend(label: '고정 일정', color: fixedColor),
        _Legend(label: '비고정 일정', color: flexibleColor),
        _Legend(label: '그룹 모임', color: meetingColor),
      ]),
    ]));
  }

  Widget _dot(Color color) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 1.5),
    child: Container(width: 5, height: 5, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
  );

  @override
  Widget build(BuildContext context) {
    final own = widget.store.ownSchedulesOn(selectedDate);
    final meetings = widget.store.myMeetingsOn(selectedDate);
    return ListView(padding: const EdgeInsets.fromLTRB(18, 20, 18, 28), children: [
      const PageHeading(
        kicker: 'MY CALENDAR',
        title: '내 일정',
        subtitle: '고정 일정과 조정 가능한 일정을 구분해 등록하세요. 날짜를 누르면 그날의 일정이 바로 나타납니다.',
      ),
      _calendar(),
      const SizedBox(height: 20),
      SectionHeading(
        title: '${formatDate(selectedDate, weekday: true)} 일정',
        trailing: FilledButton.icon(
          onPressed: () => showScheduleEditor(context, widget.store, initialDate: selectedDate),
          icon: const Icon(Icons.add, size: 16),
          label: const Text('일정 추가'),
        ),
      ),
      SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (own.isEmpty && meetings.isEmpty)
          const EmptyMessage(message: '해당 날짜에 일정이 없습니다.\n새 일정을 추가해 보세요.'),
        for (final item in own)
          ScheduleItemTile(
            item: item,
            onDelete: () => widget.store.deleteSchedule(item),
          ),
        for (final meeting in meetings)
          MeetingTile(meeting: meeting, groupName: widget.store.groupNameForMeeting(meeting)),
      ])),
      const SizedBox(height: 13),
      const SurfaceCard(
        color: Color(0xFFF0F2FF),
        child: Text('고정 일정은 모임 시간 후보에서 제외되고, 비고정 일정은 조정 비용으로 계산됩니다.',
            style: TextStyle(color: Color(0xFF5459A0), fontSize: 12, height: 1.5)),
      ),
    ]);
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 5),
    Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
  ]);
}

class GroupScreen extends StatefulWidget {
  const GroupScreen({super.key, required this.store, required this.goTo});
  final GroupPlannerStore store;
  final void Function(int) goTo;

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen> {
  late DateTime pickedDate = widget.store.today;
  late DateTime shownMonth = DateTime(pickedDate.year, pickedDate.month);

  void _changeMonth(int delta) => setState(() =>
      shownMonth = DateTime(shownMonth.year, shownMonth.month + delta));

  void _selectDate(DateTime date) => setState(() {
    pickedDate = justDate(date);
    shownMonth = DateTime(date.year, date.month);
  });

  List<ScheduleItem> _dailyMemberEvents(PlannerGroup group, TeamMember member, DateTime date) =>
      widget.store.schedulesForMember(group, member, date)
          .where((item) => !item.id.startsWith('meeting_')).toList();

  List<Color> _colorsForGroupDate(PlannerGroup group, DateTime date) {
    var fixed = false;
    var flexible = false;
    for (final member in group.members) {
      for (final item in _dailyMemberEvents(group, member, date)) {
        if (item.isFixed) fixed = true;
        else flexible = true;
      }
    }
    return [
      if (fixed) fixedColor,
      if (flexible) flexibleColor,
      if (group.meetings.any((m) => sameDate(m.date, date))) meetingColor,
    ];
  }

  String? _memberCountOn(PlannerGroup group, DateTime date) {
    var count = 0;
    for (final member in group.members) {
      if (widget.store.schedulesForMember(group, member, date).isNotEmpty) count++;
    }
    return count == 0 ? null : '$count명';
  }

  Future<void> _addMemberSchedule(PlannerGroup group) async {
    final selectedMember = await showModalBottomSheet<TeamMember>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 5, 16, 13),
            child: Text('일정을 등록할 멤버 선택', style: TextStyle(
              color: appInk, fontSize: 17, fontWeight: FontWeight.w800)),
          ),
          for (final member in group.members)
            ListTile(
              leading: const Icon(Icons.person_outline_rounded, color: appPrimary),
              title: Text(widget.store.memberName(member)),
              onTap: () => Navigator.pop(sheetContext, member),
            ),
          const SizedBox(height: 8),
        ],
      )),
    );
    if (selectedMember == null || !mounted) return;
    await showScheduleEditor(
      context,
      widget.store,
      initialDate: pickedDate,
      ownerId: selectedMember.id,
      groupId: selectedMember.id == GroupPlannerStore.selfId ? null : group.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.store.activeGroup;
    final entries = <({TeamMember member, ScheduleItem item})>[];
    if (group != null) {
      for (final member in group.members) {
        for (final item in _dailyMemberEvents(group, member, pickedDate)) {
          entries.add((member: member, item: item));
        }
      }
      entries.sort((a, b) => a.item.startMinute.compareTo(b.item.startMinute));
    }
    final meetings = group == null
        ? <GroupMeeting>[]
        : group.meetings.where((m) => sameDate(m.date, pickedDate)).toList()
            ..sort((a, b) => a.startMinute.compareTo(b.startMinute));

    return ListView(padding: const EdgeInsets.fromLTRB(18, 20, 18, 28), children: [
      PageHeading(
        kicker: 'TEAM WORKSPACE',
        title: '그룹 일정 캘린더',
        subtitle: '날짜를 선택해 누가 어떤 일정을 가지고 있는지 확인하세요.',
        trailing: IconButton.filledTonal(
          tooltip: '새 그룹',
          onPressed: () => showCreateGroupDialog(context, widget.store),
          icon: const Icon(Icons.group_add_outlined),
        ),
      ),
      const DemoNotice(compact: true),
      const SizedBox(height: 16),
      GroupChooser(store: widget.store),
      const SizedBox(height: 16),
      if (group != null) ...[
        SurfaceCard(color: const Color(0xFFF0F2FF), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(group.title, style: const TextStyle(color: appInk, fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(group.description.isEmpty ? '그룹 소개가 없습니다.' : group.description,
                style: const TextStyle(color: _muted, fontSize: 12)),
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.people_outline, color: appPrimary, size: 17),
              const SizedBox(width: 6),
              Expanded(child: Text('멤버 ${group.members.length}명', style: const TextStyle(
                  color: appInk, fontWeight: FontWeight.w700, fontSize: 12))),
              OutlinedButton.icon(
                onPressed: () => showAddMemberDialog(context, widget.store, group),
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                label: const Text('멤버 추가'),
              ),
            ]),
          ],
        )),
        const SizedBox(height: 18),
        _OverviewCalendar(
          visibleMonth: shownMonth,
          selectedDate: pickedDate,
          today: widget.store.today,
          onMonthChanged: _changeMonth,
          onDateSelected: _selectDate,
          dayColors: (date) => _colorsForGroupDate(group, date),
          dayCountLabel: (date) => _memberCountOn(group, date),
        ),
        const SizedBox(height: 18),
        SectionHeading(
          title: '${formatDate(pickedDate, weekday: true)} · 그룹 일정',
          trailing: OutlinedButton.icon(
            onPressed: () => _addMemberSchedule(group),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('일정 추가'),
          ),
        ),
        SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (entries.isEmpty && meetings.isEmpty)
            const EmptyMessage(message: '선택한 날짜에 그룹 일정이 없습니다.\n날짜를 바꾸거나 일정을 추가해 보세요.'),
          for (final entry in entries) Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: appPrimary.withValues(alpha: 0.10),
                child: Text(widget.store.memberName(entry.member).substring(0, 1),
                    style: const TextStyle(fontSize: 12, color: appPrimary, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.store.memberName(entry.member), style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w800, color: appInk)),
                ScheduleItemTile(
                  item: entry.item,
                  onDelete: () => widget.store.deleteSchedule(entry.item),
                ),
              ])),
            ]),
          ),
          for (final meeting in meetings)
            MeetingTile(meeting: meeting, groupName: group.title),
        ])),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: () => widget.goTo(3),
          icon: const Icon(Icons.auto_awesome_rounded),
          label: const Text('이 그룹의 모임 시간 추천받기'),
        )),
        const SizedBox(height: 22),
        const SectionHeading(title: '확정된 그룹 모임'),
        SurfaceCard(child: Column(children: [
          if (group.meetings.isEmpty)
            const EmptyMessage(message: '아직 확정된 그룹 모임이 없습니다.'),
          for (final meeting in group.meetings)
            MeetingTile(
              meeting: meeting,
              groupName: group.title,
              onDelete: () => widget.store.deleteMeeting(group, meeting),
            ),
        ])),
      ],
    ]);
  }
}

// One calendar handles a single day, a week, or any custom date range.
// Tap once for a day, tap twice for a range, or drag across dates.
class RecommendScreen extends StatefulWidget {
  const RecommendScreen({super.key, required this.store});
  final GroupPlannerStore store;

  @override
  State<RecommendScreen> createState() => _RecommendScreenState();
}

class _RecommendScreenState extends State<RecommendScreen> {
  final TextEditingController hoursController = TextEditingController(text: '1');
  final TextEditingController minutesController = TextEditingController(text: '0');
  int duration = 60;
  String? durationError;
  bool searched = false;
  bool awaitingEndDate = false;
  late DateTime shownMonth = DateTime(widget.store.today.year, widget.store.today.month);
  late DateTime rangeStart = widget.store.today;
  late DateTime rangeEnd = widget.store.today;
  DateTime? dragAnchor;

  @override
  void dispose() {
    hoursController.dispose();
    minutesController.dispose();
    super.dispose();
  }

  void _durationChanged(String _) {
    setState(() {
      searched = false;
      durationError = null;
    });
  }

  int? get _enteredDuration {
    final hours = int.tryParse(hoursController.text.trim());
    final minutes = int.tryParse(minutesController.text.trim());
    if (hours == null || minutes == null || minutes > 59) return null;
    final total = hours * 60 + minutes;
    if (total < 1 || total > 780) return null;
    return total;
  }

  String get _durationSummary {
    final total = _enteredDuration;
    if (total == null) return '올바른 모임 시간을 입력해 주세요.';
    final hours = total ~/ 60;
    final minutes = total % 60;
    final result = <String>[];
    if (hours > 0) result.add('${hours}시간');
    if (minutes > 0) result.add('${minutes}분');
    return '${result.join(" ")} · 총 ${total}분';
  }

  DateTime get queryStart => justDate(rangeStart);
  DateTime get queryEnd => justDate(rangeEnd);
  int get selectedDayCount => queryEnd.difference(queryStart).inDays + 1;

  void _tapDate(DateTime date) {
    final chosen = justDate(date);
    setState(() {
      if (!awaitingEndDate) {
        rangeStart = chosen;
        rangeEnd = chosen;
        awaitingEndDate = true;
      } else {
        if (chosen.isBefore(rangeStart)) {
          rangeEnd = rangeStart;
          rangeStart = chosen;
        } else {
          rangeEnd = chosen;
        }
        awaitingEndDate = false;
      }
      searched = false;
    });
  }

  void _dragTo(DateTime date) {
    if (dragAnchor == null) return;
    final chosen = justDate(date);
    setState(() {
      if (chosen.isBefore(dragAnchor!)) {
        rangeStart = chosen;
        rangeEnd = dragAnchor!;
      } else {
        rangeStart = dragAnchor!;
        rangeEnd = chosen;
      }
      awaitingEndDate = false;
      searched = false;
    });
  }

  DateTime? _hitDate({
    required Offset local,
    required double width,
    required int leading,
    required int daysInMonth,
    required int rows,
    required double spacingX,
    required double spacingY,
    required double rowHeight,
  }) {
    final side = (width - 6 * spacingX) / 7;
    if (side <= 0 || local.dx < 0 || local.dy < 0) return null;
    final col = (local.dx / (side + spacingX)).floor();
    final row = (local.dy / (rowHeight + spacingY)).floor();
    if (col < 0 || col > 6 || row < 0 || row >= rows) return null;
    final day = row * 7 + col - leading + 1;
    if (day < 1 || day > daysInMonth) return null;
    return DateTime(shownMonth.year, shownMonth.month, day);
  }

  void _startSearch() {
    final total = _enteredDuration;
    if (total == null) {
      setState(() {
        searched = false;
        durationError = '0시간 1분부터 13시간까지 입력할 수 있어요. 분은 0~59 사이여야 해요.';
      });
      return;
    }
    if (selectedDayCount > 90) {
      _showMessage(context, '탐색 범위는 최대 90일까지 선택할 수 있어요.');
      return;
    }
    setState(() {
      duration = total;
      durationError = null;
      awaitingEndDate = false;
      searched = true;
    });
  }

  Future<void> _confirm(PlannerGroup group, TimeSuggestion suggestion) async {
    final controller = TextEditingController(text: '${group.title} 모임');
    await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('모임 시간 확정'),
      content: SizedBox(width: 370, child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${formatDate(suggestion.date, weekday: true)}\n${formatTimeRange(suggestion.startMinute, suggestion.endMinute)}',
              style: const TextStyle(color: appInk, fontWeight: FontWeight.w800, height: 1.6)),
          const SizedBox(height: 15),
          TextField(controller: controller, decoration: const InputDecoration(labelText: '모임 이름')),
          const SizedBox(height: 10),
          const Text('확정하면 그룹 모임과 내 캘린더에 반영됩니다.\n(이 기기의 시연 데이터에만 저장)',
              style: TextStyle(fontSize: 12, color: _muted, height: 1.5)),
        ],
      )),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('취소')),
        FilledButton(onPressed: () {
          if (controller.text.trim().isEmpty) return;
          widget.store.confirmMeeting(group, controller.text, suggestion);
          Navigator.pop(dialogContext);
          if (mounted) {
            setState(() => searched = false);
            _showMessage(context, '모임을 확정했어요. 내 일정과 그룹 탭에서 확인하세요.');
          }
        }, child: const Text('확정하기')),
      ],
    ));
    controller.dispose();
  }

  Widget _calendar(PlannerGroup? group) {
    final monthStart = DateTime(shownMonth.year, shownMonth.month, 1);
    final leading = monthStart.weekday - 1;
    final daysInMonth = DateTime(shownMonth.year, shownMonth.month + 1, 0).day;
    final rows = (leading + daysInMonth + 6) ~/ 7;
    final cells = rows * 7;
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    const spacingX = 4.0;
    const spacingY = 5.0;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          width: 37,
          height: 37,
          decoration: BoxDecoration(
            color: appPrimary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.calendar_month_rounded, color: appPrimary, size: 21),
        ),
        const SizedBox(width: 11),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('언제 모일까요?', style: TextStyle(color: appInk, fontSize: 17, fontWeight: FontWeight.w800)),
          SizedBox(height: 4),
          Text('날짜를 누르거나 드래그해 기간 선택', style: TextStyle(color: _muted, fontSize: 12)),
        ])),
      ]),
      const SizedBox(height: 16),
      Row(children: [
        IconButton(
          tooltip: '이전 달',
          onPressed: () => setState(() => shownMonth = DateTime(shownMonth.year, shownMonth.month - 1)),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(child: Center(child: Text(
          '${shownMonth.year}년 ${shownMonth.month}월',
          style: const TextStyle(color: appInk, fontWeight: FontWeight.w800, fontSize: 16),
        ))),
        IconButton(
          tooltip: '다음 달',
          onPressed: () => setState(() => shownMonth = DateTime(shownMonth.year, shownMonth.month + 1)),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        for (var dayIndex = 0; dayIndex < 7; dayIndex++)
          Expanded(child: Center(child: Text(
            weekdays[dayIndex],
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: dayIndex == 6 ? fixedColor : _muted,
            ),
          ))),
      ]),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (context, constraints) {
        final gridWidth = constraints.maxWidth;
        final cellSide = (gridWidth - 6 * spacingX) / 7;
        final desktopCalendar = _isDesktopCalendar(context);
        final cellHeight = desktopCalendar ? 46.0 : cellSide;
        final gridHeight = rows * cellHeight + (rows - 1) * spacingY;
        DateTime? getDate(Offset point) => _hitDate(
          local: point,
          width: gridWidth,
          leading: leading,
          daysInMonth: daysInMonth,
          rows: rows,
          spacingX: spacingX,
          spacingY: spacingY,
          rowHeight: cellHeight,
        );
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final date = getDate(details.localPosition);
            if (date != null) _tapDate(date);
          },
          onPanDown: (details) => dragAnchor = getDate(details.localPosition),
          onPanStart: (details) {
            if (dragAnchor != null) _dragTo(dragAnchor!);
          },
          onPanUpdate: (details) {
            final date = getDate(details.localPosition);
            if (date != null) _dragTo(date);
          },
          onPanEnd: (_) => dragAnchor = null,
          onPanCancel: () => dragAnchor = null,
          child: SizedBox(
            height: gridHeight,
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cells,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                crossAxisSpacing: spacingX,
                mainAxisSpacing: spacingY,
                childAspectRatio: 1,
                mainAxisExtent: desktopCalendar ? cellHeight : null,
              ),
              itemBuilder: (context, index) {
                final date = monthStart.add(Duration(days: index - leading));
                final inMonth = date.month == shownMonth.month;
                final inRange = inMonth && !date.isBefore(queryStart) && !date.isAfter(queryEnd);
                final isBoundary = inMonth && (sameDate(date, queryStart) || sameDate(date, queryEnd));
                final isToday = sameDate(date, widget.store.today);
                final hasFixed = group != null && group.members.any((member) =>
                  widget.store.schedulesForMember(group, member, date).any((item) => item.isFixed));
                final hasFlexible = group != null && group.members.any((member) =>
                  widget.store.schedulesForMember(group, member, date).any((item) => !item.isFixed));
                return Semantics(
                  label: '${date.year}년 ${date.month}월 ${date.day}일${inRange ? ', 탐색 날짜로 선택됨' : ''}',
                  selected: inRange,
                  child: Container(
                    decoration: BoxDecoration(
                      color: inMonth && inRange
                          ? (isBoundary ? appPrimary : appPrimary.withValues(alpha: 0.10))
                          : (isToday ? const Color(0xFFF2F4FF) : Colors.white),
                      borderRadius: BorderRadius.circular(isBoundary ? 14 : 11),
                      border: Border.all(
                        color: isBoundary ? appPrimary : (isToday ? const Color(0xFFCDD3F8) : const Color(0xFFECEDF4)),
                        width: isBoundary ? 1.4 : 1,
                      ),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('${date.day}', style: TextStyle(
                        color: !inMonth ? const Color(0xFFBFC6D4) : (isBoundary ? Colors.white : appInk),
                        fontWeight: isBoundary || isToday ? FontWeight.w800 : FontWeight.w500,
                        fontSize: 12,
                      )),
                      const SizedBox(height: 3),
                      if (inMonth && (hasFixed || hasFlexible))
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          if (hasFixed) _calendarDot(isBoundary ? Colors.white : fixedColor),
                          if (hasFlexible) _calendarDot(isBoundary ? Colors.white70 : flexibleColor),
                        ])
                      else
                        const SizedBox(height: 4),
                    ]),
                  ),
                );
              },
            ),
          ),
        );
      }),
      const SizedBox(height: 14),
      Row(children: [
        _legendDot(fixedColor, '고정 일정'),
        const SizedBox(width: 16),
        _legendDot(flexibleColor, '비고정 일정'),
      ]),
      const SizedBox(height: 16),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F2FF),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFDFE4FF)),
        ),
        child: Row(children: [
          const Icon(Icons.event_available_rounded, color: appPrimary, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('선택한 탐색 기간', style: TextStyle(color: _muted, fontSize: 11)),
            const SizedBox(height: 4),
            Text(sameDate(queryStart, queryEnd)
                ? formatDate(queryStart, weekday: true)
                : '${formatDate(queryStart)} ~ ${formatDate(queryEnd)}',
                style: const TextStyle(color: appInk, fontWeight: FontWeight.w800, fontSize: 14)),
            if (awaitingEndDate) ...[
              const SizedBox(height: 4),
              const Text('다른 날짜를 누르면 범위가 완성됩니다.',
                  style: TextStyle(color: appPrimary, fontSize: 11)),
            ],
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
            child: Text('$selectedDayCount일', style: const TextStyle(color: appPrimary, fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    ]);
  }

  Widget _calendarDot(Color color) => Container(
    width: 4, height: 4,
    margin: const EdgeInsets.symmetric(horizontal: 1.5),
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  Widget _legendDot(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 6),
    Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
  ]);

  @override
  Widget build(BuildContext context) {
    final group = widget.store.activeGroup;
    final suggestions = searched && group != null
        ? widget.store.recommend(
            group,
            durationMinutes: duration,
            startDate: queryStart,
            endDate: queryEnd,
          )
        : <TimeSuggestion>[];

    return ListView(padding: const EdgeInsets.fromLTRB(18, 20, 18, 28), children: [
      const PageHeading(
        kicker: 'SMART SCHEDULING',
        title: '모임 시간 추천',
        subtitle: '날짜 하나 또는 원하는 기간을 선택하면 그룹 일정에서 가능한 시간을 찾아드립니다.',
      ),
      const DemoNotice(compact: true),
      const SizedBox(height: 17),
      SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('대상 그룹', style: TextStyle(color: appInk, fontWeight: FontWeight.w800)),
        const SizedBox(height: 9),
        GroupChooser(store: widget.store),
        const SizedBox(height: 16),
        const Text('모임 총 소요시간', style: TextStyle(color: appInk, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('원하는 모임 길이를 직접 입력해 주세요.',
            style: TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextField(
            controller: hoursController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: _durationChanged,
            decoration: const InputDecoration(
              labelText: '시간',
              suffixText: '시간',
              hintText: '1',
              prefixIcon: Icon(Icons.schedule_outlined, size: 20),
            ),
          )),
          const SizedBox(width: 10),
          Expanded(child: TextField(
            controller: minutesController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: _durationChanged,
            decoration: const InputDecoration(
              labelText: '분',
              suffixText: '분',
              hintText: '30',
            ),
          )),
        ]),
        const SizedBox(height: 11),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline_rounded, size: 16,
              color: durationError == null ? appPrimary : fixedColor),
          const SizedBox(width: 7),
          Expanded(child: Text(durationError ?? _durationSummary,
              style: TextStyle(
                color: durationError == null ? appPrimary : fixedColor,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                height: 1.45,
              ))),
        ]),
      ])),
      const SizedBox(height: 14),
      SurfaceCard(child: _calendar(group)),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: FilledButton.icon(
        onPressed: group == null ? null : _startSearch,
        icon: const Icon(Icons.manage_search_rounded),
        label: const Text('선택한 날짜에서 시간 탐색'),
      )),
      const SizedBox(height: 12),
      if (!searched)
        const SurfaceCard(child: EmptyMessage(
          message: '달력에서 날짜나 기간을 선택한 뒤 탐색 버튼을 눌러 주세요.',
          icon: Icons.event_available_outlined,
        ))
      else ...[
        SectionHeading(title: '추천 결과 · ${suggestions.length}개',
            trailing: const StatusPill(label: '규칙 기반 분석', color: appPrimary)),
        if (suggestions.isEmpty)
          const SurfaceCard(child: EmptyMessage(
            message: '선택한 날짜에 가능한 시간이 없어요.\n다른 날짜를 선택하거나 모임 길이를 줄여 보세요.',
            icon: Icons.event_busy_outlined,
          )),
        for (var i = 0; i < suggestions.length; i++) Padding(
          padding: const EdgeInsets.only(bottom: 11),
          child: SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 33, height: 33, alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == 0 ? appPrimary : const Color(0xFFEDF0F7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('${i + 1}', style: TextStyle(
                  color: i == 0 ? Colors.white : appInk,
                  fontWeight: FontWeight.w800,
                )),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(formatDate(suggestions[i].date, weekday: true),
                  style: const TextStyle(color: appInk, fontSize: 16, fontWeight: FontWeight.w800))),
              StatusPill(
                label: suggestions[i].flexibleConflicts == 0 ? '충돌 적음' : '일정 조정 필요',
                color: suggestions[i].flexibleConflicts == 0 ? flexibleColor : const Color(0xFFDE9131),
              ),
            ]),
            const SizedBox(height: 10),
            Text(formatTimeRange(suggestions[i].startMinute, suggestions[i].endMinute),
                style: const TextStyle(color: appPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Text(suggestions[i].explanation,
                style: const TextStyle(color: _muted, fontSize: 12, height: 1.5)),
            const SizedBox(height: 13),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(
              onPressed: () => _confirm(group!, suggestions[i]),
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: const Text('이 시간으로 모임 확정'),
            )),
          ])),
        ),
        const SizedBox(height: 7),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 2),
          child: Text('고정 일정과 겹치는 시간은 추천하지 않으며, 비고정 일정 충돌은 조정 필요로 표시합니다.\n실제 AI API는 연결되지 않은 화면 시연 버전입니다.',
              style: TextStyle(color: _muted, fontSize: 11, height: 1.55)),
        ),
      ],
    ]);
  }
}
