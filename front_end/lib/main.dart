import 'dart:ui';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:qr/dashboard.dart';
import 'package:qr/drawer.dart';
import 'package:qr/login.dart';
import 'package:qr/detail.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  SharedPreferences prefs = await SharedPreferences.getInstance();
  String? email = prefs.getString('email');

  runApp(MyApp(isLoggedIn: email != null));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: isLoggedIn ? const MainP(initialIndex: 0) : const Login(),
    );
  }
}

class MainP extends StatefulWidget {
  final int initialIndex;
  const MainP({super.key, this.initialIndex = 0});

  @override
  _MainPState createState() => _MainPState();
}

class _MainPState extends State<MainP> {
  late int _selectedIndex;

  final List<Widget> _pages = [const HomePage(), const DashboardPage()];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  void _onItemTapped(int index) {
    if (index >= 0 && index < _pages.length) {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Image.asset("assets/Logo2.png", height: 95),
      ),
      backgroundColor: Colors.white,
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.blue[900],
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white70,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home Page"),
          BottomNavigationBarItem(
            icon: Icon(Icons.space_dashboard),
            label: "Dashboard",
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _isDetected = false;

  Future<void> _scanQRCode(BuildContext parentContext) async {
    showDialog(
      context: parentContext,
      builder:
          (dialogContext) => AlertDialog(
            content: SizedBox(
              width: 300,
              height: 300,
              child: MobileScanner(
                onDetect: (barcodeCapture) async {
                  if (_isDetected) return;
                  final barcode = barcodeCapture.barcodes.first;

                  if (barcode.rawValue != null) {
                    final scannedValue = barcode.rawValue!;
                    _isDetected = true;

                    Navigator.of(dialogContext).pop();

                    final response = await http.post(
                      Uri.parse('http://localhost:5000/get_item_by_qr'),
                      headers: {'Content-Type': 'application/json'},
                      body: jsonEncode({'qr_data': scannedValue}),
                    );

                    if (!mounted) return;

                    final result = jsonDecode(response.body);
                    if (response.statusCode == 200 && result['success']) {
                      final item = result['item'];

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;
                        Navigator.push(
                          parentContext,
                          MaterialPageRoute(
                            builder:
                                (context) => DetailPage(
                                  item: {
                                    "item_name": item["item_name"] ?? "-",
                                    "actual_total":
                                        item["actual_total"]?.toString() ?? "-",
                                  },
                                ),
                          ),
                        );
                      });
                    } else {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          const SnackBar(
                            content: Text("Item not found in database."),
                          ),
                        );
                      });
                    }
                  }
                },
              ),
            ),
          ),
    ).then((_) {
      _isDetected = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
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
              'E-Stock',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            onPressed: () => _scanQRCode(context),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text("Scan QR code"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue[800],
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              textStyle: const TextStyle(fontSize: 18),
            ),
          ),
        ),
      ],
    );
  }
}
