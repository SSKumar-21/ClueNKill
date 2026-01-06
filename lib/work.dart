import 'package:firebase_database/firebase_database.dart';

final DatabaseReference dbRef = FirebaseDatabase.instance.ref("users");
final DatabaseReference nightRef = FirebaseDatabase.instance.ref("night_actions");

/// 🔹 Called when a player selects their night action
Future<void> performNightAction(
    String role,
    String playerId,
    String targetId,
    ) async {
  // Prevent self-action
  if ((role.toLowerCase() == "killer" || role.toLowerCase() == "detective") &&
      playerId == targetId) return;

  await nightRef.child(playerId).set({
    "role": role.toLowerCase(),
    "target": targetId,
  });

  // 🕵️ Detective immediate reveal
  if (role.toLowerCase() == "detective") {
    final targetSnapshot = await dbRef.child(targetId).get();
    if (targetSnapshot.exists) {
      String targetRole = targetSnapshot.child("role").value.toString();
      // Reveal target role only to detective
      await dbRef.child(playerId).update({"investigated_role": targetRole});
    }
  }
}

/// 🌙 Process all night actions and return killed player info
Future<List<Map<String, dynamic>>> processNightActions() async {
  final snapshot = await nightRef.get();
  if (!snapshot.exists) return [];

  Map<String, dynamic> actions = {};
  for (var child in snapshot.children) {
    final value = child.value;
    if (value is Map) {
      actions[child.key!] = Map<String, dynamic>.from(value);
    } else if (value is List) {
      actions[child.key!] = {
        for (int i = 0; i < value.length; i++) i.toString(): value[i]
      };
    }
  }

  String? killedPlayerId;
  String? killerId;

  // 🔪 Step 1: Find the killer's action
  actions.forEach((playerId, action) {
    if (action['role'] == 'killer') {
      killerId = playerId;
      killedPlayerId = action['target'];
    }
  });

  List<Map<String, dynamic>> killedPlayers = [];

  if (killedPlayerId != null && killerId != null) {
    // Get both target and killer info
    final targetSnap = await dbRef.child(killedPlayerId!).get();
    final killerSnap = await dbRef.child(killerId!).get();

    if (targetSnap.exists && killerSnap.exists) {
      final targetRole = targetSnap.child("role").value.toString().toLowerCase();

      if (targetRole == "detective") {
        // ⚖️ Killer dies if he tries to kill detective (detective survives)
        await dbRef.child(killerId!).update({"alive": false});
        killedPlayers.add({
          "id": killerId,
          "name": killerSnap.child("name").value.toString(),
          "role": "killer",
          "reason": "tried to kill detective",
        });
      } else {
        // Otherwise, victim dies
        if ((targetSnap.child('alive').value ?? true) == true) {
          await dbRef.child(killedPlayerId!).update({"alive": false});
          killedPlayers.add({
            "id": killedPlayerId,
            "name": targetSnap.child("name").value.toString(),
            "role": targetRole,
            "reason": "killed by killer",
          });
        }
      }
    }
  }

  // 🧹 Step 2: Clear all night actions
  await nightRef.remove();

  return killedPlayers;
}

/// 🕵️ Detective investigates a player (only one per night)
Future<String?> detectiveInvestigate(String detectiveId, String targetId) async {
  final detectiveSnap = await dbRef.child(detectiveId).get();
  if (!detectiveSnap.exists) return null;

  // Only alive detective can investigate
  if (detectiveSnap.child('alive').value == true) {
    final targetSnap = await dbRef.child(targetId).get();
    if (!targetSnap.exists) return null;

    final role = targetSnap.child('role').value?.toString().toLowerCase();
    if (role == "detective") return null; // Can't check self
    return role;
  }
  return null;
}
