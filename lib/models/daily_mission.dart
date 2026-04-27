enum MissionType {
  arcadeScore,
  arcadeEarnings,
  sideJobEarnings,
  trophyGain,
  arcadeComplete,
  sideJobDuration,
  academicActivity,
}

enum RewardType {
  money,
  trophy,
  energy,
}

class MissionReward {
  final RewardType type;
  final double value; 

  MissionReward({
    required this.type,
    required this.value,
  });
}

class DailyMission {
  final String id;
  final MissionType type;
  final String description;
  final int targetValue;
  int currentValue;
  bool isClaimed;
  final MissionReward? reward;

  DailyMission({
    required this.id,
    required this.type,
    required this.description,
    required this.targetValue,
    this.currentValue = 0,
    this.isClaimed = false,
    this.reward,
  });

  bool get isCompleted => currentValue >= targetValue;
  double get progress => (targetValue == 0) ? 0.0 : (currentValue / targetValue).clamp(0.0, 1.0);

  // SINKRONISASI MISI
  // Mengonversi status misi harian ke Map agar progresnya tersimpan di Firestore.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.index,
      'description': description,
      'targetValue': targetValue,
      'currentValue': currentValue,
      'isClaimed': isClaimed,

      if (reward != null) 'rewardType': reward!.type.index,
      if (reward != null) 'rewardValue': reward!.value,
    };
  }

  factory DailyMission.fromMap(Map<String, dynamic> map) {
    return DailyMission(
      id: map['id'],
      type: MissionType.values[map['type']],
      description: map['description'],
      targetValue: map['targetValue'],
      currentValue: map['currentValue'] ?? 0,
      isClaimed: map['isClaimed'] ?? false,
      reward: (map.containsKey('rewardType') && map.containsKey('rewardValue'))
          ? MissionReward(
              type: RewardType.values[map['rewardType']],
              value: (map['rewardValue'] as num).toDouble(),
            )
          : null,
    );
  }
}
