import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_database/firebase_database.dart';
import 'start.dart'; // 🔹 Your next page
import 'music.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("users");

  late AnimationController _controller;
  late Animation<double> _fadeInAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _fadeInAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();
    Future.delayed(const Duration(milliseconds: 2000), () {
      MusicController.playMusic("start");
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _nameController.dispose();
    super.dispose();
  }

  // ✅ Save username and get unique ID
  Future<String?> saveUserName(String name) async {
    try {
      DatabaseReference newUserRef = _dbRef.push();

      await newUserRef.set({
        'name': name,
        'timestamp': ServerValue.timestamp,
        'role': "",       // 🔹 No role assigned yet
        'alive': true,      // 🔹 User starts alive
        'start': false,     // 🔹 Game not started yet
      });

      print("✅ User '$name' saved with ID: ${newUserRef.key}");
      return newUserRef.key; // 🔹 Return user ID
    } catch (e) {
      print("❌ Error saving user: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error saving user: $e"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return null;
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 🔹 Background image
          Image.asset('assets/home.jpg', fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.0)), // 🔸 reduced opacity (was 0.6)

          // 🔹 Fade animation
          FadeTransition(
            opacity: _fadeInAnimation,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // 🟡 Game Title
                    Text(
                      "Knife N Gun",
                      style: GoogleFonts.orbitron(
                        color: const Color(0xFFFFD700),
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                        shadows: const [
                          Shadow(
                            color: Colors.black87,
                            offset: Offset(2, 2),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 50),

                    // 🧍‍♂️ Input field
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.35), // lighter input background
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
                      ),
                      child: TextField(
                        controller: _nameController,
                        style: const TextStyle(color: Colors.white, fontSize: 18),
                        cursorColor: const Color(0xFFFFD700),
                        decoration: const InputDecoration(
                          hintText: "Enter your name",
                          hintStyle: TextStyle(color: Colors.white54),
                          prefixIcon: Icon(Icons.person_outline, color: Color(0xFFFFD700)),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),

                    // 🎮 Continue Button
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        minimumSize: const Size(200, 55),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                          side: const BorderSide(color: Color(0xFFFFD700), width: 2),
                        ),
                      ),
                      onPressed: () async {
                        String name = _nameController.text.trim();

                        if (name.isNotEmpty) {
                          // Save and get user ID
                          String? userId = await saveUserName(name);

                          if (userId != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Welcome, $name!"),
                                backgroundColor: Colors.grey[850],
                                behavior: SnackBarBehavior.floating,
                              ),
                            );

                            // 🔹 Navigate with userId instead of name
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => StartPage(userId: userId),
                              ),
                            );
                          }
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Please enter your name first!"),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFFFFD700)),
                      label: Text(
                        "Continue",
                        style: GoogleFonts.poppins(
                          color: const Color(0xFFFFD700),
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
