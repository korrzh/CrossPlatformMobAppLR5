import 'dart:async';
import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(NuclearApp());
}

class SensorData {
  final double radiation;
  final double temperature;
  final double generatorLoad;
  final DateTime timestamp;

  SensorData({
    required this.radiation,
    required this.temperature,
    required this.generatorLoad,
    required this.timestamp,
  });
}

class SensorService {
  final _controller = StreamController<SensorData>();
  final _random = Random();
  Timer? _timer;

  Stream<SensorData> get stream => _controller.stream;

  void start() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final data = SensorData(
        radiation: 0.1 + _random.nextDouble() * 0.5,
        temperature: 250 + _random.nextDouble() * 50,
        generatorLoad: 60 + _random.nextDouble() * 40,
        timestamp: DateTime.now(),
      );
      _controller.add(data);
    });
  }

  void stop() {
    _timer?.cancel();
  }

  void dispose() {
    stop();
    _controller.close();
  }
}

class NuclearApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: SensorScreen(),
    );
  }
}

class SensorScreen extends StatefulWidget {
  @override
  _SensorScreenState createState() => _SensorScreenState();
}

class _SensorScreenState extends State<SensorScreen> {
  final service = SensorService();
  final List<SensorData> history = [];
  bool isRunning = true;
  int seconds = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    service.start();
    timer = Timer.periodic(Duration(seconds: 1), (_) {
      setState(() => seconds++);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("☢️ АЕС Моніторинг"), centerTitle: true),
      body: StreamBuilder<SensorData>(
        stream: service.stream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!;

          history.add(data);
          if (history.length > 30) history.removeAt(0);

          if (data.radiation > 0.45) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _showAlert();
            });
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildTimer(),
                _buildCard(
                  "☢️ Радіація",
                  "${data.radiation.toStringAsFixed(2)} мЗв",
                  _getRadiationColor(data.radiation),
                ),
                _buildCard(
                  "🌡 Температура",
                  "${data.temperature.toStringAsFixed(1)} °C",
                  Colors.orange,
                ),
                _buildCard(
                  "⚡ Генератор",
                  "${data.generatorLoad.toStringAsFixed(1)} %",
                  Colors.blue,
                ),
                SizedBox(height: 10),
                _buildStatus(data.radiation),
                SizedBox(height: 20),
                _buildChart(),
                SizedBox(height: 10),
                _buildControls(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTimer() {
    return Text("⏱ Час роботи: $seconds c", style: TextStyle(fontSize: 16));
  }

  Widget _buildCard(String title, String value, Color color) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 500),
      margin: EdgeInsets.symmetric(vertical: 6),
      child: Card(
        child: ListTile(
          title: Text(title),
          trailing: Text(value, style: TextStyle(fontSize: 18, color: color)),
        ),
      ),
    );
  }

  Widget _buildStatus(double radiation) {
    String text;
    Color color;

    if (radiation < 0.3) {
      text = "✅ Норма";
      color = Colors.green;
    } else if (radiation < 0.45) {
      text = "⚠️ Попередження";
      color = Colors.orange;
    } else {
      text = "🚨 НЕБЕЗПЕКА!";
      color = Colors.red;
    }

    return Text(text, style: TextStyle(fontSize: 20, color: color));
  }

  Widget _buildChart() {
    return SizedBox(
      height: 150,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(show: true),
          titlesData: FlTitlesData(show: false),
          borderData: FlBorderData(show: true),
          lineBarsData: [
            LineChartBarData(
              spots: history
                  .asMap()
                  .entries
                  .map((e) => FlSpot(e.key.toDouble(), e.value.radiation))
                  .toList(),
              isCurved: true,
              dotData: FlDotData(show: false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ElevatedButton(
          onPressed: () {
            if (isRunning) {
              service.stop();
              timer?.cancel();
            } else {
              service.start();
              timer = Timer.periodic(Duration(seconds: 1), (_) {
                setState(() => seconds++);
              });
            }
            setState(() => isRunning = !isRunning);
          },
          child: Text(isRunning ? "⏸ Stop" : "▶ Start"),
        ),
      ],
    );
  }

  void _showAlert() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("🚨 АВАРІЯ"),
        content: Text("Рівень радіації перевищено!"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("OK"),
          ),
        ],
      ),
    );
  }

  Color _getRadiationColor(double value) {
    if (value < 0.3) return Colors.green;
    if (value < 0.45) return Colors.orange;
    return Colors.red;
  }

  @override
  void dispose() {
    service.dispose();
    timer?.cancel();
    super.dispose();
  }
}
