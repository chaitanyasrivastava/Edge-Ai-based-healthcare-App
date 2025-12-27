import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key});

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  // Variables to hold loaded data
  String _diagnosis = "--";
  String _suggestion = "--";
  String _finalBpm = "0";
  String _finalTemp = "0";
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchLastPrediction();
  }

  Future<void> _fetchLastPrediction() async {
    try {
      // Get the last 1 result from Firebase
      final snapshot = await _dbRef.child('prediction_results').limitToLast(1).get();

      if (snapshot.exists) {
        final dataMap = snapshot.value as Map<dynamic, dynamic>;
        final key = dataMap.keys.first;
        final data = Map<String, dynamic>.from(dataMap[key]);

        if (mounted) {
          setState(() {
            _diagnosis = data['diagnosis'] ?? "Unknown";
            _suggestion = data['suggestion'] ?? "No suggestion available.";
            _finalBpm = data['final_bpm']?.toString() ?? "0";

            var tempVal = data['final_temp'];
            _finalTemp = (tempVal is num) ? tempVal.toStringAsFixed(1) : (tempVal?.toString() ?? "0");

            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Health Summary"),
        backgroundColor: const Color(0xFF009688), // Medical Teal
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF009688)))
          : Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCard("Diagnosis", _diagnosis, Icons.health_and_safety, Colors.teal),
            const SizedBox(height: 15),
            _buildCard("Suggestion", _suggestion, Icons.info_outline, Colors.orange),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(child: _buildCard("BPM", _finalBpm, Icons.favorite, Colors.red)),
                const SizedBox(width: 15),
                Expanded(child: _buildCard("Temp", "$_finalTemp °C", Icons.thermostat, Colors.blue)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}