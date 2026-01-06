import 'dart:math';
import 'package:firebase_database/firebase_database.dart';

final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("users");

/// 🔹 Assign roles to players in Firebase
/// Returns a `Map` of userId → role for debugging or confirmation
Future<Map<String, String>> assignRolesToPlayers() async {
  try {
    final snapshot = await _dbRef.get();
    if (!snapshot.exists) {
      print("❌ No players found in database.");
      return {};
    }

    final Map<dynamic, dynamic> players =
    Map<dynamic, dynamic>.from(snapshot.value as Map);

    // 🔹 Check if roles already assigned
    bool allAssigned = players.values.every((p) {
      final player = Map<String, dynamic>.from(p);
      return player['role'] != null && player['role'].toString().isNotEmpty;
    });

    if (allAssigned) {
      print("✅ Roles already assigned — skipping new assignment.");
      return players.map((key, value) => MapEntry(key.toString(), value['role']));
    }

    // 🔹 Prepare randomized IDs
    List<String> playerIds = players.keys.map((e) => e.toString()).toList();
    playerIds.shuffle(Random());

    // 🔹 Assign special roles
    String killerId = playerIds[0];
    String detectiveId = playerIds.length > 1 ? playerIds[1] : '';
    String assistantId = playerIds.length > 2 ? playerIds[2] : '';

    Map<String, String> assignedRoles = {};

    for (int i = 0; i < playerIds.length; i++) {
      String id = playerIds[i];
      String role;

      if (id == killerId) {
        role = "killer";
      } else if (id == detectiveId) {
        role = "detective";
      } else if (id == assistantId) {
        role = "assistance";
      } else {
        role = "citizen";
      }

      await _dbRef.child(id).update({'role': role, 'alive': true});
      assignedRoles[id] = role;
    }

    print("✅ Roles assigned successfully: $assignedRoles");
    return assignedRoles;
  } catch (e) {
    print("❌ Error assigning roles: $e");
    return {};
  }
}
