import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_database/firebase_database.dart';
import 'game.dart';
import 'dart:math';
import 'music.dart';

class StartPage extends StatefulWidget {
  final String userId;

  const StartPage({super.key, required this.userId});

  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("users");
  final DatabaseReference _gameRef = FirebaseDatabase.instance.ref("game");
  String? currentUserName;

  @override
  void initState() {
    super.initState();
    _fetchUserName();
    _listenToGameStart();
  }

  // 🟡 Fetch current user name
  Future<void> _fetchUserName() async {
    DatabaseEvent event = await _dbRef.child(widget.userId).once();
    if (event.snapshot.exists) {
      setState(() {
        currentUserName = event.snapshot.child('name').value.toString();
      });
    }
  }

  // 🎮 Listen for game start event
  void _listenToGameStart() {
    _gameRef.child("status").onValue.listen((event) {
      if (event.snapshot.value == "started") {
        Future.delayed(const Duration(milliseconds: 500), () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => GamePage(userId: widget.userId),
            ),
          );
        });
      }
    });
  }

  // 🚀 Host starts the game
  Future<void> _startGame(Map<dynamic, dynamic> allPlayers) async {
    if (allPlayers.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("At least 3 players are needed to start the game!"),
        ),
      );
      return;
    }

    await _assignRoles(allPlayers);

    // Mark game as started
    await _gameRef.child("status").set("started");

    // Update all users: start = true
    final updates = <String, dynamic>{};
    allPlayers.forEach((id, _) {
      updates["$id/start"] = true;
    });
    await _dbRef.update(updates);
  }

  // 🧩 Assign random roles
  Future<void> _assignRoles(Map<dynamic, dynamic> allPlayers) async {
    final List<String> playerKeys =
    allPlayers.keys.map((e) => e.toString()).toList();

    playerKeys.shuffle(Random()); // randomize order

    final String killer = playerKeys[0];
    final String detective = playerKeys[1];
    final List<String> citizens = playerKeys.sublist(2);

    final updates = <String, dynamic>{
      "$killer/role": "killer",
      "$detective/role": "detective",
    };

    for (var citizenId in citizens) {
      updates["$citizenId/role"] = "citizen";
    }

    await _dbRef.update(updates);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 🖼️ Background
          Image.asset('assets/start.jpg', fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.35)),

          SafeArea(
            child: Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 20.0, vertical: 30.0),
              child: Column(
                children: [
                  // 🟡 Welcome message
                  Text(
                    currentUserName != null
                        ? "Welcome, ${currentUserName!}"
                        : "Welcome, Player!",
                    style: GoogleFonts.orbitron(
                      color: const Color(0xFFFFD700),
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      shadows: const [
                        Shadow(
                            color: Colors.black87,
                            offset: Offset(2, 2),
                            blurRadius: 8),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 30),

                  // 🧑‍🤝‍🧑 Player list heading
                  Text(
                    "All Players",
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 🔥 Live user list
                  Expanded(
                    child: StreamBuilder<DatabaseEvent>(
                      stream: _dbRef.onValue,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                                color: Color(0xFFFFD700)),
                          );
                        }

                        if (!snapshot.hasData ||
                            snapshot.data?.snapshot.value == null) {
                          return const Center(
                            child: Text(
                              "No players yet...",
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 16),
                            ),
                          );
                        }

                        final data = Map<dynamic, dynamic>.from(
                            snapshot.data!.snapshot.value as Map);

                        // 🔹 Sort players by join time (first joined = host)
                        final players = data.entries.toList()
                          ..sort((a, b) {
                            final atime = a.value['timestamp'] ?? 0;
                            final btime = b.value['timestamp'] ?? 0;
                            return atime.compareTo(btime);
                          });

                        final isHost = players.isNotEmpty &&
                            players.first.key == widget.userId;

                        return Column(
                          children: [
                            Expanded(
                              child: ListView.builder(
                                itemCount: players.length,
                                itemBuilder: (context, index) {
                                  final playerData = Map<String, dynamic>.from(
                                      players[index].value);
                                  final name = playerData['name'] ?? "Unknown";
                                  final id = players[index].key;
                                  final isCurrent = id == widget.userId;

                                  return AnimatedContainer(
                                    duration:
                                    const Duration(milliseconds: 400),
                                    curve: Curves.easeInOut,
                                    margin:
                                    const EdgeInsets.symmetric(vertical: 6),
                                    decoration: BoxDecoration(
                                      color: isCurrent
                                          ? Colors.amber.withOpacity(0.25)
                                          : Colors.white.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isCurrent
                                            ? const Color(0xFFFFD700)
                                            : Colors.white24,
                                        width: 1.2,
                                      ),
                                    ),
                                    child: ListTile(
                                      leading: Icon(
                                        isCurrent
                                            ? Icons.person
                                            : Icons.person_outline,
                                        color: const Color(0xFFFFD700),
                                      ),
                                      title: Text(
                                        name,
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontWeight: isCurrent
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                        ),
                                      ),
                                      trailing: isCurrent
                                          ? const Text(
                                        "You",
                                        style: TextStyle(
                                          color: Colors.amber,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      )
                                          : null,
                                    ),
                                  );
                                },
                              ),
                            ),

                            const SizedBox(height: 20),

                            // 🕹️ Start button (Host only)
                            isHost
                                ? ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                minimumSize: const Size(200, 55),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  side: const BorderSide(
                                      color: Color(0xFFFFD700), width: 2),
                                ),
                              ),
                              onPressed: () => _startGame(data),
                              icon: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Color(0xFFFFD700),
                                  size: 28),
                              label: Text(
                                "Start Game",
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFFFFD700),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 18,
                                ),
                              ),
                            )
                                : Text(
                              "⏳ Waiting for host to start...",
                              style: GoogleFonts.poppins(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
