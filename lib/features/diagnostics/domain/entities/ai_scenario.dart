import 'package:equatable/equatable.dart';

/// Health status reported by the cloud Hybrid AI Engine (`GET /api/health`).
class AiHealthStatus extends Equatable {
  final bool isOk;
  final String llmProvider;

  const AiHealthStatus({
    required this.isOk,
    required this.llmProvider,
  });

  @override
  List<Object?> get props => [isOk, llmProvider];
}

/// Diagnostic / simulation scenario entry exposed by `GET /api/scenarios`.
class AiScenario extends Equatable {
  static const String defaultKey = 'default';

  final String key;
  final String titleAr;
  final String titleEn;

  const AiScenario({
    required this.key,
    required this.titleAr,
    required this.titleEn,
  });

  String localizedTitle({required bool arabic}) {
    if (arabic) {
      return titleAr.isNotEmpty ? titleAr : titleEn;
    }
    return titleEn.isNotEmpty ? titleEn : titleAr;
  }

  @override
  List<Object?> get props => [key, titleAr, titleEn];
}
