import 'package:flutter/foundation.dart';
import 'models.dart';

class GroupPlannerStore extends ChangeNotifier {
  static const selfId = 'self';
  final List<ScheduleItem> schedules = [];
  final List<PlannerGroup> groups = [];
  String displayName = '나';
  String? activeGroupId;
  int _counter = 0;

  GroupPlannerStore() {
    _seedExample();
  }

  String _id(String prefix) => '${prefix}_${_counter++}';
  DateTime get today => justDate(DateTime.now());

  PlannerGroup? get activeGroup {
    if (groups.isEmpty) return null;
    for (final group in groups) {
      if (group.id == activeGroupId) return group;
    }
    return groups.first;
  }

  String memberName(TeamMember member) =>
      member.id == selfId ? displayName : member.name;

  void setActiveGroup(String groupId) {
    activeGroupId = groupId;
    notifyListeners();
  }

  void renameSelf(String newName) {
    if (newName.trim().isEmpty) return;
    displayName = newName.trim();
    notifyListeners();
  }

  PlannerGroup createGroup(String title, String description) {
    final group = PlannerGroup(
      id: _id('group'),
      title: title.trim(),
      description: description.trim(),
      members: [TeamMember(id: selfId, name: '나')],
    );
    groups.add(group);
    activeGroupId = group.id;
    notifyListeners();
    return group;
  }

  void addMember(PlannerGroup group, String name, int preferredStart) {
    group.members.add(TeamMember(
      id: _id('member'),
      name: name.trim(),
      preferredStart: preferredStart,
      preferredEnd: (preferredStart + 600).clamp(1080, 1380).toInt(),
    ));
    notifyListeners();
  }

  void addSchedule({
    required String title,
    required DateTime date,
    required int startMinute,
    required int endMinute,
    required bool isFixed,
    String ownerId = selfId,
    String? groupId,
  }) {
    schedules.add(ScheduleItem(
      id: _id('schedule'),
      ownerId: ownerId,
      title: title.trim(),
      date: justDate(date),
      startMinute: startMinute,
      endMinute: endMinute,
      isFixed: isFixed,
      groupId: groupId,
    ));
    notifyListeners();
  }

  void deleteSchedule(ScheduleItem entry) {
    schedules.removeWhere((item) => item.id == entry.id);
    notifyListeners();
  }

  List<ScheduleItem> ownSchedulesOn(DateTime date) {
    return schedules.where((item) =>
        item.ownerId == selfId && sameDate(item.date, date)).toList()
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
  }

  List<GroupMeeting> myMeetingsOn(DateTime date) {
    final result = <GroupMeeting>[];
    for (final group in groups) {
      if (!group.members.any((m) => m.id == selfId)) continue;
      result.addAll(group.meetings.where((m) => sameDate(m.date, date)));
    }
    return result..sort((a, b) => a.startMinute.compareTo(b.startMinute));
  }

  List<ScheduleItem> schedulesForMember(
    PlannerGroup group,
    TeamMember member,
    DateTime date,
  ) {
    final result = schedules.where((item) =>
        item.ownerId == member.id &&
        sameDate(item.date, date) &&
        (member.id == selfId || item.groupId == group.id)).toList();

    // Confirmed meetings are fixed commitments for everyone in that group.
    for (final team in groups) {
      if (!team.members.any((m) => m.id == member.id)) continue;
      for (final meeting in team.meetings) {
        if (!sameDate(meeting.date, date)) continue;
        result.add(ScheduleItem(
          id: 'meeting_${team.id}_${meeting.id}',
          ownerId: member.id,
          title: '${team.title}: ${meeting.title}',
          date: meeting.date,
          startMinute: meeting.startMinute,
          endMinute: meeting.endMinute,
          isFixed: true,
          groupId: team.id,
        ));
      }
    }
    return result..sort((a, b) => a.startMinute.compareTo(b.startMinute));
  }

  List<GroupMeeting> allUpcomingMeetings() {
    final items = <GroupMeeting>[];
    final now = DateTime.now();
    for (final group in groups) {
      for (final meeting in group.meetings) {
        final eventTime = meeting.date.add(Duration(minutes: meeting.startMinute));
        if (!eventTime.isBefore(now)) items.add(meeting);
      }
    }
    items.sort((a, b) =>
        a.date.add(Duration(minutes: a.startMinute)).compareTo(
            b.date.add(Duration(minutes: b.startMinute))));
    return items;
  }

  String groupNameForMeeting(GroupMeeting meeting) {
    for (final group in groups) {
      if (group.meetings.any((item) => item.id == meeting.id)) return group.title;
    }
    return '그룹';
  }

  /// Local, deterministic demo recommender. This is not a live AI API.
  /// Fixed schedules are hard constraints, flexible schedules are soft costs.
  List<TimeSuggestion> recommend(
    PlannerGroup group, {
    required int durationMinutes,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final now = DateTime.now();
    final startDay = justDate(startDate);
    final lastDay = justDate(endDate);
    final suggestions = <TimeSuggestion>[];
    var dayOffset = 0;
    for (DateTime date = startDay; !date.isAfter(lastDay); date = date.add(const Duration(days: 1))) {
      for (var start = 540; start + durationMinutes <= 1320; start += 30) {
        final end = start + durationMinutes;
        if (date.add(Duration(minutes: start)).isBefore(
            now.add(const Duration(minutes: 15)))) continue;

        var hasFixedConflict = false;
        var flexibleConflicts = 0;
        var outsidePreferences = 0;
        for (final member in group.members) {
          final memberItems = schedulesForMember(group, member, date);
          for (final item in memberItems) {
            if (!intervalsOverlap(start, end, item.startMinute, item.endMinute)) {
              continue;
            }
            if (item.isFixed) {
              hasFixedConflict = true;
            } else {
              flexibleConflicts++;
            }
          }
          if (start < member.preferredStart || end > member.preferredEnd) {
            outsidePreferences++;
          }
        }
        if (hasFixedConflict) continue;
        final score = (100 - flexibleConflicts * 18 -
                outsidePreferences * 7 - dayOffset * 2)
            .clamp(0, 100)
            .toInt();
        suggestions.add(TimeSuggestion(
          date: date,
          startMinute: start,
          endMinute: end,
          score: score,
          flexibleConflicts: flexibleConflicts,
          outsidePreferences: outsidePreferences,
        ));
      }
      dayOffset++;
    }
    suggestions.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byDate = a.date.compareTo(b.date);
      if (byDate != 0) return byDate;
      return a.startMinute.compareTo(b.startMinute);
    });

    // Avoid listing almost identical suggestions on the same afternoon.
    final chosen = <TimeSuggestion>[];
    for (final option in suggestions) {
      final verySimilar = chosen.any((other) =>
          sameDate(other.date, option.date) &&
          (other.startMinute - option.startMinute).abs() < 90);
      final sameDayCount = chosen.where((other) =>
          sameDate(other.date, option.date)).length;
      if (!verySimilar && sameDayCount < 2) chosen.add(option);
      if (chosen.length == 6) break;
    }
    return chosen;
  }

  void confirmMeeting(
    PlannerGroup group,
    String title,
    TimeSuggestion suggestion,
  ) {
    group.meetings.add(GroupMeeting(
      id: _id('meeting'),
      title: title.trim(),
      date: suggestion.date,
      startMinute: suggestion.startMinute,
      endMinute: suggestion.endMinute,
    ));
    notifyListeners();
  }

  void deleteMeeting(PlannerGroup group, GroupMeeting meeting) {
    group.meetings.removeWhere((item) => item.id == meeting.id);
    notifyListeners();
  }

  void _seedExample() {
    final first = PlannerGroup(
      id: _id('group'),
      title: '캡스톤 프로젝트 6조',
      description: '프로젝트 회의 · 개발 일정 조율',
      members: [
        TeamMember(id: selfId, name: '나', preferredStart: 600, preferredEnd: 1260),
        TeamMember(id: 'taewoo', name: '태우', preferredStart: 780, preferredEnd: 1260),
        TeamMember(id: 'kyungseo', name: '경서', preferredStart: 600, preferredEnd: 1140),
        TeamMember(id: 'sunghoon', name: '성훈', preferredStart: 720, preferredEnd: 1260),
      ],
    );
    final second = PlannerGroup(
      id: _id('group'),
      title: '알고리즘 스터디',
      description: '주간 문제 풀이 및 코드 리뷰',
      members: [
        TeamMember(id: selfId, name: '나', preferredStart: 600, preferredEnd: 1260),
        TeamMember(id: 'minji', name: '민지', preferredStart: 540, preferredEnd: 1080),
        TeamMember(id: 'junho', name: '준호', preferredStart: 780, preferredEnd: 1320),
      ],
    );
    groups.addAll([first, second]);
    activeGroupId = first.id;
    final d = today;
    void item(String owner, String title, int offset, int start, int end,
        bool fixed, {String? groupId}) {
      schedules.add(ScheduleItem(
        id: _id('schedule'), ownerId: owner, title: title,
        date: d.add(Duration(days: offset)),
        startMinute: start, endMinute: end,
        isFixed: fixed, groupId: groupId,
      ));
    }

    item(selfId, '전공 수업', 0, 600, 720, true);
    item(selfId, '운동', 0, 1140, 1200, false);
    item(selfId, '아르바이트', 1, 1080, 1260, true);
    item(selfId, '과제 정리', 2, 900, 1020, false);
    item(selfId, '전공 수업', 3, 600, 780, true);
    item(selfId, '개인 약속', 4, 1080, 1200, true);
    item('taewoo', '실험실 일정', 0, 780, 960, true, groupId: first.id);
    item('taewoo', '자료 조사', 1, 840, 960, false, groupId: first.id);
    item('taewoo', '수업', 2, 600, 720, true, groupId: first.id);
    item('kyungseo', '전공 수업', 0, 840, 960, true, groupId: first.id);
    item('kyungseo', '과제', 1, 900, 1020, false, groupId: first.id);
    item('kyungseo', '아르바이트', 3, 1020, 1200, true, groupId: first.id);
    item('sunghoon', '동아리 모임', 0, 1020, 1140, false, groupId: first.id);
    item('sunghoon', '수업', 1, 780, 900, true, groupId: first.id);
    item('sunghoon', '개인 약속', 2, 1080, 1200, true, groupId: first.id);
    item('minji', '수업', 0, 600, 840, true, groupId: second.id);
    item('minji', '카페 약속', 1, 960, 1080, false, groupId: second.id);
    item('junho', '알바', 1, 1080, 1260, true, groupId: second.id);
    item('junho', '개인 공부', 2, 900, 1020, false, groupId: second.id);
  }
}
