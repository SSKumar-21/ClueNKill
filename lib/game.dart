// import 'dart:async';
// import 'dart:math';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:firebase_database/firebase_database.dart';
// import 'work.dart';
// import 'vote.dart';
// import 'winner.dart';
//
// class GamePage extends StatefulWidget {
//   final String userId;
//
//   const GamePage({super.key, required this.userId});
//
//   @override
//   State<GamePage> createState() => _GamePageState();
// }
//
// class _GamePageState extends State<GamePage> {
//   final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();
//   Map<String, dynamic> players = {};
//   Timer? _timer;
//   int _time = 20;
//   String phase = "night";
//   bool showRoleCard = true;
//   String? myRole;
//   String? nightTarget;
//   String? investigatedThisNight;
//   Map<String, String> detectiveResult = {};
//   Map<String, dynamic>? killedPlayerCard;
//   bool votingPhase = false;
//
//   @override
//   void initState() {
//     super.initState();
//     _fetchRoleAndPlayers();
//
//   }
//
//   // =================== Fetch roles and listen ===================
//   Future<void> _fetchRoleAndPlayers() async {
//     final snapshot = await _dbRef.child("users").get();
//     if (snapshot.exists) {
//       setState(() {
//         players = Map<String, dynamic>.from(snapshot.value as Map);
//       });
//     }
//
//     final mySnapshot = await _dbRef.child("users/${widget.userId}/role").get();
//     if (mySnapshot.exists) {
//       setState(() {
//         myRole = mySnapshot.value.toString().toLowerCase();
//       });
//     }
//
//     // Start timer after showing role card
//     Future.delayed(const Duration(seconds: 10), () {
//       setState(() => showRoleCard = false);
//       _startTimer();
//     });
//
//     // Listen to player updates
//     _dbRef.child("users").onValue.listen((event) {
//       if (event.snapshot.exists) {
//         setState(() {
//           players = Map<String, dynamic>.from(event.snapshot.value as Map);
//         });
//       }
//     });
//
//     // Listen for game winner (GLOBAL)
//     _dbRef.child("gameState/winner").onValue.listen((event) {
//       if (event.snapshot.exists) {
//         final winner = event.snapshot.value.toString();
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(builder: (_) => WinnerScreen(winner: winner)),
//         );
//       }
//     });
//   }
//
//   // =================== Timer & Phases ===================
//   void _startTimer() {
//     const nightDuration = 20;
//     const dayDuration = 20;
//     const voteDuration = 20;
//     int remainingTime = nightDuration;
//     String currentPhase = "night";
//
//     _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
//       setState(() => _time = remainingTime);
//
//       if (remainingTime <= 0) {
//         if (currentPhase == "night") {
//           currentPhase = "day";
//           setState(() {
//             phase = "day";
//             investigatedThisNight = null;
//           });
//           await checkWin();
//           remainingTime = dayDuration;
//
//           List<Map<String, dynamic>> dead = await processNightActions();
//           if (dead.isNotEmpty) {
//             final deadPlayer = dead.first;
//             final deadId = deadPlayer["id"];
//             final deadData = players[deadId];
//             final deadRole = deadData?['role'] ?? 'unknown';
//
//             // Killer killed themselves
//             if (myRole == "killer" && deadId == widget.userId) {
//               await _dbRef.child("users/$deadId/alive").set(false);
//               await _dbRef.child("gameState/winner").set("Citizen");
//               return;
//             }
//
//             killedPlayerCard = {
//               "id": deadId,
//               "name": deadData?['name'] ?? "Player",
//               "role": deadRole,
//               "message":
//               "${deadData?['name']} was killed! Role: ${deadRole.toUpperCase()}",
//             };
//
//             setState(() {});
//             Future.delayed(const Duration(seconds: 5), () {
//               setState(() => killedPlayerCard = null);
//             });
//           }
//         } else if (currentPhase == "day") {
//           currentPhase = "vote";
//           setState(() {
//             phase = "vote";
//             votingPhase = true;
//           });
//           await checkWin();
//           remainingTime = voteDuration;
//         } else if (currentPhase == "vote") {
//           votingPhase = false;
//           await _showVotingResult();
//           currentPhase = "night";
//           setState(() {
//             phase = "night";
//             nightTarget = null;
//           });
//           await checkWin();
//           remainingTime = nightDuration;
//         }
//       } else {
//         remainingTime--;
//       }
//     });
//   }
//
//   // =================== Voting Result ===================
//   Future<void> _showVotingResult() async {
//     Voting voting = Voting(dbRef: _dbRef);
//     final result = await voting.processVotes(players);
//     final eliminatedId = result["eliminatedId"] as String?;
//     if (eliminatedId != null) {
//       final eliminatedPlayer = players[eliminatedId];
//       final eliminatedRole = eliminatedPlayer?['role'] ?? 'unknown';
//
//       if (eliminatedRole == "killer") {
//         await _dbRef.child("users/$eliminatedId/alive").set(false);
//         await _dbRef.child("gameState/winner").set("Citizen");
//         return;
//       }
//
//       killedPlayerCard = {
//         "id": eliminatedId,
//         "name": eliminatedPlayer?['name'] ?? "Player",
//         "role": eliminatedRole,
//         "message":
//         "${eliminatedPlayer?['name']} was eliminated! Role: ${eliminatedRole.toUpperCase()}",
//       };
//
//       setState(() {});
//       Future.delayed(const Duration(seconds: 5), () {
//         setState(() => killedPlayerCard = null);
//       });
//     }
//   }
//
//   // =================== Global Win Condition ===================
//   Future<void> checkWin() async {
//     final usersSnapshot = await _dbRef.child("users").get();
//     if (!usersSnapshot.exists) return;
//
//     final allPlayers = Map<String, dynamic>.from(usersSnapshot.value as Map);
//     final killersAlive = allPlayers.values
//         .any((p) => p['role'] == 'killer' && p['alive'] == true);
//     final citizensAlive = allPlayers.values
//         .any((p) => p['role'] != 'killer' && p['alive'] == true);
//
//     if (!killersAlive) {
//       await _dbRef.child("gameState/winner").set("Citizen");
//     } else if (!citizensAlive) {
//       await _dbRef.child("gameState/winner").set("Killer");
//     }
//   }
//
//   // =================== Player Icons ===================
//   List<Widget> _buildPlayerIcons(Size size) {
//     final radius = size.width * 0.35;
//     final count = players.length;
//     final angleStep = (2 * pi) / count;
//     final entries = players.entries.toList();
//
//     return List.generate(count, (index) {
//       final player = Map<String, dynamic>.from(entries[index].value);
//       final alive = player['alive'] ?? true;
//       final angle = -pi / 2 + angleStep * index;
//       final x = size.width / 2 + radius * cos(angle) - 40;
//       final y = size.height / 2 + radius * sin(angle) - 50;
//
//       return Positioned(
//         left: x,
//         top: y,
//         child: Column(
//           children: [
//             Container(
//               width: 80,
//               height: 80,
//               decoration: BoxDecoration(
//                 shape: BoxShape.circle,
//                 border: Border.all(
//                     color: alive ? const Color(0xFFFFD700) : Colors.grey,
//                     width: 3),
//                 image: DecorationImage(
//                   image: AssetImage(alive
//                       ? 'assets/profile_placeholder.png'
//                       : 'assets/profile_bw.png'),
//                   fit: BoxFit.cover,
//                 ),
//               ),
//             ),
//             const SizedBox(height: 6),
//             Text(
//               player['name'] ?? 'Player',
//               style: GoogleFonts.roboto(
//                 color: alive ? Colors.white : Colors.grey,
//                 fontSize: 14,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//           ],
//         ),
//       );
//     });
//   }
//
//   // =================== Night Actions ===================
//   Widget _buildNightAction(Size size) {
//     if (phase != "night" || myRole == "citizen") return const SizedBox();
//
//     List<Map<String, dynamic>> alivePlayers = [];
//     players.forEach((key, value) {
//       final p = Map<String, dynamic>.from(value);
//       if (p['alive'] == true && key != widget.userId) {
//         alivePlayers.add({"id": key, "name": p['name']});
//       }
//     });
//
//     return Center(
//       child: Container(
//         width: size.width * 0.8,
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//             color: Colors.black.withOpacity(0.85),
//             borderRadius: BorderRadius.circular(25),
//             border: Border.all(color: Colors.redAccent, width: 3)),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text(
//               myRole == "killer"
//                   ? "Select a player to kill"
//                   : "Select a player to investigate",
//               style: GoogleFonts.robotoMono(
//                 color: Colors.white,
//                 fontSize: 22,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             const SizedBox(height: 12),
//             Wrap(
//               spacing: 10,
//               children: alivePlayers.map((p) {
//                 return ElevatedButton(
//                   style: ElevatedButton.styleFrom(
//                       backgroundColor: Colors.redAccent),
//                   onPressed: () async {
//                     nightTarget = p['id'];
//                     if (myRole == "detective") {
//                       if (investigatedThisNight != null) {
//                         ScaffoldMessenger.of(context).showSnackBar(
//                           const SnackBar(
//                             content: Text(
//                                 "You can only investigate one player per night."),
//                             backgroundColor: Colors.redAccent,
//                           ),
//                         );
//                         return;
//                       }
//                       investigatedThisNight = nightTarget;
//                       String? role = await detectiveInvestigate(
//                           widget.userId, nightTarget!);
//                       if (role != null) {
//                         setState(() {
//                           detectiveResult = {nightTarget!: role};
//                         });
//                       }
//                     } else if (myRole == "killer") {
//                       await performNightAction(
//                           myRole!, widget.userId, nightTarget!);
//                     }
//                   },
//                   child: Text(p['name']),
//                 );
//               }).toList(),
//             ),
//             if (detectiveResult.isNotEmpty)
//               Padding(
//                 padding: const EdgeInsets.all(8.0),
//                 child: Text(
//                   "Investigated: ${players[detectiveResult.keys.first]?['name']} is ${detectiveResult.values.first}",
//                   style: GoogleFonts.roboto(
//                       color: Colors.yellowAccent, fontSize: 16),
//                   textAlign: TextAlign.center,
//                 ),
//               )
//           ],
//         ),
//       ),
//     );
//   }
//
//   // =================== Killed Card ===================
//   Widget _buildKilledCard(Size size) {
//     if (killedPlayerCard == null) return const SizedBox();
//     return Center(
//       child: Container(
//         width: size.width * 0.8,
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//           color: Colors.black.withOpacity(0.85),
//           borderRadius: BorderRadius.circular(25),
//           border: Border.all(color: Colors.redAccent, width: 3),
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             if (killedPlayerCard!['id'] != null)
//               Image.asset("assets/blood.jpg", width: 180, height: 180),
//             const SizedBox(height: 12),
//             Text(
//               killedPlayerCard!['message'] ??
//                   "${killedPlayerCard!['name']} is Dead (${killedPlayerCard!['role']})",
//               style: GoogleFonts.robotoMono(
//                 color: Colors.redAccent,
//                 fontSize: 24,
//                 fontWeight: FontWeight.bold,
//               ),
//               textAlign: TextAlign.center,
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // =================== Voting UI ===================
//   Widget _buildVotingUI(Size size) {
//     if (!votingPhase) return const SizedBox();
//     List<Map<String, dynamic>> alivePlayers = [];
//     players.forEach((key, value) {
//       final p = Map<String, dynamic>.from(value);
//       if (p['alive'] == true && key != widget.userId) {
//         alivePlayers.add({"id": key, "name": p['name']});
//       }
//     });
//
//     return Center(
//       child: Container(
//         width: size.width * 0.8,
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//             color: Colors.black.withOpacity(0.85),
//             borderRadius: BorderRadius.circular(25),
//             border: Border.all(color: Colors.yellowAccent, width: 3)),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text(
//               "Vote for a player to eliminate",
//               style: GoogleFonts.robotoMono(
//                 color: Colors.yellowAccent,
//                 fontSize: 22,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             const SizedBox(height: 12),
//             Wrap(
//               spacing: 10,
//               children: alivePlayers.map((p) {
//                 return ElevatedButton(
//                   style: ElevatedButton.styleFrom(
//                       backgroundColor: Colors.orangeAccent),
//                   onPressed: () async {
//                     Voting voting = Voting(dbRef: _dbRef);
//                     await voting.castVote(widget.userId, p['id']);
//                     setState(() => votingPhase = false);
//                   },
//                   child: Text(p['name'],
//                       style: const TextStyle(color: Colors.black)),
//                 );
//               }).toList(),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // =================== Role Card ===================
//   Widget _buildRoleCard(Size size) {
//     if (myRole == null) return const SizedBox();
//
//     final roleInfo = <String, Map<String, Object>>{
//       "killer": {
//         "title": "🗡️ Killer",
//         "desc": "Eliminate 1 player at night.",
//         "color": Colors.redAccent,
//         "image": "assets/killer.png"
//       },
//       "detective": {
//         "title": "🔍 Detective",
//         "desc": "Investigate 1 player at night.",
//         "color": Colors.blueAccent,
//         "image": "assets/detective.png"
//       },
//       "citizen": {
//         "title": "👤 Citizen",
//         "desc": "Find and vote out the killer.",
//         "color": Colors.amberAccent,
//         "image": "assets/citizen.png"
//       },
//     };
//
//     final Map<String, Object> role = roleInfo[myRole] ?? roleInfo["citizen"]!;
//
//     return Center(
//       child: AnimatedOpacity(
//         opacity: showRoleCard ? 1 : 0,
//         duration: const Duration(milliseconds: 600),
//         child: Container(
//           width: size.width * 0.8,
//           padding: const EdgeInsets.all(20),
//           decoration: BoxDecoration(
//             color: Colors.black.withOpacity(0.85),
//             borderRadius: BorderRadius.circular(25),
//             border: Border.all(
//               color: role["color"] as Color,
//               width: 3,
//             ),
//           ),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               if (role["image"] != null)
//                 Image.asset(role["image"] as String, width: 180, height: 180),
//               const SizedBox(height: 15),
//               Text(
//                 role["title"] as String,
//                 style: GoogleFonts.robotoMono(
//                   color: role["color"] as Color,
//                   fontSize: 28,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//               const SizedBox(height: 10),
//               Text(
//                 role["desc"] as String,
//                 textAlign: TextAlign.center,
//                 style:
//                 GoogleFonts.roboto(color: Colors.white70, fontSize: 18),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   // =================== Background ===================
//   String _getBackground() {
//     switch (phase) {
//       case "day":
//         return "assets/day.jpg";
//       case "vote":
//         return "assets/vote.jpg";
//       default:
//         return "assets/night.jpg";
//     }
//   }
//
//   // =================== Build ===================
//   @override
//   Widget build(BuildContext context) {
//     final size = MediaQuery.of(context).size;
//     return Scaffold(
//       body: Stack(
//         fit: StackFit.expand,
//         children: [
//           Image.asset(_getBackground(), fit: BoxFit.cover),
//           Container(color: Colors.black.withOpacity(0.3)),
//           Positioned(
//             top: 40,
//             left: 0,
//             right: 0,
//             child: Center(
//               child: Container(
//                 padding:
//                 const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.7),
//                   borderRadius: BorderRadius.circular(25),
//                   border: Border.all(color: Colors.redAccent, width: 2),
//                 ),
//                 child: Text(
//                   "$phase: $_time sec",
//                   style: GoogleFonts.robotoMono(
//                     color: Colors.yellowAccent,
//                     fontSize: 22,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ),
//             ),
//           ),
//           if (showRoleCard) _buildRoleCard(size),
//           if (!showRoleCard) ...[
//             ..._buildPlayerIcons(size),
//             _buildNightAction(size),
//             _buildKilledCard(size),
//             _buildVotingUI(size),
//           ],
//         ],
//       ),
//     );
//   }
//
//   @override
//   void dispose() {
//     _timer?.cancel();
//     super.dispose();
//   }
// }


import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_database/firebase_database.dart';
import 'work.dart';
import 'winner.dart';
import 'music.dart';

/// ================== Voting Class ==================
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
      message =
      "${players[eliminatedId]?['role']?.toString().toUpperCase() ?? "ROLE"}: ${players[eliminatedId]?['name'] ?? "Player"} was eliminated by vote.";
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

/// ================== GamePage Widget ==================
class GamePage extends StatefulWidget {
  final String userId;

  const GamePage({super.key, required this.userId});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();
  Map<String, dynamic> players = {};
  Timer? _timer;
  int _time = 20;
  String phase = "night";
  bool showRoleCard = true;
  String? myRole;
  String? nightTarget;
  String? investigatedThisNight;
  Map<String, String> detectiveResult = {};
  Map<String, dynamic>? killedPlayerCard;
  bool votingPhase = false;

  static const nightDuration = 20;
  static const dayDuration = 20;
  static const voteDuration = 20;

  @override
  void initState() {
    super.initState();
    _fetchRoleAndPlayers();
  }

  // =================== Fetch roles and listen ===================
  Future<void> _fetchRoleAndPlayers() async {
    final snapshot = await _dbRef.child("users").get();
    if (snapshot.exists) {
      setState(() {
        players = Map<String, dynamic>.from(snapshot.value as Map);
      });
    }

    final mySnapshot = await _dbRef.child("users/${widget.userId}/role").get();
    if (mySnapshot.exists) {
      setState(() {
        myRole = mySnapshot.value.toString().toLowerCase();
      });
    }

    // Show role card then start timer
    Future.delayed(const Duration(seconds: 10), () {
      setState(() => showRoleCard = false);
      MusicController.playMusic("night"); // start with night music
      _startTimer();
    });

    // Listen to player updates
    _dbRef.child("users").onValue.listen((event) {
      if (event.snapshot.exists) {
        setState(() {
          players = Map<String, dynamic>.from(event.snapshot.value as Map);
        });
      }
    });

    // Listen for game winner (GLOBAL)
    _dbRef.child("gameState/winner").onValue.listen((event) {
      if (event.snapshot.exists) {
        final winner = event.snapshot.value.toString();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => WinnerScreen(winner: winner)),
        );
      }
    });
  }

  // =================== Timer & Phases ===================
  void _startTimer() {
    int remainingTime = nightDuration;
    String currentPhase = "night";

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      setState(() => _time = remainingTime);

      if (remainingTime <= 0) {
        switch (currentPhase) {
          case "night":
            currentPhase = "day";
            phase = "day";
            investigatedThisNight = null;
            await checkWin();
            remainingTime = dayDuration;

            List<Map<String, dynamic>> dead = await processNightActions();
            if (dead.isNotEmpty) {
              final deadPlayer = dead.first;
              final deadId = deadPlayer["id"];
              final deadData = players[deadId];
              final deadRole = deadData?['role'] ?? 'unknown';

              // Killer killed themselves
              if (myRole == "killer" && deadId == widget.userId) {
                await _dbRef.child("users/$deadId/alive").set(false);
                await _dbRef.child("gameState/winner").set("Citizen");
                return;
              }

              killedPlayerCard = {
                "id": deadId,
                "name": deadData?['name'] ?? "Player",
                "role": deadRole,
                "message":
                "${deadData?['name']} was killed! Role: ${deadRole.toUpperCase()}",
              };

              setState(() {});
              Future.delayed(const Duration(seconds: 5), () {
                setState(() => killedPlayerCard = null);
              });
            }

            // Play day music
            MusicController.playMusic("day");
            break;

          case "day":
            currentPhase = "vote";
            phase = "vote";
            votingPhase = true;
            await checkWin();
            remainingTime = voteDuration;

            // Play vote music
            MusicController.playMusic("vote");
            break;

          case "vote":
            votingPhase = false;
            await _showVotingResult();
            currentPhase = "night";
            phase = "night";
            nightTarget = null;
            await checkWin();
            remainingTime = nightDuration;

            // Play night music
            MusicController.playMusic("night");
            break;
        }
      } else {
        remainingTime--;
      }
    });
  }

  // =================== Voting Result ===================
  Future<String> _showVotingResult() async {
    Voting voting = Voting(dbRef: _dbRef);
    final result = await voting.processVotes(players);
    final eliminatedId = result["eliminatedId"] as String?;
    String message = result["message"] as String;

    if (eliminatedId != null) {
      final eliminatedPlayer = players[eliminatedId];
      final eliminatedRole = eliminatedPlayer?['role'] ?? 'unknown';

      if (eliminatedRole == "killer") {
        await _dbRef.child("users/$eliminatedId/alive").set(false);
        await _dbRef.child("gameState/winner").set("Citizen");
        message += "\nKiller is eliminated! Citizens win!";
      }

      killedPlayerCard = {
        "id": eliminatedId,
        "name": eliminatedPlayer?['name'] ?? "Player",
        "role": eliminatedRole,
        "message": message,
      };
      setState(() {});
      Future.delayed(const Duration(seconds: 5), () {
        setState(() => killedPlayerCard = null);
      });
    }

    print(message); // Show in snackbar or debug
    return message;
  }



  // =================== Global Win Condition ===================
  Future<void> checkWin() async {
    final usersSnapshot = await _dbRef.child("users").get();
    if (!usersSnapshot.exists) return;

    final allPlayers = Map<String, dynamic>.from(usersSnapshot.value as Map);
    final killersAlive = allPlayers.values
        .any((p) => p['role'] == 'killer' && p['alive'] == true);
    final citizensAlive = allPlayers.values
        .any((p) => p['role'] != 'killer' && p['alive'] == true);

    if (!killersAlive) {
      await _dbRef.child("gameState/winner").set("Citizen");
    } else if (!citizensAlive) {
      await _dbRef.child("gameState/winner").set("Killer");
    }
  }

  // =================== Player Icons ===================
  List<Widget> _buildPlayerIcons(Size size) {
    final radius = size.width * 0.35;
    final count = players.length;
    final angleStep = (2 * pi) / count;
    final entries = players.entries.toList();

    return List.generate(count, (index) {
      final player = Map<String, dynamic>.from(entries[index].value);
      final alive = player['alive'] ?? true;
      final angle = -pi / 2 + angleStep * index;
      final x = size.width / 2 + radius * cos(angle) - 40;
      final y = size.height / 2 + radius * sin(angle) - 50;

      return Positioned(
        left: x,
        top: y,
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: alive ? const Color(0xFFFFD700) : Colors.grey,
                    width: 3),
                image: DecorationImage(
                  image: AssetImage(alive
                      ? 'assets/profile_placeholder.png'
                      : 'assets/profile_bw.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              player['name'] ?? 'Player',
              style: GoogleFonts.roboto(
                color: alive ? Colors.white : Colors.grey,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    });
  }

  // =================== Night Actions ===================
  Widget _buildNightAction(Size size) {
    if (phase != "night" || myRole == "citizen") return const SizedBox();

    List<Map<String, dynamic>> alivePlayers = [];
    players.forEach((key, value) {
      final p = Map<String, dynamic>.from(value);
      if (p['alive'] == true && key != widget.userId) {
        alivePlayers.add({"id": key, "name": p['name']});
      }
    });

    return Center(
      child: Container(
        width: size.width * 0.8,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.85),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: Colors.redAccent, width: 3)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              myRole == "killer"
                  ? "Select a player to kill"
                  : "Select a player to investigate",
              style: GoogleFonts.robotoMono(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              children: alivePlayers.map((p) {
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent),
                  onPressed: () async {
                    nightTarget = p['id'];
                    if (myRole == "detective") {
                      if (investigatedThisNight != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                "You can only investigate one player per night."),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }
                      investigatedThisNight = nightTarget;
                      String? role = await detectiveInvestigate(
                          widget.userId, nightTarget!);
                      if (role != null) {
                        setState(() {
                          detectiveResult = {nightTarget!: role};
                        });
                      }
                    } else if (myRole == "killer") {
                      await performNightAction(
                          myRole!, widget.userId, nightTarget!);
                    }
                  },
                  child: Text(p['name']),
                );
              }).toList(),
            ),
            if (detectiveResult.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  "Investigated: ${players[detectiveResult.keys.first]?['name']} is ${detectiveResult.values.first}",
                  style: GoogleFonts.roboto(
                      color: Colors.yellowAccent, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              )
          ],
        ),
      ),
    );
  }

  // =================== Killed Card ===================
  Widget _buildKilledCard(Size size) {
    if (killedPlayerCard == null) return const SizedBox();
    return Center(
      child: Container(
        width: size.width * 0.8,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.85),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: Colors.redAccent, width: 3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (killedPlayerCard!['id'] != null)
              Image.asset("assets/blood.jpg", width: 180, height: 180),
            const SizedBox(height: 12),
            Text(
              killedPlayerCard!['message'] ??
                  "${killedPlayerCard!['name']} is Dead (${killedPlayerCard!['role']})",
              style: GoogleFonts.robotoMono(
                color: Colors.redAccent,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // =================== Voting UI ===================
  Widget _buildVotingUI(Size size) {
    if (!votingPhase) return const SizedBox();
    List<Map<String, dynamic>> alivePlayers = [];
    players.forEach((key, value) {
      final p = Map<String, dynamic>.from(value);
      if (p['alive'] == true && key != widget.userId) {
        alivePlayers.add({"id": key, "name": p['name']});
      }
    });

    return Center(
      child: Container(
        width: size.width * 0.8,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.85),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: Colors.yellowAccent, width: 3)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Vote for a player to eliminate",
              style: GoogleFonts.robotoMono(
                color: Colors.yellowAccent,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              children: alivePlayers.map((p) {
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orangeAccent),
                  onPressed: () async {
                    Voting voting = Voting(dbRef: _dbRef);
                    await voting.castVote(widget.userId, p['id']);
                    setState(() => votingPhase = false);
                  },
                  child: Text(p['name'],
                      style: const TextStyle(color: Colors.black)),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // =================== Role Card ===================
  Widget _buildRoleCard(Size size) {
    if (myRole == null) return const SizedBox();

    final roleInfo = <String, Map<String, Object>>{
      "killer": {
        "title": "🗡️ Killer",
        "desc": "Eliminate 1 player at night.",
        "color": Colors.redAccent,
        "image": "assets/killer.png"
      },
      "detective": {
        "title": "🔍 Detective",
        "desc": "Investigate 1 player at night.",
        "color": Colors.blueAccent,
        "image": "assets/detective.png"
      },
      "citizen": {
        "title": "👤 Citizen",
        "desc": "Find and vote out the killer.",
        "color": Colors.amberAccent,
        "image": "assets/citizen.png"
      },
    };

    final Map<String, Object> role = roleInfo[myRole] ?? roleInfo["citizen"]!;

    return Center(
      child: AnimatedOpacity(
        opacity: showRoleCard ? 1 : 0,
        duration: const Duration(milliseconds: 600),
        child: Container(
          width: size.width * 0.8,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.85),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: role["color"] as Color,
              width: 3,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (role["image"] != null)
                Image.asset(role["image"] as String, width: 180, height: 180),
              const SizedBox(height: 15),
              Text(
                role["title"] as String,
                style: GoogleFonts.robotoMono(
                  color: role["color"] as Color,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                role["desc"] as String,
                textAlign: TextAlign.center,
                style:
                GoogleFonts.roboto(color: Colors.white70, fontSize: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =================== Background ===================
  String _getBackground() {
    switch (phase) {
      case "day":
        return "assets/day.jpg";
      case "vote":
        return "assets/vote.jpg";
      default:
        return "assets/night.jpg";
    }
  }

  // =================== Build ===================
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(_getBackground(), fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.3)),
          Positioned(
            top: 40,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: Colors.redAccent, width: 2),
                ),
                child: Text(
                  "$phase: $_time sec",
                  style: GoogleFonts.robotoMono(
                    color: Colors.yellowAccent,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          if (showRoleCard) _buildRoleCard(size),
          if (!showRoleCard) ...[
            ..._buildPlayerIcons(size),
            _buildNightAction(size),
            _buildKilledCard(size),
            _buildVotingUI(size),
          ],
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    MusicController.stopMusic(); // stop music on dispose
    super.dispose();
  }
}
