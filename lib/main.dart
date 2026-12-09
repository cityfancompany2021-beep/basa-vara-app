import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Basa Vara',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const MainHome(),
    );
  }
}

class Tenant {
  String name, phone, property, roomNo;
  double rent;
  Tenant({required this.name, required this.phone, required this.property, required this.roomNo, required this.rent});
}

class MainHome extends StatefulWidget {
  const MainHome({super.key});
  @override
  State<MainHome> createState() => _MainHomeState();
}

class _MainHomeState extends State<MainHome> {
  List<Tenant> tenants = [];
  double totalCollected = 50000;
  String? photo;
  int index = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      tenants = [
        Tenant(name: 'Rahim Uddin', phone: '01711111111', property: 'Mirpur', roomNo: '101', rent: 12000),
        Tenant(name: 'Karim Sheikh', phone: '01822222222', property: 'Uttara', roomNo: '202', rent: 15000),
      ];
    });
  }

  Future<void> _call(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _makeReceipt(Tenant t) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(child: pw.Text('BASA VARA RECEIPT', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800))),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 2),
              pw.SizedBox(height: 8),
              pw.Text('Name: ${t.name}', style: pw.TextStyle(fontSize: 14)),
              pw.Text('Phone: ${t.phone}', style: pw.TextStyle(fontSize: 14)),
              pw.Text('Property: ${t.property} - Room ${t.roomNo}', style: pw.TextStyle(fontSize: 14)),
              pw.SizedBox(height: 12),
              pw.Container(
                width: double.infinity,
                padding: pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(color: PdfColors.green100, borderRadius: pw.BorderRadius.circular(8)),
                child: pw.Center(child: pw.Text('Total Paid: Tk ${t.rent.toStringAsFixed(0)}', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold))),
              ),
              pw.SizedBox(height: 20),
              pw.Text('Thank you! Please keep this receipt.', style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
            ],
          );
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save(), name: 'Receipt.pdf');
  }

  BarChartGroupData _bar(int x, double y) {
    return BarChartGroupData(x: x, barRods: [BarChartRodData(toY: y, color: Colors.blue)]);
  }

  Widget _homeTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('This Month Collection', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Tk ${totalCollected.toStringAsFixed(0)}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.green)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 180,
                  child: BarChart(
                    BarChartData(
                      barGroups: [_bar(0, 40000), _bar(1, 45000), _bar(2, 38000), _bar(3, 50000), _bar(4, totalCollected)],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Tenants', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...tenants.map((t) {
          return Card(
            child: ListTile(
              leading: CircleAvatar(child: Text(t.name[0])),
              title: Text(t.name),
              subtitle: Text('${t.property} - Room ${t.roomNo} | Tk ${t.rent.toStringAsFixed(0)}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(icon: const Icon(Icons.call, color: Colors.green), onPressed: () => _call(t.phone)),
                  IconButton(icon: const Icon(Icons.receipt, color: Colors.blue), onPressed: () => _makeReceipt(t)),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _profileTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () async {
              var img = await ImagePicker().pickImage(source: ImageSource.gallery);
              if (img != null) setState(() => photo = img.path);
            },
            child: CircleAvatar(
              radius: 50,
              backgroundImage: photo != null ? FileImage(File(photo!)) : null,
              child: photo == null ? const Icon(Icons.camera_alt, size: 40) : null,
            ),
          ),
          const SizedBox(height: 16),
          const Text('Basa Vara App', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const Text('House Rent Management - Bangladesh'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Basa Vara - বাসা ভাড়া'), backgroundColor: Colors.blue),
      body: index == 0 ? _homeTab() : _profileTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (v) => setState(() => index = v),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _makeReceipt(tenants.isNotEmpty ? tenants[0] : Tenant(name: 'Test', phone: '01700', property: 'Dhaka', roomNo: '1', rent: 10000)),
        child: const Icon(Icons.receipt),
      ),
    );
  }
}
