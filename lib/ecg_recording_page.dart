import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fl_chart/fl_chart.dart';

class EcgRecordingPage extends StatefulWidget {
  const EcgRecordingPage({Key? key}) : super(key: key);

  @override
  State<EcgRecordingPage> createState() => _EcgRecordingPageState();
}

class _EcgRecordingPageState extends State<EcgRecordingPage> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  // --- Live Data Variables ---
  String _bpm = "--";
  String _temperature = "--";

  // --- Graph Variables ---
  List<FlSpot> _bpmSpots = [];
  double _timeCounter = 0;
  final int _maxGraphPoints = 50;

  // --- Logic Variables ---
  bool _isMeasuring = false;
  bool _isAnalyzing = false;
  bool _showResult = false;
  int _timeLeft = 30;
  Timer? _countDownTimer;

  // --- Prediction Result Variables ---
  Map<String, dynamic> _finalResult = {};

  // --- Input Controllers ---
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _cholesterolController = TextEditingController();
  final TextEditingController _bpController = TextEditingController();

  // --- Wi-Fi Controllers ---
  final TextEditingController _wifiSsidController = TextEditingController();
  final TextEditingController _wifiPassController = TextEditingController();

  String _selectedGender = 'Male';

  // --- Theme Colors ---
  final Color _primaryColor = const Color(0xFF009688); // Medical Teal
  final Color _bgColor = const Color(0xFFF5F7FA);

  @override
  void initState() {
    super.initState();
    _activateListeners();
  }

  @override
  void dispose() {
    _countDownTimer?.cancel();
    _nameController.dispose();
    _ageController.dispose();
    _cholesterolController.dispose();
    _bpController.dispose();
    _wifiSsidController.dispose();
    _wifiPassController.dispose();
    super.dispose();
  }

  // 1. LISTEN: Receive Real Data from Hardware
  void _activateListeners() {
    _dbRef.child('live_readings').onValue.listen((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data != null) {
        final newBpm = data['bpm'];
        final newTemp = data['temp'];

        if (mounted) {
          setState(() {
            _bpm = newBpm.toString();
            _temperature = newTemp.toString();
            if (newBpm is num) {
              _updateGraph(newBpm.toDouble());
            }
          });
        }
      }
    });
  }

  void _updateGraph(double val) {
    _timeCounter++;
    _bpmSpots.add(FlSpot(_timeCounter, val));
    if (_bpmSpots.length > _maxGraphPoints) {
      _bpmSpots.removeAt(0);
    }
  }

  // 2. LOGIC: Trigger Device & Start Timer
  void _startHealthPrediction() async {
    if (_nameController.text.isEmpty || _ageController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill in Name and Age")),
      );
      return;
    }

    // Reset UI State
    setState(() {
      _showResult = false;
      _isMeasuring = true;
      _timeLeft = 30;
      _bpmSpots.clear();
      _timeCounter = 0;
    });

    try {
      // A. Create the History Entry (For Record Keeping)
      await _dbRef.child('patient_history').push().set({
        'name': _nameController.text,
        'age': _ageController.text,
        'gender': _selectedGender,
        'cholesterol': _cholesterolController.text,
        'blood_pressure': _bpController.text,
        'timestamp': ServerValue.timestamp,
        'status': 'measuring_started',
      });

      // B. DIRECT DEVICE TRIGGER (The Fix)
      // We explicitly set a flag in 'admin' or 'control' to wake the device up.
      // Make sure your Pico W checks: firebase.getBool("admin/start_trigger")
      await _dbRef.child('admin').update({
        'start_trigger': true, // Device should read this, start, then set it to false
        'timestamp': ServerValue.timestamp
      });

      // C. Start Countdown
      _countDownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted) {
          setState(() {
            if (_timeLeft > 0) {
              _timeLeft--;
            } else {
              _finishMeasurement();
            }
          });
        }
      });

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      setState(() => _isMeasuring = false);
    }
  }

  // 3. LOGIC: Fetch Prediction
  void _finishMeasurement() async {
    _countDownTimer?.cancel();

    // Stop the trigger on DB so it doesn't restart automatically
    _dbRef.child('admin').update({'start_trigger': false});

    if (mounted) {
      setState(() {
        _isMeasuring = false;
        _isAnalyzing = true;
      });
    }

    // Wait for hardware to process/upload prediction (4 seconds buffer)
    await Future.delayed(const Duration(seconds: 4));

    try {
      // Fetch the LATEST prediction result
      final snapshot = await _dbRef.child('prediction_results').limitToLast(1).get();

      if (snapshot.exists) {
        final dataMap = snapshot.value as Map<dynamic, dynamic>;
        final latestKey = dataMap.keys.first;
        final resultData = Map<String, dynamic>.from(dataMap[latestKey]);

        if (mounted) {
          setState(() {
            _finalResult = resultData;
            _isAnalyzing = false;
            _showResult = true;
          });
        }
      } else {
        if (mounted) setState(() => _isAnalyzing = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No prediction received.")));
      }
    } catch (e) {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  // 4. LOGIC: Update Wi-Fi
  void _updateWifiConfig() async {
    if (_wifiSsidController.text.isEmpty || _wifiPassController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Enter SSID and Password")));
      return;
    }

    try {
      await _dbRef.child('admin').update({
        'wifi_ssid': _wifiSsidController.text,
        'wifi_password': _wifiPassController.text,
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: Colors.green, content: Text("Wi-Fi Credentials Sent!")),
      );
      _wifiSsidController.clear();
      _wifiPassController.clear();
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: const Text("AI Health Predictor", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- SECTION 1: LIVE MONITOR ---
            _buildMonitorSection(),
            const SizedBox(height: 25),

            // --- SECTION 2: DYNAMIC CONTENT ---
            if (_isMeasuring)
              _buildTimerInstruction()
            else if (_isAnalyzing)
              _buildAnalyzingLoader()
            else if (_showResult)
                _buildResultCard()
              else
                _buildInputForm(),

            const SizedBox(height: 30),
            const Divider(),

            // --- SECTION 3: WI-FI SETTINGS ---
            _buildWifiSettings(),
          ],
        ),
      ),
    );
  }

  // --- WIDGETS ---

  Widget _buildMonitorSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Live ECG Monitor", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: const Text("CONNECTED", style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
              )
            ],
          ),
          const SizedBox(height: 20),
          // Graph
          SizedBox(
            height: 120,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: false),
                titlesData: FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                minY: 40, maxY: 160,
                lineBarsData: [
                  LineChartBarData(
                    spots: _bpmSpots.isEmpty ? [const FlSpot(0, 0)] : _bpmSpots,
                    isCurved: true,
                    color: _primaryColor,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(show: true, color: _primaryColor.withOpacity(0.1)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSensorValue("BPM", _bpm, Icons.favorite, Colors.redAccent),
              Container(width: 1, height: 40, color: Colors.grey[300]),
              _buildSensorValue("TEMP", "$_temperature°C", Icons.thermostat, Colors.orange),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSensorValue(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 5),
            Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87)),
          ],
        ),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildTimerInstruction() {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _primaryColor.withOpacity(0.3), width: 2),
      ),
      child: Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          const Text("Measuring...", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text(
            "$_timeLeft seconds remaining",
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 20),
          const Text("Please keep your finger steady.", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildAnalyzingLoader() {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const CircularProgressIndicator(),
          const SizedBox(height: 15),
          Text("Analyzing Data...", style: TextStyle(fontSize: 18, color: _primaryColor, fontWeight: FontWeight.w600)),
          const Text("Fetching AI prediction from cloud", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    String diagnosis = _finalResult['diagnosis'] ?? "Unknown";
    String suggestion = _finalResult['suggestion'] ?? "No suggestion available.";
    String finalBpm = _finalResult['final_bpm']?.toString() ?? "--";
    String finalTemp = _finalResult['final_temp']?.toString() ?? "--";

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.analytics, color: _primaryColor),
              const SizedBox(width: 10),
              const Text("AI PREDICTION REPORT", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            ],
          ),
          const Divider(height: 30),
          Text("Diagnosis:", style: TextStyle(color: Colors.grey[600])),
          Text(diagnosis, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87)),

          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.orange.withOpacity(0.3))
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.orange),
                const SizedBox(width: 10),
                Expanded(child: Text(suggestion, style: TextStyle(color: Colors.orange[800], fontWeight: FontWeight.w600))),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Avg BPM: $finalBpm", style: const TextStyle(fontWeight: FontWeight.bold)),
              Text("Avg Temp: $finalTemp", style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => setState(() { _showResult = false; _isMeasuring = false; }),
              child: const Text("START NEW TEST"),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildInputForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("New Measurement", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 15),

        TextField(
          controller: _nameController,
          decoration: _inputDecoration("Patient Name", Icons.person),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ageController,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration("Age", Icons.calendar_today),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[400]!),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedGender,
                    isExpanded: true,
                    items: ["Male", "Female", "Other"].map((String val) {
                      return DropdownMenuItem(value: val, child: Text(val));
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedGender = val!),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _cholesterolController,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration("Cholesterol", Icons.fastfood),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _bpController,
                decoration: _inputDecoration("BP (120/80)", Icons.favorite_border),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            onPressed: _startHealthPrediction,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
            ),
            child: const Text("START ANALYSIS", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _buildWifiSettings() {
    return ExpansionTile(
      title: const Text("Device Settings", style: TextStyle(fontWeight: FontWeight.bold)),
      leading: Icon(Icons.settings, color: _primaryColor),
      childrenPadding: const EdgeInsets.all(16),
      children: [
        const Text("Update Wi-Fi Credentials on Device", style: TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 10),
        TextField(
          controller: _wifiSsidController,
          decoration: _inputDecoration("Wi-Fi Name (SSID)", Icons.wifi),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _wifiPassController,
          obscureText: true,
          decoration: _inputDecoration("Wi-Fi Password", Icons.lock),
        ),
        const SizedBox(height: 15),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _updateWifiConfig,
            icon: const Icon(Icons.upload),
            label: const Text("UPDATE DEVICE WI-FI"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueGrey,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20, color: Colors.grey),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: _primaryColor, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      filled: true,
      fillColor: Colors.white,
    );
  }
}