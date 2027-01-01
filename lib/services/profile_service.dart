import 'dart:convert';

import 'package:drift/drift.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../data/database.dart';
import '../domain/recommendation.dart';
import 'key_value.dart';

/// 冷启动步骤（§6.1）
class OnboardingStep {
  static const q1 = 'q1';
  static const q2 = 'q2';
  static const q3 = 'q3';
  static const q4 = 'q4';
  static const q5 = 'q5';
  static const subscriptions = 'subscriptions';
  static const aiConfig = 'ai_config';
  static const building = 'building';
  static const done = 'done';

  static const ordered = [q1, q2, q3, q4, q5, subscriptions, aiConfig];
}

class ProfileService {
  final AppDatabase db;
  final KeyValueStore kv;

  ProfileService(this.db, this.kv);

  Future<UserProfile?> getProfile() async {
    return (db.select(db.userProfiles)..where((t) => t.id.equals(1))).getSingleOrNull();
  }

  /// v0.5：画像补充信息（存在 app_state 的 JSON 里，不动数据库表结构）
  static const _extraKeys = ['role', 'situation', 'expectation', 'projects'];

  Future<Map<String, String>> getProfileExtra() async {
    final raw = await kv.get(StateKeys.profileExtra);
    final out = {for (final k in _extraKeys) k: ''};
    if (raw == null || raw.trim().isEmpty) return out;
    try {
      final m = jsonDecode(raw);
      if (m is Map) {
        for (final k in _extraKeys) {
          final v = m[k];
          if (v != null) out[k] = v.toString().trim();
        }
      }
    } catch (_) {}
    return out;
  }

  Future<ProfileView> getProfileView() async {
    final p = await getProfile();
    final extra = await getProfileExtra();
    if (p == null) {
      return ProfileView(
        role: extra['role'] ?? '',
        situation: extra['situation'] ?? '',
        expectation: extra['expectation'] ?? '',
        projects: extra['projects'] ?? '',
      );
    }
    return ProfileView(
      stage: p.stage,
      goal: p.goal,
      depthPref: p.depthPref,
      dislikes: decodeStringList(p.dislikes),
      knownDomains: decodeStringList(p.knownDomains),
      role: extra['role'] ?? '',
      situation: extra['situation'] ?? '',
      expectation: extra['expectation'] ?? '',
      projects: extra['projects'] ?? '',
    );
  }

  /// 保存画像；Q5 选中的领域初始化为 Lv.2（source=问卷），已存在且更低的也会抬到 2。
  /// [extra] 为 v0.5 画像补充信息（职位 / 现状 / 期望 / 项目），为 null 时保持原值不动。
  Future<void> saveProfile({
    required String stage,
    required String goal,
    required List<String> dislikes,
    required String depthPref,
    required List<String> knownDomains,
    Map<String, String>? extra,
  }) async {
    final now = DateTime.now();
    final existing = await getProfile();
    final cleanKnown = knownDomains.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();
    if (extra != null) {
      final clean = <String, String>{
        for (final k in _extraKeys) k: (extra[k] ?? '').trim().length > 300 ? (extra[k] ?? '').trim().substring(0, 300) : (extra[k] ?? '').trim(),
      };
      await kv.set(StateKeys.profileExtra, jsonEncode(clean));
    }
    await db.into(db.userProfiles).insertOnConflictUpdate(UserProfilesCompanion(
          id: const Value(1),
          stage: Value(stage.trim()),
          goal: Value(goal.trim()),
          dislikes: Value(encodeList(dislikes)),
          depthPref: Value(DepthTag.all.contains(depthPref) ? depthPref : DepthTag.analysis),
          knownDomains: Value(encodeList(cleanKnown)),
          createdAt: Value(existing?.createdAt ?? now),
          updatedAt: Value(now),
        ));
    for (final name in cleanKnown) {
      final d = await (db.select(db.domains)..where((t) => t.name.equals(name))).getSingleOrNull();
      if (d == null) {
        await db.into(db.domains).insert(DomainsCompanion.insert(
              name: name,
              source: const Value('问卷'),
              waterLevel: const Value(RuleConstants.defaultLevelKnownDomain),
              createdAt: Value(now),
              levelUpdatedAt: Value(now),
            ));
      } else if (d.source != 'mood_export' && d.waterLevel < RuleConstants.defaultLevelKnownDomain) {
        await (db.update(db.domains)..where((t) => t.id.equals(d.id))).write(DomainsCompanion(
          waterLevel: const Value(RuleConstants.defaultLevelKnownDomain),
          levelUpdatedAt: Value(now),
        ));
      }
    }
  }

  // ---------------------------------------------------------------------------
  // 冷启动断点状态
  // ---------------------------------------------------------------------------

  Future<bool> isOnboardingDone() => kv.getBool(StateKeys.onboardingDone);

  Future<bool> wasOnboardingSkipped() => kv.getBool(StateKeys.onboardingSkipped);

  Future<String> getOnboardingStep() async {
    if (await isOnboardingDone()) return OnboardingStep.done;
    final s = await kv.get(StateKeys.onboardingStep);
    if (s == null || s.isEmpty) return OnboardingStep.q1;
    return s;
  }

  Future<void> setOnboardingStep(String step) => kv.set(StateKeys.onboardingStep, step);

  /// 跳过问卷：默认画像 + 纯时间流启动，首条精选延后到行为数据满足 20 篇
  Future<void> skipOnboarding() async {
    await saveProfile(stage: '', goal: '', dislikes: const [], depthPref: DepthTag.analysis, knownDomains: const [], extra: const {});
    await kv.setBool(StateKeys.onboardingSkipped, true);
    await kv.setBool(StateKeys.firstPickReady, false);
    await kv.setBool(StateKeys.onboardingDone, true);
    await kv.set(StateKeys.onboardingStep, OnboardingStep.done);
  }

  Future<void> finishOnboarding() async {
    await kv.setBool(StateKeys.onboardingSkipped, false);
    await kv.setBool(StateKeys.onboardingDone, true);
    await kv.set(StateKeys.onboardingStep, OnboardingStep.done);
  }
}