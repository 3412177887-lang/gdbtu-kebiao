import 'dart:convert';

class BellPeriod {
  final int period;
  final String label;
  final String section;
  final String start; // HH:mm
  final String end; // HH:mm

  const BellPeriod({
    required this.period,
    required this.label,
    required this.section,
    required this.start,
    required this.end,
  });

  int get startMinutes => _toMinutes(start);
  int get endMinutes => _toMinutes(end);

  static int _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return 0;
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
  }

  factory BellPeriod.fromJson(Map<String, dynamic> json) {
    return BellPeriod(
      period: (json['period'] as num).toInt(),
      label: json['label'] as String? ?? '第${json['period']}节',
      section: json['section'] as String? ?? '',
      start: json['start'] as String? ?? '08:00',
      end: json['end'] as String? ?? '08:45',
    );
  }

  Map<String, dynamic> toJson() => {
        'period': period,
        'label': label,
        'section': section,
        'start': start,
        'end': end,
      };
}

class SchoolUrls {
  final String entryUrl;
  final String casLoginMarker;
  final String pcOriginPrefix;
  final String pcCasLoginUrl;
  final String pcHomeMarker;
  final String pcTimetableUrl;
  final String pcTimetableMarker;
  final List<String> allowedScriptHosts;
  final String parserScriptUrl;

  const SchoolUrls({
    required this.entryUrl,
    required this.casLoginMarker,
    required this.pcOriginPrefix,
    required this.pcCasLoginUrl,
    required this.pcHomeMarker,
    required this.pcTimetableUrl,
    required this.pcTimetableMarker,
    required this.allowedScriptHosts,
    required this.parserScriptUrl,
  });

  factory SchoolUrls.fromJson(Map<String, dynamic> json) {
    return SchoolUrls(
      entryUrl: json['entryUrl'] as String? ?? 'https://vpn.gdbtu.edu.cn/',
      casLoginMarker: json['casLoginMarker'] as String? ?? '/cas/login',
      pcOriginPrefix: json['pcOriginPrefix'] as String? ?? '',
      pcCasLoginUrl: json['pcCasLoginUrl'] as String? ?? '',
      pcHomeMarker: json['pcHomeMarker'] as String? ?? '/frame/homes.action',
      pcTimetableUrl: json['pcTimetableUrl'] as String? ?? '',
      pcTimetableMarker: json['pcTimetableMarker'] as String? ?? 'xkjg.wdkb.jsp',
      allowedScriptHosts: (json['allowedScriptHosts'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['vpn.gdbtu.edu.cn', 'gsjwc.gdbtu.edu.cn', 'gsjw.gdbtu.edu.cn'],
      parserScriptUrl: json['parserScriptUrl'] as String? ??
          'https://arousx.fun/kebiao/parser.js',
    );
  }

  Map<String, dynamic> toJson() => {
        'entryUrl': entryUrl,
        'casLoginMarker': casLoginMarker,
        'pcOriginPrefix': pcOriginPrefix,
        'pcCasLoginUrl': pcCasLoginUrl,
        'pcHomeMarker': pcHomeMarker,
        'pcTimetableUrl': pcTimetableUrl,
        'pcTimetableMarker': pcTimetableMarker,
        'allowedScriptHosts': allowedScriptHosts,
        'parserScriptUrl': parserScriptUrl,
      };
}

class SemesterFallback {
  final String name;
  final String startMonday; // YYYY-MM-DD
  final int totalWeeks;

  const SemesterFallback({
    required this.name,
    required this.startMonday,
    required this.totalWeeks,
  });

  factory SemesterFallback.fromJson(Map<String, dynamic> json) {
    return SemesterFallback(
      name: json['name'] as String? ?? '2026-2027学年第一学期',
      startMonday: json['startMonday'] as String? ?? '2026-08-31',
      totalWeeks: (json['totalWeeks'] as num?)?.toInt() ?? 20,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'startMonday': startMonday,
        'totalWeeks': totalWeeks,
      };
}

class AppRemoteConfig {
  final int schemaVersion;
  final String configVersion;
  final String schoolId;
  final String schoolName;
  final String shortName;
  final SchoolUrls urls;
  final SemesterFallback semesterFallback;
  final List<BellPeriod> bellSchedule;

  const AppRemoteConfig({
    required this.schemaVersion,
    required this.configVersion,
    required this.schoolId,
    required this.schoolName,
    required this.shortName,
    required this.urls,
    required this.semesterFallback,
    required this.bellSchedule,
  });

  BellPeriod? periodOf(int periodNumber) {
    for (final b in bellSchedule) {
      if (b.period == periodNumber) return b;
    }
    return null;
  }

  String timeRangeLabel(int startPeriod, int endPeriod) {
    final s = periodOf(startPeriod)?.start ?? '08:00';
    final e = periodOf(endPeriod)?.end ?? '09:40';
    return '$s - $e';
  }

  factory AppRemoteConfig.fromJson(Map<String, dynamic> json) {
    final school = (json['school'] as Map<String, dynamic>?) ?? const {};
    return AppRemoteConfig(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      configVersion: json['configVersion'] as String? ?? 'bundled',
      schoolId: school['id'] as String? ?? 'gdbtu',
      schoolName: school['name'] as String? ?? '广东工商职业技术大学',
      shortName: school['shortName'] as String? ?? 'GClass 课刻',
      urls: SchoolUrls.fromJson(
        (json['urls'] as Map<String, dynamic>?) ?? const {},
      ),
      semesterFallback: SemesterFallback.fromJson(
        (json['semesterFallback'] as Map<String, dynamic>?) ?? const {},
      ),
      bellSchedule: ((json['bellSchedule'] as List<dynamic>?) ?? const [])
          .map((e) => BellPeriod.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'configVersion': configVersion,
        'school': {
          'id': schoolId,
          'name': schoolName,
          'shortName': shortName,
        },
        'urls': urls.toJson(),
        'semesterFallback': semesterFallback.toJson(),
        'bellSchedule': bellSchedule.map((e) => e.toJson()).toList(),
      };

  String toRawJson() => jsonEncode(toJson());
}
