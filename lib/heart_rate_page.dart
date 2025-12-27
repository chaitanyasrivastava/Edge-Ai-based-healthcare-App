import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';

// --- IMPORTS (These are critical!) ---
import 'ecg_recording_page.dart'; // Make sure this file exists in lib/
import 'summary_page.dart';       // Make sure this file exists in lib/

class HeartRatePage extends StatefulWidget {
  const HeartRatePage({super.key});

  @override
  State<HeartRatePage> createState() => _HeartRatePageState();
}

class _HeartRatePageState extends State<HeartRatePage> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _shadowAnimation;

  // --- PROFILE VARIABLES ---
  String _userName = "User Undefined";
  String _userAge = "";
  String _userGender = "";
  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _loadProfileData();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.08).chain(CurveTween(curve: Curves.fastOutSlowIn)), weight: 15),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0).chain(CurveTween(curve: Curves.easeIn)), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.03).chain(CurveTween(curve: Curves.easeOut)), weight: 15),
      TweenSequenceItem(tween: Tween(begin: 1.03, end: 1.0).chain(CurveTween(curve: Curves.easeIn)), weight: 50),
    ]).animate(_controller);

    _shadowAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 10.0, end: 20.0), weight: 15),
      TweenSequenceItem(tween: Tween(begin: 20.0, end: 10.0), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: 15.0), weight: 15),
      TweenSequenceItem(tween: Tween(begin: 15.0, end: 10.0), weight: 50),
    ]).animate(_controller);

    _controller.repeat();
  }

  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _userName = prefs.getString('userName') ?? "User Undefined";
        _userAge = prefs.getString('userAge') ?? "";
        _userGender = prefs.getString('userGender') ?? "";
        _isLoadingProfile = false;
      });
    }
  }

  Future<void> _saveProfileData(String name, String age, String gender) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userName', name.isEmpty ? "User Undefined" : name);
    await prefs.setString('userAge', age);
    await prefs.setString('userGender', gender);

    if (mounted) {
      setState(() {
        _userName = name.isEmpty ? "User Undefined" : name;
        _userAge = age;
        _userGender = gender;
      });
    }
  }

  void _showEditProfileDialog() {
    final nameController = TextEditingController(text: _userName == "User Undefined" ? "" : _userName);
    final ageController = TextEditingController(text: _userAge);
    String? genderSelection = _userGender.isNotEmpty ? _userGender : null;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Edit Profile"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: "Name", hintText: "Enter your name"),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: ageController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "Age", hintText: "e.g. 25"),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: genderSelection,
                      hint: const Text("Select Gender"),
                      items: ['Male', 'Female', 'Other'].map((String val) {
                        return DropdownMenuItem(value: val, child: Text(val));
                      }).toList(),
                      onChanged: (val) {
                        setDialogState(() {
                          genderSelection = val;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF7A29)),
                  onPressed: () {
                    _saveProfileData(nameController.text, ageController.text, genderSelection ?? "Other");
                    Navigator.pop(context);
                  },
                  child: const Text("Save", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      body: Stack(
        children: [
          Positioned(
            top: -50, right: -50,
            child: Container(
              width: 200, height: 200,
              decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFF7A29).withOpacity(0.05)),
            ),
          ),
          Positioned(
            top: 100, left: -30,
            child: Container(
              width: 100, height: 100,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.blueAccent.withOpacity(0.05)),
            ),
          ),

          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.only(top: 20.0, left: 24.0, right: 24.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: _showEditProfileDialog,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Made by chaitanya srivastava", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFFF7A29))),
                            const SizedBox(height: 2),
                            _isLoadingProfile
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                : Text(
                                "Hi, ${_userName.split(' ')[0]}!",
                                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xFF1C1C1C), letterSpacing: -0.5)
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                                const SizedBox(width: 6),
                                Text(
                                    _userAge.isNotEmpty ? "Age: $_userAge • Ready" : "Tap to Setup Profile",
                                    style: const TextStyle(fontSize: 14, color: Colors.grey)
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _showEditProfileDialog,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFFF7A29), width: 2)),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: Colors.white,
                            child: _userName == "User Undefined"
                                ? const Icon(Icons.person_add, color: Colors.grey)
                                : Text(_userName[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1C1C1C))),
                          ),
                        ),
                      )
                    ],
                  ),
                ),

                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: 100, left: 0, right: 0, height: 100,
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            return CustomPaint(
                              painter: BackgroundWavePainter(_controller.value),
                              size: Size.infinite,
                            );
                          },
                        ),
                      ),

                      Positioned(
                        top: 10,
                        left: 0,
                        right: 0,
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _scaleAnimation.value,
                              child: Container(
                                width: 300,
                                height: 300,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFF7A29).withOpacity(0.25),
                                      blurRadius: _shadowAnimation.value * 2.5,
                                      spreadRadius: 15,
                                      offset: const Offset(0, 15),
                                    )
                                  ],
                                ),
                                child: Image.asset(
                                  'assets/images/Heart2.png', // Ensure this exists!
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Center(child: Icon(Icons.favorite, size: 100, color: Colors.redAccent));
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      Positioned(
                        top: 320,
                        left: 4,
                        right: 4,
                        child: Column(
                          children: [
                            Container(
                              height: 120,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 12,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: Image.asset(
                                        'assets/images/Medicoletest.png', // Ensure this exists!
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey[300], child: const Icon(Icons.watch)),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 0, left: 0, right: 0,
                                      child: Container(
                                        height: 60,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: [Colors.black.withOpacity(0.6), Colors.transparent],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const Positioned(
                                      bottom: 12,
                                      left: 16,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "Medico Healthcare",
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                          Text(
                                            "Always with you",
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      Positioned(
                        bottom: 49,
                        left: 20,
                        right: 20,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: _buildGlassCard("Live ECG", "95", "bpm", true, Icons.monitor_heart, context)),
                                const SizedBox(width: 12),
                                Expanded(child: _buildGlassCard("Variability", "86", "ms", false, Icons.graphic_eq, context)),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 5))
                                ],
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _buildActionBtn(
                                        "Real-time Data",
                                        Icons.wifi_tethering,
                                        Colors.blueAccent,
                                            () { /* Add Real-time logic here */ }
                                    ),
                                  ),
                                  Container(width: 1, height: 15, color: Colors.grey[200]),
                                  Expanded(
                                    child: _buildActionBtn(
                                        "Data Logs",
                                        Icons.history_rounded,
                                        const Color(0xFFFF7A29),
                                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => SummaryPage()))
                                    ),
                                  ),
                                ],
                              ),
                            )
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.only(left: 24, right: 24, bottom: 18),
              height: 50,
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1C),
                borderRadius: BorderRadius.circular(35),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildNavIcon(Icons.grid_view_rounded, false, () {
                    // Navigate to ECG Page
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const EcgRecordingPage()));
                  }),
                  _buildNavIcon(Icons.favorite_rounded, true, () {}),
                  _buildNavIcon(Icons.bar_chart_rounded, false, () {
                    // Navigate to Summary Page
                    Navigator.push(context, MaterialPageRoute(builder: (_) => SummaryPage()));
                  }),
                  _buildNavIcon(Icons.settings_rounded, false, () {
                    _showEditProfileDialog();
                  }),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildActionBtn(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        color: Colors.transparent,
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1C1C1C))),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassCard(String title, String value, String unit, bool isLive, IconData icon, BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (isLive) Navigator.push(context, MaterialPageRoute(builder: (_) => const EcgRecordingPage()));
      },
      child: Container(
        height: 150,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 20, color: Colors.grey[400]),
                if (isLive)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFFFF7A29).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                    child: const Text("LIVE", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFFFF7A29))),
                  )
              ],
            ),
            const Spacer(),
            Text(title, style: TextStyle(fontSize: 13, color: Colors.grey[500], fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(value, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF1C1C1C), height: 1.0)),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Text(unit, style: TextStyle(fontSize: 13, color: Colors.grey[400], fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (isLive)
              SizedBox(height: 20, width: double.infinity, child: CustomPaint(painter: MiniWavePainter()))
            else
              Container(
                height: 4,
                width: 40,
                decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(2)),
                child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: 0.7, child: Container(decoration: BoxDecoration(color: Colors.blueAccent, borderRadius: BorderRadius.circular(2)))),
              )
          ],
        ),
      ),
    );
  }

  Widget _buildNavIcon(IconData icon, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: isActive
            ? const BoxDecoration(
          color: Color(0xFFFF7A29),
          shape: BoxShape.circle,
        )
            : null,
        child: Icon(
          icon,
          color: isActive ? Colors.white : Colors.grey,
          size: 24,
        ),
      ),
    );
  }
}

class BackgroundWavePainter extends CustomPainter {
  final double progress;
  BackgroundWavePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFF7A29).withOpacity(0.15)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, size.height / 2);

    double width = size.width;
    for (double x = 0; x <= width; x++) {
      double shiftX = x + (progress * width);
      double y = size.height / 2 + math.sin((shiftX / width) * 4 * math.pi) * 20;
      path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant BackgroundWavePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class MiniWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFFF7A29)..strokeWidth = 2..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final path = Path();
    path.moveTo(0, size.height * 0.5);
    path.lineTo(size.width * 0.2, size.height * 0.5);
    path.lineTo(size.width * 0.3, size.height * 0.1);
    path.lineTo(size.width * 0.4, size.height * 0.9);
    path.lineTo(size.width * 0.5, size.height * 0.5);
    path.lineTo(size.width, size.height * 0.5);
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(old) => false;
}