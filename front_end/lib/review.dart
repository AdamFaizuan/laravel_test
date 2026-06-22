import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({Key? key}) : super(key: key);

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  String selectedMonth = '01';
  List<Map<String, dynamic>> dailyData = [];

  final List<Map<String, String>> months = [
    {'num': '01', 'name': 'January'},
    {'num': '02', 'name': 'February'},
    {'num': '03', 'name': 'March'},
    {'num': '04', 'name': 'April'},
    {'num': '05', 'name': 'May'},
    {'num': '06', 'name': 'June'},
    {'num': '07', 'name': 'July'},
    {'num': '08', 'name': 'August'},
    {'num': '09', 'name': 'September'},
    {'num': '10', 'name': 'October'},
    {'num': '11', 'name': 'November'},
    {'num': '12', 'name': 'December'},
  ];

  @override
  void initState() {
    super.initState();
    fetchStockSummary();
  }

  Future<void> fetchStockSummary() async {
    final response = await http.get(
      Uri.parse(
        'http://localhost:5000/stock_summary_daily?month=$selectedMonth',
      ),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse["success"] == true) {
        setState(() {
          dailyData = List<Map<String, dynamic>>.from(jsonResponse["data"]);
        });
      }
    }
  }

  Widget buildMonthDropdown() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: DropdownButtonFormField<String>(
        value: selectedMonth,
        decoration: const InputDecoration(
          labelText: "Select Month",
          border: OutlineInputBorder(),
        ),
        items:
            months.map((m) {
              return DropdownMenuItem(value: m['num'], child: Text(m['name']!));
            }).toList(),
        onChanged: (val) {
          if (val != null) {
            setState(() {
              selectedMonth = val;
            });
            fetchStockSummary();
          }
        },
      ),
    );
  }

  Widget buildBarChart() {
    if (dailyData.isEmpty) {
      return const Center(child: Text("No data available"));
    }

    double maxYValue = dailyData.fold<double>(
      0,
      (prev, e) => [
        prev,
        (e['in'] ?? 0).toDouble(),
        (e['out'] ?? 0).toDouble(),
      ].reduce((a, b) => a > b ? a : b),
    );

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxYValue + (maxYValue * 0.2),
        barGroups:
            dailyData.map((d) {
              int day = int.parse(d['date'].split('-')[2]);
              return BarChartGroupData(
                x: day,
                barRods: [
                  BarChartRodData(
                    toY: (d['in'] ?? 0).toDouble(),
                    color: Colors.green,
                    width: 6,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  BarChartRodData(
                    toY: (d['out'] ?? 0).toDouble(),
                    color: Colors.red,
                    width: 6,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ],
                barsSpace: 2,
              );
            }).toList(),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${value.toInt()}/${selectedMonth}',
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                if (value == 0) return const Text("0");
                if (value >= 1000) {
                  return Text("${(value / 1000).toStringAsFixed(0)}K");
                }
                return Text(value.toInt().toString());
              },
            ),
          ),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(show: true),
        borderData: FlBorderData(show: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: true,
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Image.asset("assets/Logo2.png", height: 95),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                    child: Image.asset('assets/banner.jpg', fit: BoxFit.cover),
                  ),
                ),
                Container(
                  height: 200,
                  width: double.infinity,
                  color: Colors.black.withOpacity(0.3),
                ),
                const Text(
                  'Stock Summary',
                  style: TextStyle(
                    fontSize: 35,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            buildMonthDropdown(),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Card(
                elevation: 5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                color: Colors.grey[300],
                child: SizedBox(
                  height: 300,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: buildBarChart(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
