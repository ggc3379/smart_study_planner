import 'package:flutter/material.dart';

DateTime justDate(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime startOfWeek(DateTime date) {
  final d = justDate(date);
  return d.subtract(Duration(days: d.weekday - 1));
}

DateTime endOfWeek(DateTime date) => startOfWeek(date).add(const Duration(days: 6));

String formatDateRange(DateTime start, DateTime end) =>
    '${start.month}/${start.day} ~ ${end.month}/${end.day}';

bool sameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String twoDigits(int value) => value.toString().padLeft(2, '0');

String formatDate(DateTime date, {bool weekday = false}) {
  const days = ['월', '화', '수', '목', '금', '토', '일'];
  final result = '${date.month}월 ${date.day}일';
  return weekday ? '$result (${days[date.weekday - 1]})' : result;
}

String formatTime(int minutes) =>
    '${twoDigits(minutes ~/ 60)}:${twoDigits(minutes % 60)}';

String formatTimeRange(int start, int end) =>
    '${formatTime(start)} - ${formatTime(end)}';

bool intervalsOverlap(int aStart, int aEnd, int bStart, int bEnd) =>
    aStart < bEnd && bStart < aEnd;

class ScheduleItem {
  ScheduleItem({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.date,
    required this.startMinute,
    required this.endMinute,
    required this.isFixed,
    this.groupId,
  });

  final String id;
  final String ownerId;
  final String title;
  final DateTime date;
  final int startMinute;
  final int endMinute;
  final bool isFixed;
  final String? groupId;
}

class TeamMember {
  TeamMember({
    required this.id,
    required this.name,
    this.preferredStart = 600,
    this.preferredEnd = 1260,
  });

  final String id;
  final String name;
  final int preferredStart;
  final int preferredEnd;
}

class GroupMeeting {
  GroupMeeting({
    required this.id,
    required this.title,
    required this.date,
    required this.startMinute,
    required this.endMinute,
  });

  final String id;
  final String title;
  final DateTime date;
  final int startMinute;
  final int endMinute;
}

class PlannerGroup {
  PlannerGroup({
    required this.id,
    required this.title,
    required this.description,
    required this.members,
  });

  final String id;
  final String title;
  final String description;
  final List<TeamMember> members;
  final List<GroupMeeting> meetings = [];
}

class TimeSuggestion {
  TimeSuggestion({
    required this.date,
    required this.startMinute,
    required this.endMinute,
    required this.score,
    required this.flexibleConflicts,
    required this.outsidePreferences,
  });

  final DateTime date;
  final int startMinute;
  final int endMinute;
  final int score;
  final int flexibleConflicts;
  final int outsidePreferences;

  String get explanation {
    final parts = <String>['모든 멤버의 고정 일정과 충돌하지 않음'];
    if (flexibleConflicts > 0) {
      parts.add('조정이 필요한 비고정 일정 $flexibleConflicts건');
    } else {
      parts.add('비고정 일정 충돌 없음');
    }
    if (outsidePreferences > 0) {
      parts.add('선호 시간대 밖인 멤버 $outsidePreferences명');
    }
    return parts.join(' · ');
  }
}

const appPrimary = Color(0xFF4F46E5);
const appInk = Color(0xFF1C2541);
const appBg = Color(0xFFF6F7FC);
const fixedColor = Color(0xFFEF6B66);
const flexibleColor = Color(0xFF12A68A);
const meetingColor = Color(0xFF4F46E5);
