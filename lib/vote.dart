import 'dart:math';
import 'package:firebase_database/firebase_database.dart';

class Voting {
  final DatabaseReference dbRef;

  Voting({required this.dbRef});

  /// 🔹 Cast a vote for a target player
  Future<void> castVote(String voterId, String targetId) async {
    await dbRef.child("votes/$voterId").set(targetId);
  }

  /// 🔹 Process all votes and determine elimination
  /// Returns: {"eliminatedId": String?, "message": String}
  Future<Map<String, dynamic>> processVotes(Map<String, dynamic> players) async {
    final voteSnapshot = await dbRef.child("votes").get();
    Map<String, dynamic> voteMap = {};
    if (voteSnapshot.exists) {
      voteMap = Map<String, dynamic>.from(voteSnapshot.value as Map);
    }

    if (voteMap.isEmpty) {
      return {"eliminatedId": null, "message": "No votes were cast."};
    }

    // Count votes only for alive players
    Map<String, int> voteCount = {};
    voteMap.forEach((voter, target) {
      if (players[target]?['alive'] == true) {
        voteCount[target] = (voteCount[target] ?? 0) + 1;
      }
    });

    if (voteCount.isEmpty) {
      return {"eliminatedId": null, "message": "No valid votes."};
    }

    // Find the max votes received
    int maxVotes = voteCount.values.reduce((a, b) => a > b ? a : b);
    List<String> highest = voteCount.entries
        .where((e) => e.value == maxVotes)
        .map((e) => e.key)
        .toList();

    String? eliminatedId;
    String message;

    if (highest.length == 1) {
      // Only eliminate if there is a single winner
      eliminatedId = highest.first;
      await dbRef.child("users/$eliminatedId/alive").set(false);
      message = "${players[eliminatedId]?['role']?.toString().toUpperCase() ?? "ROLE"}: ${players[eliminatedId]?['name'] ?? "Player"} was eliminated by vote.";
    } else {
      // Tie → no elimination
      eliminatedId = null;
      message = "No player eliminated due to tie.";
    }

    // Clear votes after processing
    await dbRef.child("votes").remove();

    return {"eliminatedId": eliminatedId, "message": message};
  }
}
