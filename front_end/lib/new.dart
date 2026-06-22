import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'package:qr/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class NewPage extends StatefulWidget {
  const NewPage({Key? key}) : super(key: key);

  @override
  State<NewPage> createState() => _NewPageState();
}

class _NewPageState extends State<NewPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _itemNameController = TextEditingController();
  final TextEditingController _minItemController = TextEditingController();
  final TextEditingController _maxItemController = TextEditingController();
  final TextEditingController _actualTotalController = TextEditingController();
  final TextEditingController _qrCodeController = TextEditingController();
  bool _isDetected = false;
  bool _submitted = false;

  Future<void> submitNewItem() async {
    setState(() {
      _submitted = true;
    });

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all the required fields.')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final staffIdString = prefs.getString("staff_id");
    final staffId = int.tryParse(staffIdString ?? '');

    final itemName = _itemNameController.text.trim();
    final minItem = _minItemController.text.trim();
    final maxItem = _maxItemController.text.trim();
    final actualTotal = _actualTotalController.text.trim();
    final qrCode = _qrCodeController.text.trim();

    if (qrCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please scan QR code first.")),
      );
      return;
    }

    try {
      final int min = int.tryParse(minItem) ?? -1;
      final int max = int.tryParse(maxItem) ?? -1;
      final int total = int.tryParse(actualTotal) ?? -1;

      if (min < 0 || max < 0 || total < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Min/Max/Total must be number.")),
        );
        return;
      }

      final url = Uri.parse('http://localhost:5000/add_new_item');
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "item_name": itemName,
          "min_item": min,
          "max_item": max,
          "total_item": total,
          "qr_data": qrCode,
          "staff_id": staffId,
        }),
      );

      final data = jsonDecode(response.body);

      if (data['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Item successfully added!")),
        );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainP(initialIndex: 1)),
          (Route<dynamic> route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Fail to add item.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error when delivering data.")),
      );
    }
  }

  void _scanQRCode() async {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            content: SizedBox(
              width: 300,
              height: 300,
              child: MobileScanner(
                onDetect: (barcodeCapture) {
                  if (_isDetected) return;
                  final barcode = barcodeCapture.barcodes.first;
                  if (barcode.rawValue != null) {
                    setState(() {
                      _qrCodeController.text = barcode.rawValue!;
                      _isDetected = true;
                    });
                    Navigator.of(context).pop();
                  }
                },
              ),
            ),
          ),
    ).then((_) => _isDetected = false);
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
      body: Form(
        key: _formKey,
        autovalidateMode:
            _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
        child: SingleChildScrollView(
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
                      child: Image.asset(
                        'assets/banner.jpg',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Container(
                    height: 200,
                    width: double.infinity,
                    color: Colors.black.withOpacity(0.3),
                  ),
                  const Text(
                    'Add New Item',
                    style: TextStyle(
                      fontSize: 35,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              InputRow(
                label: "Product Name",
                controller: _itemNameController,
                submitted: _submitted,
              ),
              InputRow(
                label: "Min Item",
                controller: _minItemController,
                inputType: TextInputType.number,
                submitted: _submitted,
              ),
              InputRow(
                label: "Max Item",
                controller: _maxItemController,
                inputType: TextInputType.number,
                submitted: _submitted,
              ),
              InputRow(
                label: "Actual Total",
                controller: _actualTotalController,
                inputType: TextInputType.number,
                submitted: _submitted,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  children: [
                    IconButton(
                      iconSize: 50,
                      icon: const Icon(
                        Icons.qr_code_scanner,
                        color: Colors.blueAccent,
                      ),
                      onPressed: _scanQRCode,
                    ),
                    Text(
                      _qrCodeController.text.isEmpty
                          ? "Scan QR Code"
                          : "QR Scanned! ✅",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color:
                            _qrCodeController.text.isEmpty
                                ? Colors.black
                                : Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: submitNewItem,
                icon: const Icon(Icons.send, color: Colors.white),
                label: const Text(
                  "Submit",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 5,
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class InputRow extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType inputType;
  final bool submitted;

  const InputRow({
    Key? key,
    required this.label,
    required this.controller,
    this.inputType = TextInputType.text,
    this.submitted = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$label:",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 5),
          TextFormField(
            controller: controller,
            keyboardType: inputType,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              hintText: "Enter $label",
              errorText:
                  submitted && controller.text.trim().isEmpty
                      ? 'Please fill $label'
                      : null,
            ),
          ),
        ],
      ),
    );
  }
}
