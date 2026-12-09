import 'dart:convert';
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

class House {
  String name, address, owner, photo;
  House({required this.name, this.address = '', this.owner = '', this.photo = ''});
  Map<String, dynamic> toMap() => {'name': name, 'address': address, 'owner': owner, 'photo': photo};
  factory House.fromMap(Map<String, dynamic> m) => House(name: m['name'] ?? '', address: m['address'] ?? '', owner: m['owner'] ?? '', photo: m['photo'] ?? '');
}

class Tenant {
  String name, phone, nid, house, floor, flat, roomNo, startDate, endDate, photo;
  double rent, deposit, paid;
  Tenant({required this.name, required this.phone, this.nid = '', required this.house, this.floor = '', this.flat = '', required this.roomNo, required this.rent, this.deposit = 0, this.paid = 0, this.startDate = '', this.endDate = '', this.photo = ''});
  Map<String, dynamic> toMap() => {'name': name, 'phone': phone, 'nid': nid, 'house': house, 'floor': floor, 'flat': flat, 'roomNo': roomNo, 'rent': rent, 'deposit': deposit, 'paid': paid, 'startDate': startDate, 'endDate': endDate, 'photo': photo};
  factory Tenant.fromMap(Map<String, dynamic> m) => Tenant(name: m['name'] ?? '', phone: m['phone'] ?? '', nid: m['nid'] ?? '', house: m['house'] ?? '', floor: m['floor'] ?? '', flat: m['flat'] ?? '', roomNo: m['roomNo'] ?? '', rent: (m['rent'] ?? 0).toDouble(), deposit: (m['deposit'] ?? 0).toDouble(), paid: (m['paid'] ?? 0).toDouble(), startDate: m['startDate'] ?? '', endDate: m['endDate'] ?? '', photo: m['photo'] ?? '');
}

class Payment {
  String tenantName, month, method, date;
  double amount;
  Payment({required this.tenantName, required this.month, required this.method, required this.amount, required this.date});
  Map<String, dynamic> toMap() => {'tenantName': tenantName, 'month': month, 'method': method, 'amount': amount, 'date': date};
  factory Payment.fromMap(Map<String, dynamic> m) => Payment(tenantName: m['tenantName'] ?? '', month: m['month'] ?? '', method: m['method'] ?? '', amount: (m['amount'] ?? 0).toDouble(), date: m['date'] ?? '');
}

class MainHome extends StatefulWidget {
  const MainHome({super.key});
  @override
  State<MainHome> createState() => _MainHomeState();
}

class _MainHomeState extends State<MainHome> {
  List<House> houses = [];
  List<Tenant> tenants = [];
  List<Payment> payments = [];
  List<String> notifications = [];
  int index = 0;
  String search = '';
  String filterHouse = 'সব বাড়ি';
  String selectedMonth = '2026-12';
  bool includeDue = true;
  bool isBangla = true;
  String? profilePhoto;
  String selectedIcon = 'home';

  String t(String bn, String en) => isBangla ? bn : en;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (p.getString('houses') != null) {
      final List l = jsonDecode(p.getString('houses')!);
      houses = l.map((e) => House.fromMap(e)).toList();
    } else {
      houses = [House(name: 'মিরপুর বাড়ি', address: 'মিরপুর-10, ঢাকা', owner: 'আপনি'), House(name: 'উত্তরা বাড়ি', address: 'উত্তরা, ঢাকা', owner: 'আপনি')];
    }
    if (p.getString('tenants') != null) {
      final List l = jsonDecode(p.getString('tenants')!);
      tenants = l.map((e) => Tenant.fromMap(e)).toList();
    } else {
      tenants = [
        Tenant(name: 'Rahim Uddin', phone: '01711111111', nid: '1234567890', house: 'মিরপুর বাড়ি', floor: '2', flat: '2A', roomNo: '101', rent: 12000, deposit: 24000, paid: 12000, startDate: '2026-01-01', endDate: '2026-12-31'),
        Tenant(name: 'Karim Sheikh', phone: '01822222222', nid: '9876543210', house: 'উত্তরা বাড়ি', floor: '3', flat: '3B', roomNo: '202', rent: 15000, deposit: 30000, paid: 5000, startDate: '2026-02-01', endDate: '2027-01-31'),
      ];
    }
    if (p.getString('payments') != null) {
      final List l = jsonDecode(p.getString('payments')!);
      payments = l.map((e) => Payment.fromMap(e)).toList();
    }
    profilePhoto = p.getString('profilePhoto');
    isBangla = p.getBool('isBangla') ?? true;
    selectedIcon = p.getString('icon') ?? 'home';
    _refreshNotifications();
    setState(() {});
  }

  Future<void> _saveAll() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('houses', jsonEncode(houses.map((e) => e.toMap()).toList()));
    await p.setString('tenants', jsonEncode(tenants.map((e) => e.toMap()).toList()));
    await p.setString('payments', jsonEncode(payments.map((e) => e.toMap()).toList()));
    await p.setBool('isBangla', isBangla);
    if (profilePhoto != null) await p.setString('profilePhoto', profilePhoto!);
    await p.setString('icon', selectedIcon);
  }

  void _refreshNotifications() {
    notifications.clear();
    for (var tn in tenants) {
      double due = tn.rent - tn.paid;
      if (due > 0) notifications.add('${tn.name} - ${due.toStringAsFixed(0)} ${t('টাকা বাকি', 'Tk due')}');
    }
    for (var pay in payments.take(3)) {
      notifications.add('${pay.tenantName} ${pay.amount.toStringAsFixed(0)} ${t('টাকা দিয়েছে', 'paid')}');
    }
  }

  double get totalRent => tenants.fold(0, (a, b) => a + b.rent);
  double get totalCollected => tenants.fold(0, (a, b) => a + b.paid);
  double get totalDue => totalRent - totalCollected;

  Future<void> _call(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _whatsapp(String phone, String msg) async {
    String ph = phone.replaceAll('+', '').replaceAll(' ', '');
    if (ph.startsWith('0')) ph = '880${ph.substring(1)}';
    final uri = Uri.parse('https://wa.me/$ph?text=${Uri.encodeComponent(msg)}');
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _makeReceipt(Tenant tn, double amount, String method) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(220, 420),
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(child: pw.Text(t('বাসা ভাড়া হিসাব', 'BASA VARA'), style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800))),
              pw.Center(child: pw.Text(t('ভাড়া রসিদ', 'Rent Receipt'), style: pw.TextStyle(fontSize: 13))),
              pw.Divider(thickness: 1.5),
              pw.SizedBox(height: 6),
              pw.Text('${t('নাম', 'Name')}: ${tn.name}', style: pw.TextStyle(fontSize: 12)),
              pw.Text('${t('ফোন', 'Phone')}: ${tn.phone}', style: pw.TextStyle(fontSize: 12)),
              pw.Text('${t('বাড়ি', 'House')}: ${tn.house}', style: pw.TextStyle(fontSize: 12)),
              pw.Text('${t('ফ্ল্যাট', 'Flat')}: ${tn.floor} - ${tn.flat} - ${t('রুম', 'Room')} ${tn.roomNo}', style: pw.TextStyle(fontSize: 12)),
              pw.Text('${t('মাস', 'Month')}: $selectedMonth', style: pw.TextStyle(fontSize: 12)),
              pw.Text('${t('পেমেন্ট', 'Payment')}: $method', style: pw.TextStyle(fontSize: 12)),
              pw.Text('${t('তারিখ', 'Date')}: ${DateTime.now().toString().substring(0, 10)}', style: pw.TextStyle(fontSize: 12)),
              pw.Divider(),
              pw.Text('${t('মাসিক ভাড়া', 'Monthly Rent')}: Tk ${tn.rent.toStringAsFixed(0)}', style: pw.TextStyle(fontSize: 12)),
              pw.Text('${t('এই মাসে আদায়', 'Collected')}: Tk ${amount.toStringAsFixed(0)}', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
              pw.Text('${t('বাকি', 'Due')}: Tk ${(tn.rent - tn.paid).toStringAsFixed(0)}', style: pw.TextStyle(fontSize: 12)),
              pw.SizedBox(height: 10),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(color: PdfColors.green100, borderRadius: pw.BorderRadius.circular(6)),
                child: pw.Center(child: pw.Text('${t('মোট পরিশোধিত', 'Total Paid')}: Tk ${amount.toStringAsFixed(0)}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold))),
              ),
              pw.SizedBox(height: 12),
              pw.Center(child: pw.Text(t('ধন্যবাদ!', 'Thank you!'), style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700))),
            ],
          );
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (PdfPageFormat f) async => pdf.save(), name: 'Receipt.pdf');
  }

  void _showHouseDialog({House? old, int? idx}) {
    final n = TextEditingController(text: old?.name ?? '');
    final a = TextEditingController(text: old?.address ?? '');
    final o = TextEditingController(text: old?.owner ?? '');
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('নতুন বাড়ি যোগ করো', 'Add New House')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: n, decoration: InputDecoration(labelText: t('বাড়ির নাম', 'House Name'))),
            TextField(controller: a, decoration: InputDecoration(labelText: t('ঠিকানা', 'Address'))),
            TextField(controller: o, decoration: InputDecoration(labelText: t('মালিকের নাম', 'Owner Name'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(t('বাতিল', 'Cancel'))),
          ElevatedButton(
            onPressed: () {
              if (n.text.isEmpty) return;
              final h = House(name: n.text, address: a.text, owner: o.text);
              setState(() {
                if (idx == null) {
                  houses.add(h);
                } else {
                  houses[idx] = h;
                }
              });
              _saveAll();
              Navigator.pop(c);
            },
            child: Text(t('সেভ করো', 'Save')),
          ),
        ],
      ),
    );
  }

  void _showTenantDialog({Tenant? old, int? idx}) {
    final nameC = TextEditingController(text: old?.name ?? '');
    final phoneC = TextEditingController(text: old?.phone ?? '');
    final nidC = TextEditingController(text: old?.nid ?? '');
    final floorC = TextEditingController(text: old?.floor ?? '');
    final flatC = TextEditingController(text: old?.flat ?? '');
    final roomC = TextEditingController(text: old?.roomNo ?? '');
    final rentC = TextEditingController(text: old != null ? old.rent.toStringAsFixed(0) : '');
    final depC = TextEditingController(text: old != null ? old.deposit.toStringAsFixed(0) : '');
    String selHouse = old?.house ?? (houses.isNotEmpty ? houses[0].name : '');
    String photo = old?.photo ?? '';

    showDialog(
      context: context,
      builder: (c) {
        return StatefulBuilder(
          builder: (c2, setD) {
            return AlertDialog(
              title: Text(old == null ? t('নতুন ভাড়াটে', 'New Tenant') : t('এডিট করো', 'Edit')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final img = await ImagePicker().pickImage(source: ImageSource.gallery);
                        if (img != null) setD(() => photo = img.path);
                      },
                      child: CircleAvatar(radius: 35, backgroundImage: photo.isNotEmpty ? FileImage(File(photo)) : null, child: photo.isEmpty ? const Icon(Icons.camera_alt) : null),
                    ),
                    const SizedBox(height: 8),
                    DropdownButton<String>(
                      value: selHouse,
                      isExpanded: true,
                      items: houses.map((h) => DropdownMenuItem(value: h.name, child: Text(h.name))).toList(),
                      onChanged: (v) => setD(() => selHouse = v!),
                    ),
                    TextField(controller: nameC, decoration: InputDecoration(labelText: t('নাম *', 'Name *'))),
                    TextField(controller: phoneC, decoration: InputDecoration(labelText: t('ফোন *', 'Phone *')), keyboardType: TextInputType.phone),
                    TextField(controller: nidC, decoration: const InputDecoration(labelText: 'NID')),
                    TextField(controller: floorC, decoration: InputDecoration(labelText: t('ফ্লোর নং', 'Floor No'))),
                    TextField(controller: flatC, decoration: InputDecoration(labelText: t('ফ্ল্যাট নং', 'Flat No'))),
                    TextField(controller: roomC, decoration: InputDecoration(labelText: t('রুম নং', 'Room No'))),
                    TextField(controller: rentC, decoration: InputDecoration(labelText: t('মাসিক ভাড়া', 'Monthly Rent')), keyboardType: TextInputType.number),
                    TextField(controller: depC, decoration: InputDecoration(labelText: t('জামানত', 'Deposit')), keyboardType: TextInputType.number),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c), child: Text(t('বাতিল', 'Cancel'))),
                ElevatedButton(
                  onPressed: () {
                    if (nameC.text.isEmpty) return;
                    final tn = Tenant(name: nameC.text, phone: phoneC.text, nid: nidC.text, house: selHouse, floor: floorC.text, flat: flatC.text, roomNo: roomC.text, rent: double.tryParse(rentC.text) ?? 0, deposit: double.tryParse(depC.text) ?? 0, paid: old?.paid ?? 0, photo: photo, startDate: old?.startDate ?? '', endDate: old?.endDate ?? '');
                    setState(() {
                      if (idx == null) {
                        tenants.add(tn);
                      } else {
                        tenants[idx] = tn;
                      }
                    });
                    _refreshNotifications();
                    _saveAll();
                    Navigator.pop(c);
                  },
                  child: Text(t('সেভ করো', 'Save')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showPaymentDialog(Tenant tn, int idx) {
    final amtC = TextEditingController();
    String method = 'Cash';
    String month = selectedMonth;
    showDialog(
      context: context,
      builder: (c) {
        return StatefulBuilder(
          builder: (c2, setD) {
            return AlertDialog(
              title: Text('${t('পেমেন্ট', 'Payment')} - ${tn.name}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${t('ভাড়া', 'Rent')}: Tk ${tn.rent.toStringAsFixed(0)} | ${t('জমা', 'Paid')}: Tk ${tn.paid.toStringAsFixed(0)} | ${t('বাকি', 'Due')}: Tk ${(tn.rent - tn.paid).toStringAsFixed(0)}'),
                  const SizedBox(height: 10),
                  TextField(controller: amtC, decoration: InputDecoration(labelText: t('কত টাকা দিলো?', 'Amount?')), keyboardType: TextInputType.number),
                  DropdownButton<String>(
                    value: method,
                    isExpanded: true,
                    items: ['Cash', 'bKash', 'Nagad', 'Bank'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setD(() => method = v!),
                  ),
                  DropdownButton<String>(
                    value: month,
                    isExpanded: true,
                    items: ['2026-10', '2026-11', '2026-12', '2027-01', '2027-02'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setD(() => month = v!),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c), child: Text(t('বাতিল', 'Cancel'))),
                ElevatedButton(
                  onPressed: () {
                    double v = double.tryParse(amtC.text) ?? 0;
                    if (v <= 0) return;
                    setState(() {
                      tenants[idx].paid += v;
                      payments.add(Payment(tenantName: tn.name, month: month, method: method, amount: v, date: DateTime.now().toString().substring(0, 10)));
                    });
                    _refreshNotifications();
                    _saveAll();
                    Navigator.pop(c);
                    _makeReceipt(tn, v, method);
                    _whatsapp(tn.phone, '${t('ধন্যবাদ', 'Thanks')} ${tn.name}, ${t('আপনার', 'Your')} Tk $v ${t('ভাড়া পেয়েছি', 'rent received')} ($method)');
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('পেমেন্ট যোগ হয়েছে', 'Payment added'))));
                  },
                  child: Text(t('যোগ করো', 'Add')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _generateBillForMonth() {
    showDialog(
      context: context,
      builder: (c) {
        return StatefulBuilder(
          builder: (c2, setD) {
            return AlertDialog(
              title: Text(t('মাস সিলেক্ট করে বিল বানাও', 'Generate Bill by Month')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButton<String>(
                      value: selectedMonth,
                      isExpanded: true,
                      items: ['2026-10', '2026-11', '2026-12', '2027-01', '2027-02', '2027-03'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                      onChanged: (v) => setD(() => selectedMonth = v!),
                    ),
                    CheckboxListTile(
                      title: Text(t('বকেয়া ভাড়া যোগ করে বিল বানাবো?', 'Include due rent in bill?')),
                      value: includeDue,
                      onChanged: (v) => setD(() => includeDue = v!),
                    ),
                    const SizedBox(height: 8),
                    Text('${t('সব বাড়ির হিসাব একসাথে হবে', 'All houses together')} - ${tenants.length} ${t('জন ভাড়াটে', 'tenants')}'),
                    const SizedBox(height: 8),
                    ...tenants.map((tn) {
                      double due = tn.rent - tn.paid;
                      double total = includeDue ? tn.rent + (due > 0 ? due : 0) : tn.rent;
                      return ListTile(title: Text(tn.name), subtitle: Text('${tn.house} - ${tn.flat} | ${t('ভাড়া', 'Rent')}: ${tn.rent.toStringAsFixed(0)} + ${t('বকেয়া', 'Due')}: ${includeDue ? due.toStringAsFixed(0) : '0'} = ${total.toStringAsFixed(0)}'));
                    }),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c), child: Text(t('বন্ধ করো', 'Close'))),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(c);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('বিল তৈরি হয়েছে - সব বাড়ি একসাথে', 'Bill generated - all houses together'))));
                  },
                  child: Text(t('বিল বানাও', 'Generate')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  BarChartGroupData _bar(int x, double y) => BarChartGroupData(x: x, barRods: [BarChartRodData(toY: y, color: Colors.blue)]);

  Widget _homeTab() {
    final filtered = tenants.where((tn) {
      bool m = tn.name.toLowerCase().contains(search.toLowerCase()) || tn.phone.contains(search) || tn.house.toLowerCase().contains(search.toLowerCase());
      bool h = filterHouse == 'সব বাড়ি' || tn.house == filterHouse;
      return m && h;
    }).toList();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButton<String>(
                value: filterHouse,
                isExpanded: true,
                items: ['সব বাড়ি', ...houses.map((e) => e.name)].map((e) => DropdownMenuItem(value: e, child: Text(e == 'সব বাড়ি' ? t('সব বাড়ি', 'All Houses') : e))).toList(),
                onChanged: (v) => setState(() => filterHouse = v!),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(onPressed: _generateBillForMonth, child: Text(t('বিল বানাও', 'Generate Bill'))),
          ],
        ),
        const SizedBox(height: 10),
        TextField(decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t('নাম / ফোন / বাড়ি দিয়ে খুঁজো...', 'Search by name / phone / house...'), border: const OutlineInputBorder()), onChanged: (v) => setState(() => search = v)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: Card(color: Colors.green.shade50, child: Padding(padding: const EdgeInsets.all(10), child: Column(children: [Text(t('আদায়', 'Collected')), Text('Tk ${totalCollected.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green))])))),
            Expanded(child: Card(color: Colors.red.shade50, child: Padding(padding: const EdgeInsets.all(10), child: Column(children: [Text(t('বাকি', 'Due')), Text('Tk ${totalDue.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red))])))),
            Expanded(child: Card(color: Colors.blue.shade50, child: Padding(padding: const EdgeInsets.all(10), child: Column(children: [Text(t('মোট ভাড়া', 'Total Rent')), Text('Tk ${totalRent.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue))])))),
          ],
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('মাসের হিসাব - গ্রাফ (সব বাড়ি একসাথে)', 'Monthly Chart - All Houses Together'), style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                SizedBox(height: 170, child: BarChart(BarChartData(barGroups: [_bar(0, 40000), _bar(1, 45000), _bar(2, 38000), _bar(3, 50000), _bar(4, totalCollected)]))),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${t('ভাড়াটে', 'Tenants')} (${filtered.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ElevatedButton.icon(onPressed: () => _showTenantDialog(), icon: const Icon(Icons.add), label: Text(t('নতুন যোগ করো', 'Add New'))),
          ],
        ),
        const SizedBox(height: 8),
        ...filtered.map((tn) {
          final idx = tenants.indexOf(tn);
          double due = tn.rent - tn.paid;
          return Card(
            child: ListTile(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TenantDetailPage(tn: tn, isBangla: isBangla, onReceipt: () => _makeReceipt(tn, tn.paid, 'Cash'), onCall: () => _call(tn.phone)))),
              leading: CircleAvatar(backgroundImage: tn.photo.isNotEmpty ? FileImage(File(tn.photo)) : null, child: tn.photo.isEmpty ? Text(tn.name.isNotEmpty ? tn.name[0] : '?') : null),
              title: Text(tn.name),
              subtitle: Text('${tn.house} - ${tn.flat} / ${t('রুম', 'Room')} ${tn.roomNo} | ${t('ভাড়া', 'Rent')}: ${tn.rent.toStringAsFixed(0)} | ${t('জমা', 'Paid')}: ${tn.paid.toStringAsFixed(0)} | ${t('বাকি', 'Due')}: ${due.toStringAsFixed(0)}'),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'call') _call(tn.phone);
                  if (v == 'receipt') _makeReceipt(tn, tn.paid, 'Cash');
                  if (v == 'pay') _showPaymentDialog(tn, idx);
                  if (v == 'edit') _showTenantDialog(old: tn, idx: idx);
                  if (v == 'delete') {
                    setState(() => tenants.removeAt(idx));
                    _saveAll();
                  }
                },
                itemBuilder: (c) => [
                  PopupMenuItem(value: 'call', child: Text(t('কল করো', 'Call'))),
                  PopupMenuItem(value: 'receipt', child: Text(t('রসিদ বানাও', 'Receipt'))),
                  PopupMenuItem(value: 'pay', child: Text(t('পেমেন্ট যোগ করো', 'Add Payment'))),
                  PopupMenuItem(value: 'edit', child: Text(t('এডিট করো', 'Edit'))),
                  PopupMenuItem(value: 'delete', child: Text(t('ডিলিট করো', 'Delete'))),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _housesTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        ElevatedButton.icon(onPressed: () => _showHouseDialog(), icon: const Icon(Icons.add), label: Text(t('নতুন বাড়ি যোগ করো', 'Add New House'))),
        const SizedBox(height: 10),
        ...houses.map((h) {
          final idx = houses.indexOf(h);
          final count = tenants.where((tn) => tn.house == h.name).length;
          return Card(
            child: ListTile(
              leading: CircleAvatar(backgroundImage: h.photo.isNotEmpty ? FileImage(File(h.photo)) : null, child: h.photo.isEmpty ? const Icon(Icons.home) : null),
              title: Text(h.name),
              subtitle: Text('${h.address}\n${t('মালিক', 'Owner')}: ${h.owner} | ${t('ভাড়াটে', 'Tenants')}: $count ${t('জন', '')}\n${t('সব বাড়ির হিসাব একসাথে হবে', 'All houses together')}'),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'edit') _showHouseDialog(old: h, idx: idx);
                  if (v == 'delete') {
                    setState(() => houses.removeAt(idx));
                    _saveAll();
                  }
                },
                itemBuilder: (c) => [PopupMenuItem(value: 'edit', child: Text(t('এডিট', 'Edit'))), PopupMenuItem(value: 'delete', child: Text(t('ডিলিট', 'Delete')))],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _historyTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(t('পেমেন্ট হিস্ট্রি', 'Payment History'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (payments.isEmpty) Text(t('এখনো কোনো পেমেন্ট নাই', 'No payments yet')),
        ...payments.reversed.map((p) => Card(child: ListTile(title: Text(p.tenantName), subtitle: Text('${t('মাস', 'Month')}: ${p.month} | ${t('পেমেন্ট', 'Payment')}: ${p.method} | ${t('তারিখ', 'Date')}: ${p.date}'), trailing: Text('Tk ${p.amount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green))))),
        const SizedBox(height: 16),
        Text(t('নোটিফিকেশন', 'Notifications'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...notifications.map((n) => Card(child: ListTile(leading: const Icon(Icons.notifications, color: Colors.orange), title: Text(n)))),
      ],
    );
  }

  Widget _profileTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: GestureDetector(
            onTap: () async {
              final img = await ImagePicker().pickImage(source: ImageSource.gallery);
              if (img != null) {
                setState(() => profilePhoto = img.path);
                _saveAll();
              }
            },
            child: CircleAvatar(radius: 50, backgroundImage: profilePhoto != null ? FileImage(File(profilePhoto!)) : null, child: profilePhoto == null ? const Icon(Icons.camera_alt, size: 40) : null),
          ),
        ),
        const SizedBox(height: 12),
        Center(child: Text(t('বাসা ভাড়া হিসাব', 'Basa Vara App'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            title: Text(t('ভাষা সিলেক্ট করো', 'Select Language')),
            trailing: Switch(value: !isBangla, onChanged: (v) { setState(() => isBangla = !v); _saveAll(); }),
            subtitle: Text(isBangla ? 'বাংলা' : 'English'),
          ),
        ),
        const SizedBox(height: 8),
        Text(t('আইকন বেছে নাও:', 'Choose Icon:'), style: const TextStyle(fontWeight: FontWeight.bold)),
        Wrap(spacing: 8, children: ['home', 'building', 'key', 'house'].map((ic) => ChoiceChip(label: Text(ic), selected: selectedIcon == ic, onSelected: (v) { setState(() => selectedIcon = ic); _saveAll(); })).toList()),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () async {
              final img = await ImagePicker().pickImage(source: ImageSource.gallery);
              if (img != null) {
                setState(() => profilePhoto = img.path);
                _saveAll();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('নিজের আইকন সেভ হয়েছে', 'Icon saved'))));
              }
            },
            icon: const Icon(Icons.upload),
            label: Text(t('নিজের আইকন দাও - গ্যালারি থেকে', 'Choose Icon - Gallery')),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () async {
              final img = await ImagePicker().pickImage(source: ImageSource.camera);
              if (img != null) {
                setState(() => profilePhoto = img.path);
                _saveAll();
              }
            },
            icon: const Icon(Icons.camera_alt),
            label: Text(t('ছবি তুলে আইকন বানাও', 'Take Photo for Icon')),
          ),
        ),
        const SizedBox(height: 16),
        Card(child: ListTile(title: Text(t('মোট ভাড়াটে', 'Total Tenants')), trailing: Text('${tenants.length}'))),
        Card(child: ListTile(title: Text(t('মোট বাড়ি', 'Total Houses')), trailing: Text('${houses.length}'))),
        Card(child: ListTile(title: Text(t('মোট আদায় (সব বাড়ি একসাথে)', 'Total Collected - All Houses Together')), trailing: Text('Tk ${totalCollected.toStringAsFixed(0)}'))),
        Card(child: ListTile(title: Text(t('মোট বাকি (সব বাড়ি একসাথে)', 'Total Due - All Houses Together')), trailing: Text('Tk ${totalDue.toStringAsFixed(0)}'))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t('বাসা ভাড়া হিসাব', 'Basa Vara')), backgroundColor: Colors.blue),
      body: index == 0 ? _homeTab() : index == 1 ? _housesTab() : index == 2 ? _historyTab() : _profileTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (v) => setState(() => index = v),
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.home), label: t('হোম', 'Home')),
          BottomNavigationBarItem(icon: const Icon(Icons.apartment), label: t('বাড়ি', 'Houses')),
          BottomNavigationBarItem(icon: const Icon(Icons.history), label: t('হিস্ট্রি', 'History')),
          BottomNavigationBarItem(icon: const Icon(Icons.person), label: t('প্রোফাইল', 'Profile')),
        ],
      ),
      floatingActionButton: index == 0
          ? FloatingActionButton.extended(onPressed: () => _showTenantDialog(), icon: const Icon(Icons.add), label: Text(t('ভাড়াটে যোগ করো', 'Add Tenant')))
          : index == 1
              ? FloatingActionButton.extended(onPressed: () => _showHouseDialog(), icon: const Icon(Icons.add), label: Text(t('বাড়ি যোগ করো', 'Add House')))
              : null,
    );
  }
}

class TenantDetailPage extends StatelessWidget {
  final Tenant tn;
  final bool isBangla;
  final VoidCallback onReceipt;
  final VoidCallback onCall;
  const TenantDetailPage({super.key, required this.tn, required this.isBangla, required this.onReceipt, required this.onCall});
  String tt(String bn, String en) => isBangla ? bn : en;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tn.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: CircleAvatar(radius: 50, backgroundImage: tn.photo.isNotEmpty ? FileImage(File(tn.photo)) : null, child: tn.photo.isEmpty ? Text(tn.name.isNotEmpty ? tn.name[0] : '?', style: const TextStyle(fontSize: 30)) : null)),
          const SizedBox(height: 16),
          Text(tt('ভাড়াটিয়ার তথ্য', 'Tenant Info'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(title: Text(tt('নাম', 'Name')), trailing: Text(tn.name)),
                ListTile(title: Text(tt('ফোন', 'Phone')), trailing: Text(tn.phone)),
                ListTile(title: const Text('NID'), trailing: Text(tn.nid)),
                ListTile(title: Text(tt('বাড়ি', 'House')), trailing: Text(tn.house)),
                ListTile(title: Text(tt('ফ্লোর', 'Floor')), trailing: Text(tn.floor)),
                ListTile(title: Text(tt('ফ্ল্যাট', 'Flat')), trailing: Text(tn.flat)),
                ListTile(title: Text(tt('রুম', 'Room')), trailing: Text(tn.roomNo)),
                ListTile(title: Text(tt('চুক্তি', 'Contract')), trailing: Text('${tn.startDate} - ${tn.endDate}')),
                ListTile(title: Text(tt('মাসিক ভাড়া', 'Monthly Rent')), trailing: Text('Tk ${tn.rent.toStringAsFixed(0)}')),
                ListTile(title: Text(tt('জামানত', 'Deposit')), trailing: Text('Tk ${tn.deposit.toStringAsFixed(0)}')),
                ListTile(title: Text(tt('জমা', 'Paid')), trailing: Text('Tk ${tn.paid.toStringAsFixed(0)}')),
                ListTile(title: Text(tt('বাকি', 'Due')), trailing: Text('Tk ${(tn.rent - tn.paid).toStringAsFixed(0)}')),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: onReceipt, icon: const Icon(Icons.print), label: Text(tt('প্রিন্ট / PDF', 'Print / PDF')))),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: onCall, icon: const Icon(Icons.call), label: Text(tt('কল করো', 'Call')))),
        ],
      ),
    );
  }
}
