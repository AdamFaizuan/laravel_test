import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:ui';
import 'package:qr/main.dart';

class Take extends StatefulWidget {
  final Map<String, dynamic> item;

  const Take({Key? key, required this.item}) : super(key: key);

  @override
  State<Take> createState() => _TakeState();
}

class _TakeState extends State<Take> {
  int selectedJumlah = 0;
  bool isError = false;
  List<int> presetJumlah = [10, 20, 30, 40, 50, 100, 200, 300, 400, 500];

  @override
  void initState() {
    super.initState();
    selectedJumlah = presetJumlah.first;
  }

  Future<void> hantarAmbilItem(String remark) async {
    final prefs = await SharedPreferences.getInstance();
    final staffId = prefs.getString('staff_id');

    if (staffId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Staff ID not found. Please log in again."),
        ),
      );
      return;
    }

    final actualTotal =
        int.tryParse(widget.item['actual_total'].toString()) ?? 0;
    final minItem =
        int.tryParse(widget.item['min_item']?.toString() ?? '0') ?? 0;

    if (selectedJumlah > actualTotal) {
      showErrorDialog("Amount exceeds available stock.");
      return;
    }

    if ((actualTotal - selectedJumlah) < minItem) {
      showErrorDialog("Must have balance more than: $minItem");
      return;
    }

    final url = Uri.parse("http://localhost:5000/update_item_stock");
    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: json.encode({
        "item_name": widget.item['item_name'],
        "jumlah_ambil": selectedJumlah,
        "remark": remark,
        "staff_id": staffId,
      }),
    );

    final data = json.decode(response.body);
    if (data['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Successfully took $selectedJumlah item(s)!")),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainP(initialIndex: 1)),
        (Route<dynamic> route) => false,
      );
    } else {
      showErrorDialog(data['message'] ?? "Failed");
    }
  }

  void showErrorDialog(String message) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Error"),
            content: Text(message),
            actions: [
              TextButton(
                child: const Text("OK"),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
    );
  }

  void showRemarkDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Choose the purpose of take out"),
          content: const Text("Please Choose either Production or Reject"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                hantarAmbilItem("Production");
              },
              child: const Text("Production"),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                hantarAmbilItem("Reject");
              },
              child: const Text("Reject"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final actualTotal =
        int.tryParse(widget.item['actual_total'].toString()) ?? 0;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Image.asset("assets/Logo2.png", height: 95),
      ),
      backgroundColor: Colors.white,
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
                  'Take Item',
                  style: TextStyle(
                    fontSize: 35,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            DetailRow(
              label: "Product Name",
              value: widget.item['item_name'] ?? "-",
            ),
            DetailRow(
              label: "Actual Total",
              value: widget.item['actual_total']?.toString() ?? "-",
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Choose Quantity (Polybox):",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children:
                        presetJumlah.map((jumlah) {
                          return ChoiceChip(
                            label: Text(jumlah.toString()),
                            selected: selectedJumlah == jumlah,
                            onSelected:
                                (_) => setState(() => selectedJumlah = jumlah),
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: () {
                          setState(() {
                            if (selectedJumlah > 1) selectedJumlah--;
                          });
                        },
                      ),
                      Text(
                        '$selectedJumlah item(s)',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          setState(() {
                            if (selectedJumlah < actualTotal) selectedJumlah++;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 15,
                ),
              ),
              onPressed: selectedJumlah > 0 ? showRemarkDialog : null,
              child: const Text(
                "Submit",
                style: TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const DetailRow({required this.label, required this.value, super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(
              "$label:",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 16))),
        ],
      ),
    );
  }
}
