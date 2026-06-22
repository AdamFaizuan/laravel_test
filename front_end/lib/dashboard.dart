import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:qr/drawer.dart';
import 'package:qr/new.dart';
import 'package:qr/detail.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({Key? key}) : super(key: key);

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<Map<String, dynamic>> stockData = [];
  List<Map<String, dynamic>> filteredStockData = [];
  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchStockData();
  }

  Future<void> fetchStockData() async {
    final response = await http.get(
      Uri.parse('http://localhost:5000/dashboard'),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse["success"] == true) {
        setState(() {
          stockData = List<Map<String, dynamic>>.from(jsonResponse["data"]);
          filteredStockData = stockData;
        });
      }
    }
  }

  void filterStockData(String query) {
    setState(() {
      filteredStockData =
          stockData
              .where(
                (item) => (item["item_name"] ?? '')
                    .toString()
                    .toLowerCase()
                    .contains(query.toLowerCase()),
              )
              .toList();
    });
  }

  void goToAddItem() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NewPage()),
    ).then((_) => fetchStockData());
  }

  Widget getStatusIcon(String status) {
    switch (status) {
      case 'LOW':
        return const Icon(Icons.close, color: Colors.red, size: 20);
      case 'MODERATE':
        return const Icon(Icons.warning, color: Colors.orange, size: 20);
      case 'FULL':
        return const Icon(Icons.circle, color: Colors.green, size: 16);
      default:
        return const Icon(Icons.help_outline, color: Colors.grey, size: 20);
    }
  }

  Future<bool> _confirmDeleteDialog(String itemName) async {
    return await showDialog<bool>(
          context: context,
          builder:
              (ctx) => AlertDialog(
                title: const Text('Delete Item?'),
                content: Text(
                  'Are you sure want to delete "$itemName"? '
                  'This acton will delete the material data.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
        ) ??
        false;
  }

  Future<bool> _deleteItem(int stockId) async {
    try {
      final resp = await http.delete(
        Uri.parse('http://localhost:5000/delete_stock/$stockId'),
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        if (body['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Item Successfully deleted')),
          );
          await fetchStockData();
          return true;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(body['message'] ?? 'Fail to delete item')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error on server while deleting')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header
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
                  'Dashboard',
                  style: TextStyle(
                    fontSize: 35,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Search + Add Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      onChanged: filterStockData,
                      decoration: const InputDecoration(
                        labelText: "Search",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    height: 48,
                    width: 48,
                    decoration: const BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.add, color: Colors.white),
                      onPressed: goToAddItem,
                      tooltip: "Add Item",
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Table Header
            Container(
              color: Colors.grey[400],
              padding: const EdgeInsets.symmetric(vertical: 12),
              margin: const EdgeInsets.symmetric(horizontal: 25),
              child: const Row(
                children: [
                  Expanded(flex: 3, child: Center(child: Text("Material"))),
                  Expanded(flex: 2, child: Center(child: Text("Min\nItem"))),
                  Expanded(flex: 2, child: Center(child: Text("Max\nItem"))),
                  Expanded(
                    flex: 2,
                    child: Center(child: Text("Actual\nTotal")),
                  ),
                  Expanded(flex: 1, child: Center(child: Text("Status"))),
                ],
              ),
            ),

            // List Data using Card (Swipe to delete + confirm)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredStockData.length,
              itemBuilder: (context, index) {
                final item = filteredStockData[index];

                // Dynamic color based on status
                Color statusColor;
                switch (item["status"]) {
                  case 'FULL':
                    statusColor = Colors.green.withOpacity(0.4);
                    break;
                  case 'MODERATE':
                    statusColor = Colors.yellow.withOpacity(0.4);
                    break;
                  case 'LOW':
                    statusColor = Colors.red.withOpacity(0.4);
                    break;
                  default:
                    statusColor = Colors.grey.withOpacity(0.1);
                }

                final stockId = item['stock_id'] as int?;
                final itemName = (item['item_name'] ?? '-') as String;

                // Kekal UI card asal — cuma dibalut Dismissible untuk swipe
                return Dismissible(
                  key: ValueKey<int>(stockId ?? index),
                  direction: DismissDirection.horizontal,
                  background: Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    color: Colors.red.withOpacity(0.2),
                    child: const Icon(Icons.delete, color: Colors.red),
                  ),
                  secondaryBackground: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    color: Colors.red.withOpacity(0.2),
                    child: const Icon(Icons.delete, color: Colors.red),
                  ),
                  // Popup confirm sebelum delete
                  confirmDismiss: (_) async {
                    if (stockId == null) return false;
                    final confirm = await _confirmDeleteDialog(itemName);
                    if (!confirm) return false;

                    // Cuba delete di backend; jika berjaya, benarkan dismiss
                    final ok = await _deleteItem(stockId);
                    return ok;
                  },
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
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
                      ).then((_) => fetchStockData());
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 6,
                      ),
                      child: Card(
                        color: statusColor,
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 16,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text(
                                  item["item_name"],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  item["min_item"].toString(),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  item["max_item"].toString(),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  item["actual_total"].toString(),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Center(
                                  child: getStatusIcon(item["status"]),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
