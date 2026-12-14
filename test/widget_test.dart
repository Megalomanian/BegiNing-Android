import 'dart:convert';
import 'dart:io';

import 'package:begining_app/core/config.dart';
import 'package:begining_app/core/theme.dart';
import 'package:begining_app/models/portal_models.dart';
import 'package:begining_app/screens/home_shell.dart';
import 'package:begining_app/screens/login_screen.dart';
import 'package:begining_app/services/api_client.dart';
import 'package:begining_app/services/study_abroad.dart';
import 'package:begining_app/services/token_store.dart';
import 'package:begining_app/state/portal_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

const String _kTinyPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

class FakePortalStorage extends PortalStorage {
  String? auth;
  String serverUrl = 'http://127.0.0.1:18580';
  String lang = 'zh';
  String themePref = 'system';
  String lastSid = '';
  Map<String, Object?>? cachedDash;
  final Map<String, String> electiveTracks = <String, String>{};
  final Map<String, int> electiveMemos = <String, int>{};

  @override
  Future<String?> readPortalAuth() async => auth;

  @override
  Future<void> writePortalAuth(String value) async {
    auth = value;
  }

  @override
  Future<void> deletePortalAuth() async {
    auth = null;
  }

  @override
  Future<String> readServerUrl() async => serverUrl;

  @override
  Future<void> writeServerUrl(String url) async {
    serverUrl = AppConfig.normalizeServerUrl(url);
  }

  @override
  Future<String> readLang() async => lang;

  @override
  Future<void> writeLang(String value) async {
    lang = value;
  }

  @override
  Future<String> readThemePref() async => themePref;

  @override
  Future<void> writeThemePref(String pref) async {
    themePref = pref;
  }

  @override
  Future<String> readLastStudentId() async => lastSid;

  @override
  Future<void> writeLastStudentId(String sid) async {
    lastSid = sid;
  }

  @override
  Future<Map<String, Object?>?> readCachedDashboard() async => cachedDash;

  @override
  Future<void> writeCachedDashboard(Map<String, Object?> dash) async {
    cachedDash = Map<String, Object?>.from(dash);
  }

  @override
  Future<void> clearCachedDashboard() async {
    cachedDash = null;
  }

  @override
  Future<String> readElectiveTrack(String sid) async =>
      electiveTracks[sid] ?? '';

  @override
  Future<void> writeElectiveTrack(String sid, String track) async {
    electiveTracks[sid] = track;
  }

  @override
  Future<int> readElectiveMemo(String sid) async => electiveMemos[sid] ?? 0;

  @override
  Future<void> writeElectiveMemo(String sid, int memo) async {
    electiveMemos[sid] = memo;
  }

  final Set<String> seenPromos = <String>{};
  String ignoredUpdateVersion = '';

  @override
  Future<bool> hasSeenPromo(String promoId) async =>
      seenPromos.contains(promoId);

  @override
  Future<void> markPromoSeen(String promoId) async {
    seenPromos.add(promoId);
  }

  @override
  Future<String> readIgnoredUpdateVersion() async => ignoredUpdateVersion;

  @override
  Future<void> writeIgnoredUpdateVersion(String versionKey) async {
    ignoredUpdateVersion = versionKey;
  }
}

Map<String, Object?> _buildSampleDashboardPayload({bool includeBa24 = false}) {
  final todayWeekday = DateTime.now().weekday;
  final map = <String, Object?>{
    'portal_token': 'tok_demo_123',
    'session': <String, Object?>{
      'student_id': includeBa24 ? '12024241999' : '12024241001',
      'student_name': includeBa24 ? '李商管' : '林宁夏',
      'upstream_alive': true,
      'active_devices': 2,
      'last_sync_at': 1765180800.0,
    },
    'profile': <String, Object?>{
      'student_id': includeBa24 ? '12024241999' : '12024241001',
      'name': includeBa24 ? '李商管' : '林宁夏',
      'college': includeBa24 ? '经济管理学院' : '信息工程学院',
      'major': includeBa24 ? '工商管理' : '计算机科学与技术',
      'direction': '',
      'admin_class': includeBa24 ? '24工商管理1班' : '24计科1班',
      'campus': '贺兰山校区',
      'grade_year': '2024',
      'education_level': '本科',
    },
    'semesters': <Map<String, Object?>>[
      <String, Object?>{
        'id': '2025-2026-2',
        'label': '2025-2026-2',
        'label_en': '2025-2026 Spring',
      },
      <String, Object?>{
        'id': '2025-2026-1',
        'label': '2025-2026-1',
        'label_en': '2025-2026 Fall',
      },
    ],
    'current_semester_id': '2025-2026-2',
    'timetable': <String, Object?>{
      'semester_id': '2025-2026-2',
      'week1_monday': '2026-02-23',
      'current_week': 14,
      'total_weeks': 18,
      'courses': <Map<String, Object?>>[
        <String, Object?>{
          'course_name': '操作系统原理',
          'course_code': '08090101',
          'teacher': '王明教授',
          'room': '未来教室302',
          'day': todayWeekday,
          'periods': <int>[1, 2],
          'start_period': 1,
          'end_period': 2,
          'time_range': '08:00-09:40',
          'weeks': <int>[1, 2, 13, 14, 15, 16],
          'weeks_text': '1-16周',
        },
        <String, Object?>{
          'course_name': '计算机网络',
          'course_code': '08090102',
          'teacher': '陈芳副教授',
          'room': '文荟楼412',
          'day': (todayWeekday % 7) + 1,
          'periods': <int>[3, 4],
          'start_period': 3,
          'end_period': 4,
          'time_range': '10:00-11:40',
          'weeks': <int>[14, 15],
          'weeks_text': '1-16周',
        },
      ],
    },
    'exams': <String, Object?>{
      'items': <Map<String, Object?>>[
        <String, Object?>{
          'course_code': '08090101',
          'course_name': '操作系统原理',
          'exam_type': '期末考试',
          'date': '2026-06-28',
          'time': '09:00-11:00',
          'room': '文萃楼A205',
          'seat': '28',
          'status': '正常',
          'days_left': 12,
          'upcoming': true,
        },
      ],
      'external_registrations': <Map<String, Object?>>[
        <String, Object?>{
          'subject': '全国大学英语六级考试 (CET-6)',
          'fee': '已缴费',
          'signup_time': '2026-03-18',
          'exam_time': '2026-06-13 15:00',
          'room': '贺兰山校区文荟楼',
        },
      ],
      'cet_scores': <Map<String, Object?>>[
        <String, Object?>{
          'subject': '大学英语四级 (CET-4)',
          'score': '568',
          'level': '通过',
          'semester': '2024-2025-1',
        },
      ],
    },
    'grades': <String, Object?>{
      'summary': <String, Object?>{
        'total_courses': 3,
        'passed_courses': 3,
        'total_credits': 10.0,
        'weighted_gpa': 3.86,
        'calculated_gpa': 3.86,
        'weighted_avg': 89.40,
        'arithmetic_avg': 88.67,
      },
      'semester_trend': <Map<String, Object?>>[
        <String, Object?>{
          'semester': '2024-2025-1',
          'courses': 6,
          'credits': 18.0,
          'gpa': 3.72,
          'avg_score': 87.5,
        },
        <String, Object?>{
          'semester': '2024-2025-2',
          'courses': 7,
          'credits': 21.0,
          'gpa': 3.94,
          'avg_score': 90.8,
        },
      ],
      'cet_scores': <Map<String, Object?>>[
        <String, Object?>{
          'subject': '大学英语四级 (CET-4)',
          'score': '568',
          'level': '通过',
          'semester': '2024-2025-1',
        },
      ],
      'items': <Map<String, Object?>>[
        <String, Object?>{
          'grade_id': 'g_101',
          'semester': '2024-2025-2',
          'course_code': '08090011',
          'course_seq': '0809001101',
          'course_name': '数据结构与算法',
          'category': '学科基础必修课',
          'credits': 4.0,
          'score': '94',
          'numeric_score': 94.0,
          'gpa': 4.4,
          'passed': true,
        },
        <String, Object?>{
          'grade_id': 'g_102',
          'semester': '2024-2025-1',
          'course_code': '02100010',
          'course_seq': '0210001001',
          'course_name': '高等数学A(一)',
          'category': '通识教育必修课',
          'credits': 4.0,
          'score': '88',
          'numeric_score': 88.0,
          'gpa': 3.8,
          'passed': true,
        },
        <String, Object?>{
          'grade_id': 'g_103',
          'semester': '2024-2025-2',
          'course_code': '88200012',
          'course_seq': '8820001201',
          'course_name': '丝绸之路历史与文化',
          'category': '通识教育选修课',
          'credits': 2.0,
          'score': '84',
          'numeric_score': 84.0,
          'gpa': 3.4,
          'passed': true,
        },
      ],
    },
    'ranking': <String, Object?>{
      'available': true,
      'reason': '',
      'cohort': <String, Object?>{
        'label_zh': '2024级 · 计算机科学与技术',
        'label_en': '2024 · Computer Science',
      },
      'my_metrics': <String, Object?>{
        'core_weighted_avg': 91.0,
        'baoyan_score_92': 83.72,
        'core_gpa': 4.10,
        'core_credits': 8.0,
        'core_courses_count': 2,
        'excluded_electives': <Map<String, Object?>>[
          <String, Object?>{
            'course_name': '丝绸之路历史与文化',
            'category': '通识教育选修课',
            'credits': 2.0,
            'score': '84',
            'semester': '2024-2025-2',
          },
        ],
        'eligibility': <String, Object?>{
          'gpa_28_ok': true,
          'no_failed_compulsory': true,
          'failed_compulsory_count': 0,
          'cet4_score': 568.0,
          'cet4_425_ok': true,
          'cet6_score': null,
        },
      },
      'rank': <String, Object?>{
        'position': 4,
        'recorded_total': 68,
        'official_total': 120,
        'percentile_top': 5.88,
        'official_percentile_top': 3.33,
        'in_top_30_pct': true,
      },
    },
    'elective_audit': <String, Object?>{
      'detected_track': 'stem',
      'earned_total_credits': 4.0,
      'natural_credits': 0.0,
      'humanities_credits': 2.0,
      'arts_credits': 2.0,
      'earned_courses': <Map<String, Object?>>[
        <String, Object?>{
          'course_code': '8820001201',
          'base_code': '88200012',
          'course_seq': '8820001201',
          'course_name': '丝绸之路历史与文化',
          'semester': '2024-2025-2',
          'credits': 2.0,
          'score': '84',
          'passed': true,
          'module': 'humanities',
        },
        <String, Object?>{
          'course_code': '8830004501',
          'base_code': '88300045',
          'course_seq': '8830004501',
          'course_name': '西方古典音乐鉴赏',
          'semester': '2025-2026-1',
          'credits': 2.0,
          'score': '91',
          'passed': true,
          'module': 'arts',
        },
      ],
      'failed_courses': <Object?>[],
      'duplicate_courses': <Object?>[],
      'in_progress_courses': <Object?>[],
    },
    'elective_catalog': <Map<String, Object?>>[
      <String, Object?>{
        'course_seq': '8810002101',
        'base_code': '88100021',
        'course_name': '人工智能与未来社会',
        'category': 'natural',
        'teacher': '赵雷',
        'schedule': '周三 9-10节',
        'weeks': 16,
        'requirement': '全校本科生',
      },
      <String, Object?>{
        'course_seq': '8830004501',
        'base_code': '88300045',
        'course_name': '西方古典音乐鉴赏',
        'category': 'arts',
        'teacher': '孙悦',
        'schedule': '周四 9-10节',
        'weeks': 16,
        'requirement': '全校本科生',
      },
    ],
  };

  if (includeBa24) {
    map['ba24_audit'] = <String, Object?>{
      'eligible': true,
      'has_in_progress_sync': true,
      'major_elective': <String, Object?>{
        'target_credits': 18.0,
        'earned_credits': 15.0,
        'in_progress_credits': 2.0,
        'projected_credits': 17.0,
        'earned_shortfall': 3.0,
        'projected_shortfall': 1.0,
        'earned_missing_courses': 2,
        'projected_missing_courses': 1,
        'earned_met': false,
        'projected_met': false,
        'odd_credit_trap': true,
        'earned_courses': <Map<String, Object?>>[
          <String, Object?>{
            'course_code': '12020110',
            'course_seq': '1202011001',
            'course_name': '数字化商业模式创新',
            'semester': '2025-2026-1',
            'credits': 3.0,
            'score': '90',
            'note': '',
          },
        ],
        'in_progress_courses': <Map<String, Object?>>[
          <String, Object?>{
            'course_code': '12020125',
            'course_seq': '1202012501',
            'course_name': '品牌战略管理',
            'semester': '2025-2026-2',
            'credits': 2.0,
            'score': '在修',
            'note': '',
          },
        ],
        'failed_courses': <Object?>[],
        'duplicate_courses': <Object?>[],
      },
      'personalized': <String, Object?>{
        'target_credits': 6.0,
        'earned_credits': 4.0,
        'in_progress_credits': 2.0,
        'projected_credits': 6.0,
        'earned_shortfall': 2.0,
        'projected_shortfall': 0.0,
        'earned_missing_courses': 1,
        'projected_missing_courses': 0,
        'earned_met': false,
        'projected_met': true,
        'odd_credit_trap': false,
        'earned_courses': <Object?>[],
        'in_progress_courses': <Object?>[],
        'failed_courses': <Object?>[],
        'duplicate_courses': <Object?>[],
      },
      'practice_items': <Map<String, Object?>>[
        <String, Object?>{
          'name': '第二课堂素质拓展',
          'credits': 3.0,
          'recognized': true,
        },
        <String, Object?>{
          'name': '创新创业实践学分',
          'credits': 3.0,
          'recognized': false,
        },
      ],
      'excluded_items': <Map<String, Object?>>[
        <String, Object?>{
          'course_code': '9500001',
          'course_seq': '950000101',
          'course_name': '普通话水平训练',
          'semester': '2024-2025-1',
          'credits': 1.0,
          'score': '89',
          'note': '95* 剔除不计入专业选修',
        },
      ],
      'known_offerings': <Map<String, Object?>>[
        <String, Object?>{
          'module': 'major_elective',
          'course_name': '品牌战略管理',
          'credits': 2.0,
          'status': 'in_progress',
        },
        <String, Object?>{
          'module': 'major_elective',
          'course_name': '企业并购与重组',
          'credits': 2.0,
          'status': 'unselected',
        },
      ],
    };
  }

  return map;
}

http.Response _jsonResponse(Map<String, Object?> payload, {int status = 200}) {
  return http.Response(
    jsonEncode(payload),
    status,
    headers: const <String, String>{
      'content-type': 'application/json; charset=utf-8',
    },
  );
}

void main() {
  group('AppConfig URL Security Validation', () {
    test('accepts HTTPS and local dev loopback hosts only', () {
      expect(
        AppConfig.validateServerUrl('https://course.20051004.xyz'),
        isNull,
      );
      expect(AppConfig.validateServerUrl('http://10.0.2.2:18580'), isNull);
      expect(AppConfig.validateServerUrl('http://127.0.0.1:18580'), isNull);
      expect(AppConfig.validateServerUrl('http://localhost:18580'), isNull);

      expect(
        AppConfig.validateServerUrl('http://course.20051004.xyz'),
        isNotNull,
      );
      expect(
        AppConfig.validateServerUrl('http://192.168.1.50:18580'),
        isNotNull,
      );
      expect(AppConfig.validateServerUrl('ftp://example.com'), isNotNull);
      expect(AppConfig.validateServerUrl(''), isNotNull);
    });

    test(
      'resolveSafeExternalUri resolves relative/HTTPS and blocks unsafe URLs',
      () {
        expect(
          AppConfig.resolveSafeExternalUri(
            '/download/BegiNing-android.apk',
            'https://course.20051004.xyz',
          ).toString(),
          'https://course.20051004.xyz/download/BegiNing-android.apk',
        );
        expect(
          AppConfig.resolveSafeExternalUri(
            'https://github.com/Megalomanian/BegiNing-Android/releases/latest',
            'https://course.20051004.xyz',
          )?.scheme,
          'https',
        );
        expect(
          AppConfig.resolveSafeExternalUri(
            '//evil.example/fake.apk',
            'https://course.20051004.xyz',
          ),
          isNull,
        );
        expect(
          AppConfig.resolveSafeExternalUri(
            'javascript:alert(1)',
            'https://course.20051004.xyz',
          ),
          isNull,
        );
        expect(
          AppConfig.resolveSafeExternalUri(
            'http://course.20051004.xyz/download/BegiNing-android.apk',
            'https://course.20051004.xyz',
          ),
          isNull,
        );
      },
    );

    test('AppConfig version matches pubspec.yaml version', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(
        r'^version:\s*([^\s+#]+)\+(\d+)\s*$',
        multiLine: true,
      ).firstMatch(pubspec);
      expect(match, isNotNull);
      expect(match!.group(1), AppConfig.appVersion);
      expect(int.parse(match.group(2)!), AppConfig.appBuildNumber);
    });
  });

  group('AppUpdateInfo version comparison & force policy', () {
    test(
      'compares build numbers, semver fallback, and min_supported_build',
      () {
        final upd = AppUpdateInfo.fromJson(<String, Object?>{
          'latest_version': '1.2.0',
          'latest_build': 3,
          'min_supported_build': 2,
          'download_url': '/download/BegiNing-android.apk',
          'changelog_zh': '优化课表加载\n修复若干问题',
        });
        expect(upd.isValid, isTrue);
        expect(upd.displayVersion, 'v1.2.0');
        expect(
          upd.hasUpdateFor(currentBuild: 1, currentVersion: '1.0.0'),
          isTrue,
        );
        expect(
          upd.isForceRequiredFor(currentBuild: 1, currentVersion: '1.0.0'),
          isTrue,
        );
        expect(
          upd.hasUpdateFor(currentBuild: 2, currentVersion: '1.1.0'),
          isTrue,
        );
        expect(
          upd.isForceRequiredFor(currentBuild: 2, currentVersion: '1.1.0'),
          isFalse,
        );
        expect(
          upd.hasUpdateFor(currentBuild: 3, currentVersion: '1.2.0'),
          isFalse,
        );

        final semverOnly = AppUpdateInfo.fromJson(<String, Object?>{
          'version': 'v1.1.0',
          'apk_url': '/download/BegiNing-android.apk',
        });
        expect(
          semverOnly.hasUpdateFor(currentBuild: 1, currentVersion: '1.0.0'),
          isTrue,
        );
        expect(
          semverOnly.hasUpdateFor(currentBuild: 1, currentVersion: '1.1.0'),
          isFalse,
        );
      },
    );
  });

  group('StudyAbroadEngine', () {
    final sampleItems = <GradeItem>[
      const GradeItem(
        gradeId: '1',
        semester: '2024-2025-1',
        courseCode: '0210001001',
        courseSeq: '0210001001',
        courseName: '高等数学',
        category: '必修课',
        credits: 4.0,
        score: '92',
        numericScore: 92,
        gpa: 4.2,
        passed: true,
      ),
      const GradeItem(
        gradeId: '2',
        semester: '2024-2025-1',
        courseCode: '0210001001',
        courseSeq: '0210001001',
        courseName: '高等数学',
        category: '必修课',
        credits: 4.0,
        score: '70',
        numericScore: 70,
        gpa: 2.0,
        passed: true,
      ),
      const GradeItem(
        gradeId: '3',
        semester: '2024-2025-2',
        courseCode: '8820001001',
        courseSeq: '8820001001',
        courseName: '经典影视赏析',
        category: '通识教育选修课',
        credits: 2.0,
        score: '78',
        numericScore: 78,
        gpa: 2.8,
        passed: true,
      ),
    ];

    test(
      'deduplicates retakes and excludes general electives when toggled',
      () {
        final res = StudyAbroadEngine.compute(
          sampleItems,
          3.5,
          const StudyAbroadOptions(bestAttempt: true, excludeGeneral: true),
        );
        expect(res.count, 1);
        expect(res.totalCredits, 4.0);
        expect(res.weightedAvg, 92.0);
        expect(res.wes4, 4.0);
      },
    );

    test('generates UTF-8 BOM CSV with escaped values', () {
      final csv = StudyAbroadEngine.toCsv(sampleItems.take(1).toList());
      expect(csv.startsWith('\ufeffSemester,CourseCode,'), isTrue);
      expect(csv.contains('"高等数学"'), isTrue);
    });
  });

  group('PortalController & PortalApiClient end-to-end flows', () {
    test('manual CAPTCHA login + SSE /api/sync/stream populates dashboard', () async {
      final storage = FakePortalStorage();
      final dashPayload = _buildSampleDashboardPayload();
      final mockHttp = MockClient.streaming((request, bodyStream) async {
        await bodyStream.drain<void>();
        final path = request.url.path;
        if (path == '/api/auth/precheck') {
          return http.StreamedResponse(
            Stream<List<int>>.value(
              utf8.encode(
                jsonEncode(<String, Object?>{'can_fast_attach': false}),
              ),
            ),
            200,
            headers: const <String, String>{'content-type': 'application/json'},
          );
        }
        if (path == '/api/auth/captcha') {
          return http.StreamedResponse(
            Stream<List<int>>.value(
              utf8.encode(
                jsonEncode(<String, Object?>{
                  'ok': true,
                  'challenge_id': 'cid_test_01',
                  'image': 'data:image/png;base64,$_kTinyPngBase64',
                }),
              ),
            ),
            200,
            headers: const <String, String>{'content-type': 'application/json'},
          );
        }
        if (path == '/api/auth/login') {
          return http.StreamedResponse(
            Stream<List<int>>.value(
              utf8.encode(
                jsonEncode(<String, Object?>{
                  'ok': true,
                  'attached_shared': false,
                  'portal_token': 'tok_demo_123',
                  'student_id': '12024241001',
                  'student_name': '林宁夏',
                }),
              ),
            ),
            200,
            headers: const <String, String>{'content-type': 'application/json'},
          );
        }
        if (path == '/api/sync/stream') {
          final padding = ':${' ' * 1024}\n\n';
          final evt1 =
              'data: ${jsonEncode(<String, Object?>{'type': 'progress', 'running': true, 'percent': 48, 'zh': '正在同步课表与成绩…', 'en': 'Syncing grades…'})}\n\n';
          final evt2 =
              'data: ${jsonEncode(<String, Object?>{'type': 'done', 'running': false, 'percent': 100, 'zh': '同步完成', 'en': 'Done', 'dashboard': dashPayload})}\n\n';
          return http.StreamedResponse(
            Stream<List<int>>.fromIterable(<List<int>>[
              utf8.encode(padding),
              utf8.encode(evt1),
              utf8.encode(evt2),
            ]),
            200,
            headers: const <String, String>{
              'content-type': 'text/event-stream',
            },
          );
        }
        if (path == '/api/timetable/2025-2026-1') {
          return http.StreamedResponse(
            Stream<List<int>>.value(
              utf8.encode(
                jsonEncode(<String, Object?>{
                  'ok': true,
                  'timetable': <String, Object?>{
                    'semester_id': '2025-2026-1',
                    'week1_monday': '2025-09-01',
                    'current_week': 6,
                    'total_weeks': 18,
                    'courses': <Object?>[],
                  },
                }),
              ),
            ),
            200,
            headers: const <String, String>{'content-type': 'application/json'},
          );
        }
        if (path == '/api/grades/detail/g_101') {
          return http.StreamedResponse(
            Stream<List<int>>.value(
              utf8.encode(
                jsonEncode(<String, Object?>{
                  'ok': true,
                  'details': <Map<String, Object?>>[
                    <String, Object?>{
                      'kind': '平时成绩',
                      'mode': '百分制',
                      'score': '96',
                      'passed': '是',
                      'status': '有效',
                    },
                    <String, Object?>{
                      'kind': '期末成绩',
                      'mode': '百分制',
                      'score': '93',
                      'passed': '是',
                      'status': '有效',
                    },
                  ],
                }),
              ),
            ),
            200,
            headers: const <String, String>{'content-type': 'application/json'},
          );
        }
        return http.StreamedResponse(
          Stream<List<int>>.value(utf8.encode('{}')),
          404,
        );
      });

      final api = PortalApiClient(
        baseUrl: 'http://127.0.0.1:18580',
        httpClient: mockHttp,
      );
      final ctrl = PortalController(storage: storage, apiClient: api);
      await ctrl.init();
      expect(ctrl.bootState, AuthBootState.loggedOut);

      await ctrl.checkFastAttach('12024241001', ensureCaptchaFallback: true);
      expect(ctrl.fastAttachAvailable, isFalse);
      expect(ctrl.challengeId, 'cid_test_01');
      expect(ctrl.captchaBytes, isNotNull);

      await ctrl.signIn(
        studentId: '12024241001',
        password: 'demoPassword',
        captcha: 'abcd',
      );
      expect(ctrl.bootState, AuthBootState.authenticated);
      expect(ctrl.dashboard?.profile.name, '林宁夏');
      expect(storage.auth, 'tok_demo_123');

      await ctrl.selectSemester('2025-2026-1');
      expect(ctrl.selectedSemester, '2025-2026-1');
      expect(ctrl.selectedWeek, 6);

      final details = await ctrl.loadGradeDetail('g_101');
      expect(details.length, 2);
      expect(details.first.kind, '平时成绩');

      ctrl.dispose();
    });

    test('fast-attach login skips CAPTCHA and sync falls back to /api/sync on stream failure', () async {
      final storage = FakePortalStorage();
      final dashPayload = _buildSampleDashboardPayload();
      String? capturedChallenge;
      final mockHttp = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/auth/precheck') {
          return _jsonResponse(<String, Object?>{'can_fast_attach': true});
        }
        if (path == '/api/auth/login') {
          final body = jsonDecode(request.body) as Map<String, Object?>;
          capturedChallenge = body['challenge_id']?.toString();
          return _jsonResponse(<String, Object?>{
            'ok': true,
            'attached_shared': true,
            'portal_token': 'tok_shared_99',
            'student_id': '12024241001',
            'student_name': '林宁夏',
          });
        }
        if (path == '/api/dashboard') {
          return _jsonResponse(dashPayload);
        }
        if (path == '/api/sync/stream') {
          throw http.ClientException('SSE proxy dropped stream');
        }
        if (path == '/api/sync') {
          return _jsonResponse(dashPayload);
        }
        if (path == '/api/auth/logout') {
          return _jsonResponse(<String, Object?>{'ok': true});
        }
        return _jsonResponse(<String, Object?>{'ok': false}, status: 404);
      });

      final ctrl = PortalController(
        storage: storage,
        apiClient: PortalApiClient(
          baseUrl: 'http://127.0.0.1:18580',
          httpClient: mockHttp,
        ),
      );
      await ctrl.checkFastAttach('12024241001');
      expect(ctrl.fastAttachAvailable, isTrue);

      await ctrl.signIn(
        studentId: '12024241001',
        password: 'demoPassword',
        captcha: '',
      );
      expect(capturedChallenge, isEmpty);
      expect(ctrl.bootState, AuthBootState.authenticated);

      await ctrl.triggerSync(force: true);
      expect(ctrl.syncDoneBanner, isTrue);

      await ctrl.signOut();
      expect(ctrl.bootState, AuthBootState.loggedOut);
      expect(storage.auth, isNull);

      ctrl.dispose();
    });
  });

  group('Mobile 1-to-1 UI Widget Parity Tests', () {
    testWidgets(
      'LoginScreen renders branding, fast-attach banner, and manual switch',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final storage = FakePortalStorage();
        final mockHttp = MockClient((request) async {
          if (request.url.path == '/api/auth/precheck') {
            return _jsonResponse(<String, Object?>{'can_fast_attach': true});
          }
          if (request.url.path == '/api/auth/captcha') {
            return _jsonResponse(<String, Object?>{
              'ok': true,
              'challenge_id': 'cid_02',
              'image': 'data:image/png;base64,$_kTinyPngBase64',
            });
          }
          return _jsonResponse(<String, Object?>{'ok': true});
        });

        final ctrl = PortalController(
          storage: storage,
          apiClient: PortalApiClient(
            baseUrl: 'http://127.0.0.1:18580',
            httpClient: mockHttp,
          ),
        );
        await ctrl.checkFastAttach('12024241001');

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: ctrl,
            builder: (context, _) => MaterialApp(
              theme: BegiNingTheme.light(),
              home: LoginScreen(ctrl: ctrl),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('欢迎宁来'), findsOneWidget);
        expect(find.text('学号'), findsOneWidget);
        expect(find.text('教务密码'), findsOneWidget);
        expect(find.text('登录并进入看板'), findsOneWidget);
        expect(find.text('改用验证码'), findsOneWidget);

        await tester.tap(find.text('改用验证码'));
        await tester.pumpAndSettle();
        expect(ctrl.forceManualCaptcha, isTrue);

        ctrl.dispose();
      },
    );

    testWidgets(
      'HomeShell navigates all 4 standard tabs, 4 grade subtabs, breakdown sheet, and i18n/theme',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final dashPayload = _buildSampleDashboardPayload();
        final storage = FakePortalStorage()
          ..auth = 'tok_demo_123'
          ..cachedDash = dashPayload;
        final mockHttp = MockClient((request) async {
          if (request.url.path == '/api/dashboard') {
            return _jsonResponse(dashPayload);
          }
          if (request.url.path == '/api/grades/detail/g_101') {
            return _jsonResponse(<String, Object?>{
              'ok': true,
              'details': <Map<String, Object?>>[
                <String, Object?>{
                  'kind': '平时成绩',
                  'mode': '百分制',
                  'score': '96',
                  'passed': '是',
                  'status': '有效',
                },
                <String, Object?>{
                  'kind': '期末成绩',
                  'mode': '百分制',
                  'score': '93',
                  'passed': '是',
                  'status': '有效',
                },
              ],
            });
          }
          return _jsonResponse(<String, Object?>{'ok': true});
        });

        final ctrl = PortalController(
          storage: storage,
          apiClient: PortalApiClient(
            baseUrl: 'http://127.0.0.1:18580',
            httpClient: mockHttp,
          ),
        );
        await ctrl.init();
        expect(ctrl.isBA24Eligible, isFalse);

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: ctrl,
            builder: (context, _) => MaterialApp(
              theme: BegiNingTheme.light(),
              darkTheme: BegiNingTheme.dark(),
              themeMode: ctrl.themeMode,
              home: HomeShell(ctrl: ctrl),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Overview tab
        expect(find.textContaining('林宁夏'), findsWidgets);
        expect(find.text('3.86'), findsWidgets);
        expect(find.text('毕业选修'), findsNothing);

        // Switch to Timetable tab (index 1)
        ctrl.setTab(1);
        await tester.pumpAndSettle();
        expect(find.textContaining('操作系统原理'), findsWidgets);
        ctrl.setDayView(true);
        await tester.pumpAndSettle();
        expect(find.textContaining('08:00-09:40'), findsWidgets);

        // Switch to Exams tab (index 2)
        ctrl.setTab(2);
        await tester.pumpAndSettle();
        expect(find.textContaining('文萃楼A205'), findsWidgets);
        expect(find.textContaining('568'), findsWidgets);

        // Switch to Grades tab (index 3) - Official subtab
        ctrl.setTab(3);
        await tester.pumpAndSettle();
        expect(find.text('数据结构与算法'), findsOneWidget);

        // Open Grade breakdown bottom sheet
        await tester.ensureVisible(find.text('数据结构与算法'));
        await tester.tap(find.text('数据结构与算法'));
        await tester.pumpAndSettle();
        expect(find.text('平时成绩'), findsOneWidget);
        expect(find.text('期末成绩'), findsOneWidget);
        Navigator.of(tester.element(find.text('平时成绩'))).pop();
        await tester.pumpAndSettle();

        // Switch to Baoyan subtab
        ctrl.openGradesSubtab('baoyan');
        await tester.pumpAndSettle();
        expect(find.textContaining('83.72'), findsWidgets);

        // Switch to Abroad subtab
        ctrl.openGradesSubtab('abroad');
        await tester.pumpAndSettle();
        ctrl.toggleAbroadOption(excludeGeneral: true);
        await tester.pumpAndSettle();

        // Switch to Electives subtab + scroll back to top KPI grid + verify memoGap & memoDone
        ctrl.openGradesSubtab('electives');
        await ctrl.setElectiveMemo(6);
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).first, const Offset(0, 600));
        await tester.pumpAndSettle();
        expect(find.textContaining('距备忘 6 分差 2'), findsOneWidget);

        await ctrl.setElectiveMemo(4);
        await tester.pumpAndSettle();
        expect(find.textContaining('✓ 达备忘 4 分'), findsOneWidget);

        // Toggle dark theme and English language
        await ctrl.setThemePref('dark');
        await ctrl.toggleLang();
        await tester.pumpAndSettle();
        expect(ctrl.lang, 'en');
        expect(find.textContaining('✓ 4 cr met'), findsOneWidget);

        ctrl.dispose();
      },
    );

    testWidgets(
      'HomeShell unlocks 5th BA24 graduation audit tab for 2024 Business Admin students',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ba24Payload = _buildSampleDashboardPayload(includeBa24: true);
        final storage = FakePortalStorage()
          ..auth = 'tok_ba24'
          ..cachedDash = ba24Payload;
        final mockHttp = MockClient((request) async {
          return _jsonResponse(ba24Payload);
        });

        final ctrl = PortalController(
          storage: storage,
          apiClient: PortalApiClient(
            baseUrl: 'http://127.0.0.1:18580',
            httpClient: mockHttp,
          ),
        );
        await ctrl.init();
        expect(ctrl.isBA24Eligible, isTrue);

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: ctrl,
            builder: (context, _) => MaterialApp(
              theme: BegiNingTheme.light(),
              home: HomeShell(ctrl: ctrl),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('毕业选修'), findsOneWidget);
        await tester.tap(find.text('毕业选修'));
        await tester.pumpAndSettle();

        expect(find.textContaining('数字化商业模式创新'), findsWidgets);
        expect(find.textContaining('品牌战略管理'), findsWidgets);
        expect(find.textContaining('第二课堂素质拓展'), findsWidgets);

        ctrl.dispose();
      },
    );

    testWidgets(
      'HomeShell auto-displays backend-pushed promotion modal and records seen state',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final dashWithPromo = _buildSampleDashboardPayload();
        dashWithPromo['announcement'] = <String, Object?>{
          'enabled': true,
          'id': 'promo_ai_relay_01',
          'badge_zh': '校内生态上新',
          'title_zh': '宁大校内 AI 模型中转站开启公测',
          'body_zh': '支持使用欢迎宁来账号一键授权登录。',
          'cta_label_zh': '立即体验',
          'cta_url': 'https://course.20051004.xyz',
          'show_once': true,
        };

        final storage = FakePortalStorage()..auth = 'tok_promo';
        final mockHttp = MockClient((request) async {
          return _jsonResponse(dashWithPromo);
        });

        final ctrl = PortalController(
          storage: storage,
          apiClient: PortalApiClient(
            baseUrl: 'http://127.0.0.1:18580',
            httpClient: mockHttp,
          ),
        );
        await ctrl.init();
        expect(ctrl.pendingAutoAnnouncement?.id, 'promo_ai_relay_01');

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: ctrl,
            builder: (context, _) => MaterialApp(
              theme: BegiNingTheme.light(),
              home: HomeShell(ctrl: ctrl),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('宁大校内 AI 模型中转站开启公测'), findsOneWidget);
        expect(find.text('立即体验'), findsOneWidget);

        await tester.tap(find.text('我知道了'));
        await tester.pumpAndSettle();

        expect(storage.seenPromos.contains('promo_ai_relay_01'), isTrue);
        expect(ctrl.pendingAutoAnnouncement, isNull);

        ctrl.dispose();
      },
    );

    testWidgets(
      'HomeShell auto-displays update dialog, skips ignored version, and supports manual check',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final dashPayload = _buildSampleDashboardPayload();
        final updatePayload = <String, Object?>{
          'ok': true,
          'latest_version': '1.1.0',
          'latest_build': 2,
          'min_supported_build': 1,
          'download_url': '/download/BegiNing-android.apk',
          'changelog_zh': '1. 新增应用内版本检查\n2. 课表切换更流畅',
          'published_at': '2026-12-15',
        };

        final storage = FakePortalStorage()..auth = 'tok_upd';
        final mockHttp = MockClient((request) async {
          if (request.url.path == '/api/dashboard') {
            return _jsonResponse(dashPayload);
          }
          if (request.url.path == '/api/app/version') {
            return _jsonResponse(updatePayload);
          }
          return _jsonResponse(<String, Object?>{'ok': true});
        });

        final ctrl = PortalController(
          storage: storage,
          apiClient: PortalApiClient(
            baseUrl: 'http://127.0.0.1:18580',
            httpClient: mockHttp,
          ),
          appVersion: '1.0.0',
          appBuildNumber: 1,
        );
        await ctrl.init();

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: ctrl,
            builder: (context, _) => MaterialApp(
              theme: BegiNingTheme.light(),
              home: HomeShell(ctrl: ctrl),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(ctrl.pendingAutoUpdate?.versionKey, '1.1.0+2');

        expect(find.text('欢迎宁来 v1.1.0 已发布'), findsOneWidget);
        expect(find.text('前往下载更新 →'), findsOneWidget);
        expect(find.text('忽略此版本'), findsOneWidget);

        await tester.tap(find.text('忽略此版本'));
        await tester.pumpAndSettle();

        expect(storage.ignoredUpdateVersion, '1.1.0+2');
        expect(ctrl.pendingAutoUpdate, isNull);

        // Auto-check respects ignored version
        await ctrl.checkForUpdates(manual: false);
        expect(ctrl.pendingAutoUpdate, isNull);

        // AccountSheet still shows NEW badge and allows manual re-open
        await tester.tap(find.text('林宁夏'));
        await tester.pumpAndSettle();
        expect(find.text('应用更新'), findsOneWidget);
        expect(find.text('NEW'), findsOneWidget);

        await tester.ensureVisible(find.text('应用更新'));
        await tester.tap(find.text('应用更新'));
        await tester.pumpAndSettle();
        expect(find.text('欢迎宁来 v1.1.0 已发布'), findsOneWidget);

        await tester.tap(find.text('稍后再说'));
        await tester.pumpAndSettle();

        ctrl.dispose();
      },
    );

    testWidgets(
      'Forced update ignores skip preference and hides dismiss controls',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final dashPayload = _buildSampleDashboardPayload();
        dashPayload['app_update'] = <String, Object?>{
          'latest_version': '2.0.0',
          'latest_build': 5,
          'min_supported_build': 3,
          'download_url': '/download/BegiNing-android.apk',
          'changelog_zh': '教务接口升级，必须更新客户端。',
        };

        final storage = FakePortalStorage()
          ..auth = 'tok_force'
          ..ignoredUpdateVersion = '2.0.0+5';
        final mockHttp = MockClient((request) async {
          if (request.url.path == '/api/dashboard') {
            return _jsonResponse(dashPayload);
          }
          return _jsonResponse(<String, Object?>{}, status: 404);
        });

        final ctrl = PortalController(
          storage: storage,
          apiClient: PortalApiClient(
            baseUrl: 'http://127.0.0.1:18580',
            httpClient: mockHttp,
          ),
          appVersion: '1.0.0',
          appBuildNumber: 1,
        );
        await ctrl.init();
        expect(ctrl.pendingAutoUpdate?.versionKey, '2.0.0+5');

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: ctrl,
            builder: (context, _) => MaterialApp(
              theme: BegiNingTheme.light(),
              home: HomeShell(ctrl: ctrl),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('✦ 重要版本更新'), findsOneWidget);
        expect(find.text('欢迎宁来 v2.0.0 已发布'), findsOneWidget);
        expect(find.text('前往下载更新 →'), findsOneWidget);
        expect(find.text('稍后再说'), findsNothing);
        expect(find.text('忽略此版本'), findsNothing);

        ctrl.dispose();
      },
    );

    testWidgets(
      'AccountSheet manual check handles 404 gracefully with direct download shortcut',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final dashPayload = _buildSampleDashboardPayload();
        final storage = FakePortalStorage()..auth = 'tok_404';
        final mockHttp = MockClient((request) async {
          if (request.url.path == '/api/dashboard') {
            return _jsonResponse(dashPayload);
          }
          return _jsonResponse(<String, Object?>{}, status: 404);
        });

        final ctrl = PortalController(
          storage: storage,
          apiClient: PortalApiClient(
            baseUrl: 'http://127.0.0.1:18580',
            httpClient: mockHttp,
          ),
          appVersion: '1.0.0',
          appBuildNumber: 1,
        );
        await ctrl.init();

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: ctrl,
            builder: (context, _) => MaterialApp(
              theme: BegiNingTheme.light(),
              home: HomeShell(ctrl: ctrl),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('林宁夏'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('应用更新'));
        await tester.tap(find.text('应用更新'));
        await tester.pumpAndSettle();

        expect(find.text('前往下载页'), findsOneWidget);

        ctrl.dispose();
      },
    );

    testWidgets(
      'Academic warning critical card & bottom sheet render cleanly at 390x844',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final dashPayload = _buildSampleDashboardPayload();
        dashPayload['academic_warning'] = <String, Object?>{
          'status': 'critical',
          'has_alert': true,
          'redline_count': 2,
          'todo_count': 2,
          'graded_course_count': 8,
          'alerts': <Object?>[
            <String, Object?>{
              'code': 'year_demotion_1_2',
              'severity': 'critical',
              'category': 'redline',
              'title_zh': '2025-2026 学年触及降级试读红线（未过 50.0%）',
              'title_en': '2025-2026 Probation Redline',
              'summary_zh': '该学年已出分 24.0 学分中未获 12.0 学分。',
              'summary_en': '12.0 of 24.0 credits unpassed.',
              'rule_ref_zh': '依据《宁夏大学本科生学籍管理规定》（宁大校发〔2025〕20号）第四十一条',
              'rule_ref_en': 'Ref: NXU 2025 No. 20 Art. 41',
            },
          ],
          'yearly_risks': <Object?>[
            <String, Object?>{
              'school_year': '2025-2026',
              'attempted_credits': 24.0,
              'earned_credits': 12.0,
              'failed_credits': 12.0,
              'failed_ratio': 0.5,
              'failed_percent': 50.0,
              'earned_percent': 50.0,
              'failed_course_count': 3,
              'total_course_count': 6,
              'level': 'demotion_1_2',
              'is_current_year': false,
              'is_latest_graded_year': true,
              'all_cleared_later': false,
              'active_risk': true,
            },
          ],
          'degree_gpa': <String, Object?>{
            'current_gpa': 1.78,
            'gpa_source': 'official',
            'gpa_credits': 30.0,
            'threshold': 2.0,
            'below_threshold': true,
            'safety_margin': -0.22,
            'is_foreign_lang_major': false,
            'cet4_score': 396.0,
            'cet4_passed': false,
            'cet4_exempt': false,
            'redline_triggered': true,
            'recovery_next_credits': 20.0,
            'recovery_needed_gpa': 2.33,
            'recovery_needs_retake': false,
          },
          'upcoming_makeups': <Object?>[
            <String, Object?>{
              'course_code': '0810101',
              'course_name': '操作系统',
              'exam_type': '补缓考',
              'date': '2026-12-17',
              'time': '09:00-11:00',
              'room': '怀远楼 204',
              'seat': '12',
              'days_left': 3,
              'upcoming': true,
            },
          ],
          'uncleared_failures': <Object?>[
            <String, Object?>{
              'course_code': '0810101',
              'base_code': '0810101',
              'course_name': '操作系统',
              'category': '专业必修课',
              'credits': 4.0,
              'latest_semester': '2025-2026 2',
              'latest_score': '46',
              'fail_count': 1,
              'is_compulsory': true,
              'retake_policy': 'must_retake',
            },
          ],
          'uncleared_count': 5,
          'uncleared_credits': 16.0,
          'uncleared_compulsory_count': 4,
          'uncleared_compulsory_credits': 14.0,
          'cleared_history_count': 0,
          'retake_limit_per_term': 4,
          'retake_limit_exceeded': true,
          'fingerprint': 'abc123',
        };

        final storage = FakePortalStorage()..auth = 'tok_warn';
        final mockHttp = MockClient((request) async {
          if (request.url.path == '/api/dashboard') {
            return _jsonResponse(dashPayload);
          }
          return _jsonResponse(<String, Object?>{}, status: 404);
        });

        final ctrl = PortalController(
          storage: storage,
          apiClient: PortalApiClient(
            baseUrl: 'http://127.0.0.1:18580',
            httpClient: mockHttp,
          ),
        );
        await ctrl.init();

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: ctrl,
            builder: (context, _) => MaterialApp(
              theme: BegiNingTheme.light(),
              home: HomeShell(ctrl: ctrl),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('● 高危红线预警'), findsOneWidget);
        expect(find.text('2025-2026 学年触及降级试读红线（未过 50.0%）'), findsOneWidget);

        await tester.tap(find.text('● 高危红线预警'));
        await tester.pumpAndSettle();

        expect(find.text('宁大学业预警与待办'), findsOneWidget);
        expect(find.text('待考补缓考日程'), findsOneWidget);
        expect(find.text('学位绩点 2.0 红线核对'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        ctrl.dispose();
      },
    );

    testWidgets(
      'Healthy academic warning stays silent on Overview and shows self-check bar in Grades',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final dashPayload = _buildSampleDashboardPayload();
        dashPayload['academic_warning'] = <String, Object?>{
          'status': 'ok',
          'has_alert': false,
          'redline_count': 0,
          'todo_count': 0,
          'graded_course_count': 8,
          'alerts': <Object?>[],
          'yearly_risks': <Object?>[],
          'degree_gpa': <String, Object?>{
            'current_gpa': 3.62,
            'gpa_source': 'official',
            'gpa_credits': 24.0,
            'threshold': 2.0,
            'below_threshold': false,
            'safety_margin': 1.62,
          },
          'upcoming_makeups': <Object?>[],
          'uncleared_failures': <Object?>[],
          'cleared_history_count': 1,
          'fingerprint': 'ok123',
        };

        final storage = FakePortalStorage()..auth = 'tok_ok';
        final mockHttp = MockClient((request) async {
          if (request.url.path == '/api/dashboard') {
            return _jsonResponse(dashPayload);
          }
          return _jsonResponse(<String, Object?>{}, status: 404);
        });

        final ctrl = PortalController(
          storage: storage,
          apiClient: PortalApiClient(
            baseUrl: 'http://127.0.0.1:18580',
            httpClient: mockHttp,
          ),
        );
        await ctrl.init();

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: ctrl,
            builder: (context, _) => MaterialApp(
              theme: BegiNingTheme.light(),
              home: HomeShell(ctrl: ctrl),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Overview stays quiet when healthy
        expect(find.text('● 高危红线预警'), findsNothing);
        expect(find.text('▲ 紧急学业待办'), findsNothing);

        // Grades -> Official shows green self-check bar
        ctrl.setTab(3);
        await tester.pumpAndSettle();
        expect(find.text('✓ 学业预警自查：正常（零红线预警）'), findsOneWidget);

        ctrl.dispose();
      },
    );
  });
}
