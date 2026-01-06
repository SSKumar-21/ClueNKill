import 'package:flutter/material.dart';
import 'dart:async';
import 'home.dart'; // ✅ make sure home.dart exists with your HomePage or similar
import 'music.dart';

class Splash extends StatefulWidget {
  const Splash({super.key});

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  double _opacity = 0.0;

  @override
  void initState() {
    super.initState();

    Future.delayed(const Duration(milliseconds: 200), () {
      MusicController.playMusic("gun");
    });

    // Start fade-in animation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _opacity = 1.0;
      });
    });

    // Navigate to Home after a short delay
    Timer(const Duration(seconds: 3), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => HomePage()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // fallback color
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 🔹 Dark-themed background image
          Image.asset(
            'assets/splash.jpg', // ✅ your background image
            fit: BoxFit.cover,
            color: Colors.black.withOpacity(0.6),
            colorBlendMode: BlendMode.darken,
          ),

          // 🔹 Center logo with fade-in
          Center(
            child: AnimatedOpacity(
              opacity: _opacity,
              duration: const Duration(seconds: 2),
              curve: Curves.easeInOut,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.8),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/logo.png',
                    height: 180,
                    width: 180,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),

          // 🔹 Optional: small text or tagline
          const Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                'Knife N Gun',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 22,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


// import 'package:flutter/material.dart';
// import 'dart:async';
// import 'home.dart';
// import 'music.dart';
//
// class Splash extends StatefulWidget {
//   const Splash({super.key});
//
//   @override
//   State<Splash> createState() => _SplashState();
// }
//
// class _SplashState extends State<Splash> {
//   double _opacity = 0.0;
//
//   @override
//   void initState() {
//     super.initState();
//
//     // Start fade-in animation
//     WidgetsBinding.instance.addPostFrameCallback((_) async {
//       // Delay ensures the widget tree and assets are fully ready
//       await Future.delayed(const Duration(milliseconds: 400));
//       await MusicController.playMusic("start"); // ✅ starts properly
//       setState(() => _opacity = 1.0);
//     });
//
//     // Navigate to home after 3 seconds
//     Timer(const Duration(seconds: 3), () {
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (context) => const HomePage()),
//       );
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.black,
//       body: Stack(
//         fit: StackFit.expand,
//         children: [
//           Image.asset(
//             'assets/splash.jpg',
//             fit: BoxFit.cover,
//             color: Colors.black.withOpacity(0.6),
//             colorBlendMode: BlendMode.darken,
//           ),
//           Center(
//             child: AnimatedOpacity(
//               opacity: _opacity,
//               duration: const Duration(seconds: 2),
//               curve: Curves.easeInOut,
//               child: Container(
//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.black.withOpacity(0.8),
//                       blurRadius: 30,
//                       spreadRadius: 5,
//                     ),
//                   ],
//                 ),
//                 child: ClipOval(
//                   child: Image.asset(
//                     'assets/logo.png',
//                     height: 180,
//                     width: 180,
//                     fit: BoxFit.cover,
//                   ),
//                 ),
//               ),
//             ),
//           ),
//           const Positioned(
//             bottom: 50,
//             left: 0,
//             right: 0,
//             child: Center(
//               child: Text(
//                 'Knife N Gun',
//                 style: TextStyle(
//                   color: Colors.white70,
//                   fontSize: 22,
//                   fontWeight: FontWeight.w500,
//                   letterSpacing: 1.5,
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
