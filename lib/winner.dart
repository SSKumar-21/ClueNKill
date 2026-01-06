import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'home.dart'; // ⬅️ Make sure you have HomePage() here
import 'music.dart';

class WinnerScreen extends StatefulWidget {
  final String winner; // "Killer" or "Citizen"

  const WinnerScreen({super.key, required this.winner});

  @override
  State<WinnerScreen> createState() => _WinnerScreenState();
}

class _WinnerScreenState extends State<WinnerScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> players = [];
  bool showRoles = false;

  @override
  void initState() {
    super.initState();
    _loadPlayersAndClear();Future.delayed(const Duration(milliseconds: 1000), () {
      MusicController.playMusic("winner");
    });
  }

  Future<void> _loadPlayersAndClear() async {
    final dbRef = FirebaseDatabase.instance.ref("users");
    final snapshot = await dbRef.get();

    if (snapshot.exists) {
      final data = Map<String, dynamic>.from(snapshot.value as Map);
      List<Map<String, dynamic>> temp = [];

      data.forEach((key, value) {
        final player = Map<String, dynamic>.from(value);
        temp.add({
          "name": player["name"] ?? "Unknown",
          "role": player["role"] ?? "citizen",
          "alive": player["alive"] ?? false,
        });
      });

      setState(() => players = temp);
    }

    // 🎬 Reveal roles with a small delay
    await Future.delayed(const Duration(seconds: 1));
    setState(() => showRoles = true);

    // 🧹 Clear Firebase database after a small delay
    await Future.delayed(const Duration(seconds: 2));
    await FirebaseDatabase.instance.ref().remove();
  }

  // Role images
  String _getRoleImage(String role) {
    switch (role.toLowerCase()) {
      case "killer":
        return "assets/killer.png";
      case "detective":
        return "assets/detective.png";
      case "assistance":
        return "assets/assist.png";
      default:
        return "assets/citizen.png";
    }
  }

  // Role colors
  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case "killer":
        return Colors.redAccent;
      case "detective":
        return Colors.blueAccent;
      case "assistance":
        return Colors.greenAccent;
      default:
        return Colors.amberAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isKillerWin = widget.winner == "Killer";
    final bgImage =
    isKillerWin ? "assets/killer_bg.jpg" : "assets/citizen_bg.jpg";

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(bgImage, fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.7)),
          SafeArea(
            child: Column(
              children: [
                // 🔹 Restart button
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const HomePage()),
                              (route) => false,
                        );
                      },
                      icon: const Icon(Icons.restart_alt, color: Colors.black),
                      label: const Text("Restart Game",
                          style: TextStyle(color: Colors.black)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.yellowAccent,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // 🏆 Winner text
                Text(
                  "🏆 ${widget.winner.toUpperCase()} WINS 🏆",
                  style: GoogleFonts.robotoMono(
                    color: isKillerWin
                        ? Colors.redAccent
                        : Colors.greenAccent.shade400,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),

                Text(
                  isKillerWin
                      ? "All others are gone — the Killer reigns supreme!"
                      : "The Killer is dead — citizens are safe now!",
                  style: GoogleFonts.roboto(color: Colors.white70, fontSize: 18),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 30),

                // 🔹 Player role reveal section
                Expanded(
                  child: AnimatedOpacity(
                    opacity: showRoles ? 1 : 0,
                    duration: const Duration(seconds: 1),
                    child: GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.9,
                        crossAxisSpacing: 15,
                        mainAxisSpacing: 15,
                      ),
                      itemCount: players.length,
                      itemBuilder: (context, index) {
                        final p = players[index];
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeInOut,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: _getRoleColor(p["role"]), width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: _getRoleColor(p["role"]).withOpacity(0.5),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(_getRoleImage(p["role"]),
                                  width: 90, height: 90),
                              const SizedBox(height: 10),
                              Text(
                                p["name"],
                                style: GoogleFonts.robotoMono(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                p["role"].toString().toUpperCase(),
                                style: GoogleFonts.robotoMono(
                                  color: _getRoleColor(p["role"]),
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                p["alive"] ? "ALIVE" : "DEAD",
                                style: GoogleFonts.robotoMono(
                                  color: p["alive"]
                                      ? Colors.greenAccent
                                      : Colors.redAccent,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 🔹 Function to check winner and navigate if condition met
Future<void> checkWin(BuildContext context) async {
  final dbRef = FirebaseDatabase.instance.ref("users");
  final snapshot = await dbRef.get();

  if (!snapshot.exists) return;

  final Map<dynamic, dynamic> players =
  Map<dynamic, dynamic>.from(snapshot.value as Map);

  int aliveCount = 0;
  bool killerAlive = false;

  players.forEach((key, value) {
    final p = Map<String, dynamic>.from(value);
    if (p['alive'] == true) {
      aliveCount++;
      if (p['role'] == 'killer') killerAlive = true;
    }
  });

  // 🧠 Win conditions
  if (!killerAlive) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) => const WinnerScreen(winner: "Citizen")),
    );
    return;
  }

  if (aliveCount <= 2) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const WinnerScreen(winner: "Killer")),
    );
  }
}
