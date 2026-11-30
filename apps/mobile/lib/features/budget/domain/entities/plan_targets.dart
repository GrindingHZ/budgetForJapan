import '../../../../core/config/constants.dart';

/// The 50/30/20 targets in whole percent of Income (BR-BUD-07).
class PlanTargets {
  const PlanTargets({
    required this.needsPct,
    required this.wantsPct,
    required this.savingsPct,
  });

  static const defaults = PlanTargets(
    needsPct: AppConstants.needsPct,
    wantsPct: AppConstants.wantsPct,
    savingsPct: AppConstants.savingsPct,
  );

  final int needsPct;
  final int wantsPct;
  final int savingsPct;

  int get total => needsPct + wantsPct + savingsPct;

  /// BR-BUD-07: whole numbers from 0 to 100 that add up to 100.
  bool get isValid =>
      _inRange(needsPct) &&
      _inRange(wantsPct) &&
      _inRange(savingsPct) &&
      total == 100;

  static bool _inRange(int v) => v >= 0 && v <= 100;

  PlanTargets copyWith({int? needsPct, int? wantsPct, int? savingsPct}) =>
      PlanTargets(
        needsPct: needsPct ?? this.needsPct,
        wantsPct: wantsPct ?? this.wantsPct,
        savingsPct: savingsPct ?? this.savingsPct,
      );

  @override
  bool operator ==(Object other) =>
      other is PlanTargets &&
      other.needsPct == needsPct &&
      other.wantsPct == wantsPct &&
      other.savingsPct == savingsPct;

  @override
  int get hashCode => Object.hash(needsPct, wantsPct, savingsPct);

  @override
  String toString() => 'PlanTargets($needsPct/$wantsPct/$savingsPct)';
}
