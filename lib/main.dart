import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

void main() => runApp(BasaVaraApp());

class Tenant {
  String name, phone, roomNo, property, nid, startDate, endDate;
  double rent, deposit;
  String? photoPath;
  Tenant({required this.name, required this.phone, required this.roomNo, required this.property, required this.nid, required this.startDate, required this.endDate, required this.rent, required this.deposit, this.photoPath});
  Map<String, dynamic> toMap() => {'name': name, 'phone': phone, 'roomNo': roomNo, 'property': property, 'nid': nid, 'startDate': startDate, 'endDate': endDate, 'rent': rent, 'deposit': deposit, 'photoPath': photoPath};
  factory Tenant.fromMap(Map m) => Tenant(name: m['name'], phone: m['phone'], roomNo: m['roomNo'], property: m['property'], nid: m['nid'], startDate: m['startDate'], endDate: m['endDate'], rent: (m['rent'] as num).toDouble(), deposit: (m['deposit'] as num).toDouble(), photoPath: m['photoPath']);
}

class Payment {
  String tenantName, month, date, method;
  double amount;
  Payment({required this.tenantName, required this.month, required this.date, required this.method, required this.amount});
  Map<String, dynamic> toMap() => {'tenantName': tenantName, 'month': month, 'date': date, 'method': method, 'amount': amount};
  factory Payment.fromMap(Map m) => Payment(tenantName: m['tenantName'], month: m['month'], date: m['date'], method: m['method'], amount: (m['amount'] as num).toDouble());
}

class BasaVaraApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, title: 'বাসা ভাড়া হিসাব', theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true), home: MainHome());
  }
}

class MainHome extends StatefulWidget {
  @override
  _MainHomeState createState() => _MainHomeState();
}

class _MainHomeState extends State<MainHome> {
  int _index = 0;
  List<Tenant> tenants = [];
  List<Payment> payments = [];
  List<String> properties = ['বাড়ি ১ - মিরপুর', 'বাড়ি ২ - উত্তরা'];
  String selectedIcon = 'default';
  String? customIconPath;

  @override
  void initState() { super.initState(); _loadAll(); }

  Future<void> _loadAll() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      tenants = (p.getStringList('tenants') ?? []).map((e) => Tenant.fromMap(jsonDecode(e))).toList();
      payments = (p.getStringList('payments') ?? []).map((e) => Payment.fromMap(jsonDecode(e))).toList();
      properties = p.getStringList('properties') ?? properties;
      selectedIcon = p.getString('app_icon') ?? 'default';
      customIconPath = p.getString('custom_icon_path');
    });
    if (tenants.isEmpty) {
      tenants = [
        Tenant(name: 'রহিম মিয়া', phone: '01711111111', roomNo: '১০১', property: 'বাড়ি ১ - মিরপুর', nid: '1234567890', startDate: '2026-01-01', endDate: '2026-12-31', rent: 8000, deposit: 16000),
        Tenant(name: 'করিম শেখ', phone: '01822222222', roomNo: '২০২', property: 'বাড়ি ১ - মিরপুর', nid: '0987654321', startDate: '2026-02-01', endDate: '2026-11-30', rent: 7500, deposit: 15000),
      ];
      _saveAll();
    }
  }

  Future<void> _saveAll() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('tenants', tenants.map((e) => jsonEncode(e.toMap())).toList());
    await p.setStringList('payments', payments.map((e) => jsonEncode(e.toMap())).toList());
    await p.setStringList('properties', properties);
    await p.setString('app_icon', selectedIcon);
    if (customIconPath != null) await p.setString('custom_icon_path', customIconPath!);
  }

  double get totalCollected => payments.fold(0, (s, e) => s + e.amount);
  double get totalDue {
    double totalRent = tenants.fold(0, (s, e) => s + e.rent);
    return totalRent - totalCollected > 0 ? totalRent - totalCollected : 0;
  }

  bool isEndingSoon(String endDate) {
    try { int d = DateTime.parse(endDate).difference(DateTime.now()).inDays; return d <= 90 && d >= 0; } catch (e) { return false; }
  }

  Future<void> sendWhatsApp(String phone, String msg) async {
    final url = "https://wa.me/88$phone?text=${Uri.encodeComponent(msg)}";
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> printReceiptPDF(Tenant t, Payment p, int receiptNo) async {
    final pdf = pw.Document();
    pw.Widget row(String label, String value, {bool bold = false}) {
      return pw.Padding(padding: pw.EdgeInsets.symmetric(vertical: 3), child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Text(label, style: pw.TextStyle(fontSize: 13)), pw.Text(value, style: pw.TextStyle(fontSize: 13, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal))]));
    }
    pdf.addPage(pw.Page(pageFormat: PdfPageFormat.a5, build: (pw.Context context) {
      return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Center(child: pw.Text('BASA VARA RECEIPT', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800))),
        pw.Center(child: pw.Text('বাসা ভাড়া হিসাব - রসিদ', style: pw.TextStyle(fontSize: 14))),
        pw.Divider(thickness: 2), pw.SizedBox(height: 8),
        row('রসিদ নং:', 'R-$receiptNo', bold: true), row('তারিখ:', p.date), row('মাস:', p.month), row('পেমেন্ট:', p.method), pw.Divider(),
        pw.Text('ভাড়াটের তথ্য', style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)), pw.SizedBox(height: 4),
        row('নাম:', t.name), row('ফোন:', t.phone), row('NID:', t.nid), row('প্রপার্টি:', t.property), row('রুম নং:', t.roomNo), row('চুক্তি:', '${t.startDate} থেকে ${t.endDate}'), pw.Divider(),
        pw.Text('টাকার হিসাব', style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)), pw.SizedBox(height: 4),
        row('মাসিক ভাড়া:', 'Tk ${t.rent.toStringAsFixed(0)}'), row('জামানত জমা:', 'Tk ${t.deposit.toStringAsFixed(0)}'), row('এই মাসে আদায়:', 'Tk ${p.amount.toStringAsFixed(0)}', bold: true), pw.SizedBox(height: 12),
        pw.Container(width: double.infinity, padding: pw.EdgeInsets.all(10), decoration: pw.BoxDecoration(color: PdfColors.green100, borderRadius: pw.BorderRadius.circular(8)), child: pw.Center(child: pw.Text('মোট পরিশোধিত: Tk ${p.amount.toStringAsFixed(0)}', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)))),
        pw.SizedBox(height: 20),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Column(children: [pw.Text('________________'), pw.Text('ভাড়াটের স্বাক্ষর')]), pw.Column(children: [pw.Text('________________'), pw.Text('বাড়িওয়ালার স্বাক্ষর')])]),
        pw.SizedBox(height: 16), pw.Center(child: pw.Text('ধন্যবাদ! এই রসিদটি সংরক্ষণ করুন।', style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700))),
      ]);
    }));
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save(), name: 'Receipt_R-$receiptNo.pdf');
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> pages = [_dashboard(), _tenantList(), _receiptPage(), _reportPage(), _iconPickerPage()];
    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: BottomNavigationBar(type: BottomNavigationBarType.fixed, currentIndex: _index, onTap: (i) => setState(() => _index = i), items: [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'হোম'),
        BottomNavigationBarItem(icon: Icon(Icons.people), label: 'ভাড়াটে'),
        BottomNavigationBarItem(icon: Icon(Icons.receipt), label: 'রসিদ'),
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'রিপোর্ট'),
        BottomNavigationBarItem(icon: Icon(Icons.image), label: 'আইকন'),
      ]),
      floatingActionButton: _index == 1 ? FloatingActionButton(child: Icon(Icons.add), onPressed: _showAddTenant) : null,
    );
  }

  Widget _dashboard() {
    return Scaffold(
      appBar: AppBar(title: Text('বাসা ভাড়া হিসাব')),
      body: SingleChildScrollView(padding: EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: _card('এই মাসে আদায়', '৳${totalCollected.toStringAsFixed(0)}', Colors.green)), SizedBox(width: 10), Expanded(child: _card('বাকি বকেয়া', '৳${totalDue.toStringAsFixed(0)}', Colors.red))]),
        SizedBox(height: 10),
        Row(children: [Expanded(child: _card('মোট ভাড়াটে', '${tenants.length} জন', Colors.blue)), SizedBox(width: 10), Expanded(child: _card('প্রপার্টি', '${properties.length} টি', Colors.orange))]),
        SizedBox(height: 20),
        Text('মাসিক আদায় রিপোর্ট', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), SizedBox(height: 10),
        Container(height: 180, child: BarChart(BarChartData(barGroups: [_bar(0, 40000), _bar(1, 45000), _bar(2, 38000), _bar(3, 50000), _bar(4, totalCollected)]))),
        SizedBox(height: 20),
        Text('চুক্তি শেষ হতে ৩ মাস বাকি:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
        ...tenants.where((t) => isEndingSoon(t.endDate)).map((t) => ListTile(leading: Icon(Icons.warning, color: Colors.red), title: Text('${t.name} - রুম ${t.roomNo}'), subtitle: Text('শেষ: ${t.endDate}'))),
        SizedBox(height: 10),
        Text('সব ভাড়াটে এক নজরে:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ...tenants.map((t) => Card(child: ListTile(leading: t.photoPath != null ? CircleAvatar(backgroundImage: FileImage(File(t.photoPath!))) : CircleAvatar(child: Icon(Icons.person)), title: Text('${t.name} - রুম ${t.roomNo}'), subtitle: Text('${t.property} | ভাড়া: ৳${t.rent} | জামানত: ৳${t.deposit}'), trailing: IconButton(icon: Icon(Icons.message, color: Colors.green), onPressed: () => sendWhatsApp(t.phone, 'আসসালামু আলাইকুম ${t.name}, আপনার এই মাসের ভাড়া ৳${t.rent} বকেয়া আছে। - বাসা ভাড়া হিসাব'))))),
      ])),
    );
  }

  Widget _card(String title, String value, Color c) {
    return Card(child: Padding(padding: EdgeInsets.all(14), child: Column(children: [Text(title), SizedBox(height: 6), Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: c))])));
  }

  BarChartGroupData _bar(int x, double y) => BarChartGroupData(x: x, barRods: [BarChartRodData(toY: y, color: Colors.blue)]);

  Widget _tenantList() {
    return Scaffold(
      appBar: AppBar(title: Text('ভাড়াটে ডাটাবেজ')),
      body: ListView.builder(itemCount: tenants.length, itemBuilder: (c, i) {
        var t = tenants[i];
        return Card(margin: EdgeInsets.all(8), child: ListTile(leading: t.photoPath != null ? CircleAvatar(backgroundImage: FileImage(File(t.photoPath!))) : CircleAvatar(child: Text(t.name[0])), title: Text(t.name), subtitle: Text('রুম: ${t.roomNo} | ফোন: ${t.phone}\nNID: ${t.nid} | চুক্তি: ${t.startDate} থেকে ${t.endDate}\nভাড়া: ৳${t.rent} | জামানত: ৳${t.deposit}'), isThreeLine: true, trailing: Row(mainAxisSize: MainAxisSize.min, children: [IconButton(icon: Icon(Icons.receipt, color: Colors.blue), onPressed: () => _collectRent(t)), IconButton(icon: Icon(Icons.delete, color: Colors.red), onPressed: () { setState(() => tenants.removeAt(i)); _saveAll(); })])));
      }),
    );
  }

  void _showAddTenant() {
    var nameC = TextEditingController(); var phoneC = TextEditingController(); var roomC = TextEditingController();
    var nidC = TextEditingController(); var rentC = TextEditingController(); var depositC = TextEditingController();
    var startC = TextEditingController(text: '2026-01-01'); var endC = TextEditingController(text: '2026-12-31');
    String selProp = properties.first; String? photo;
    showDialog(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(title: Text('নতুন ভাড়াটে যোগ করো'), content: SingleChildScrollView(child: Column(children: [
      GestureDetector(onTap: () async { var img = await ImagePicker().pickImage(source: ImageSource.gallery); if (img != null) setD(() => photo = img.path); }, child: CircleAvatar(radius: 40, backgroundImage: photo != null ? FileImage(File(photo!)) : null, child: photo == null ? Icon(Icons.camera_alt) : null)),
      TextField(controller: nameC, decoration: InputDecoration(labelText: 'নাম')),
      TextField(controller: phoneC, decoration: InputDecoration(labelText: 'ফোন (01XXXXXXXXX)'), keyboardType: TextInputType.phone),
      TextField(controller: roomC, decoration: InputDecoration(labelText: 'রুম নং / রুম অ্যালোকেশন')),
      TextField(controller: nidC, decoration: InputDecoration(labelText: 'NID নং')),
      TextField(controller: rentC, decoration: InputDecoration(labelText: 'মাসিক ভাড়া'), keyboardType: TextInputType.number),
      TextField(controller: depositC, decoration: InputDecoration(labelText: 'জামানত'), keyboardType: TextInputType.number),
      DropdownButton<String>(value: selProp, isExpanded: true, items: properties.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setD(() => selProp = v!)),
      TextField(controller: startC, decoration: InputDecoration(labelText: 'চুক্তি শুরু (YYYY-MM-DD)')),
      TextField(controller: endC, decoration: InputDecoration(labelText: 'চুক্তি শেষ (YYYY-MM-DD)')),
      Row(children: [ElevatedButton(onPressed: () async { var img = await ImagePicker().pickImage(source: ImageSource.camera); if (img != null) setD(() => photo = img.path); }, child: Text('ছবি তুলো')), SizedBox(width: 8), ElevatedButton(onPressed: () async { var img = await ImagePicker().pickImage(source: ImageSource.gallery); if (img != null) setD(() => photo = img.path); }, child: Text('গ্যালারি'))]),
    ])), actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text('বাতিল')),
      ElevatedButton(onPressed: () { setState(() { tenants.add(Tenant(name: nameC.text, phone: phoneC.text, roomNo: roomC.text, property: selProp, nid: nidC.text, startDate: startC.text, endDate: endC.text, rent: double.tryParse(rentC.text) ?? 0, deposit: double.tryParse(depositC.text) ?? 0, photoPath: photo)); }); _saveAll(); Navigator.pop(context); }, child: Text('সেভ করো')),
    ]))));
  }

  void _collectRent(Tenant t) {
    var amtC = TextEditingController(text: t.rent.toString());
    String method = 'Cash';
    showDialog(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(title: Text('ভাড়া আদায় - ${t.name}'), content: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('রুম: ${t.roomNo} | মাস: ${DateTime.now().month}/${DateTime.now().year}'),
      TextField(controller: amtC, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'টাকার পরিমাণ')),
      DropdownButton<String>(value: method, isExpanded: true, items: ['Cash', 'bKash', 'Bank'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setD(() => method = v!)),
    ]), actions: [
      ElevatedButton(onPressed: () {
        var p = Payment(tenantName: t.name, month: '${DateTime.now().year}-${DateTime.now().month}', date: DateTime.now().toString().substring(0, 10), method: method, amount: double.tryParse(amtC.text) ?? 0);
        setState(() => payments.add(p)); _saveAll(); Navigator.pop(context);
        sendWhatsApp(t.phone, 'ধন্যবাদ ${t.name}, আপনার ৳${amtC.text} ভাড়া পেয়েছি। রসিদ নং: R-${payments.length} - বাসা ভাড়া হিসাব');
        printReceiptPDF(t, p, payments.length);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ভাড়া আদায় + WhatsApp + PDF রসিদ ✅')));
      }, child: Text('আদায় + রসিদ + WhatsApp')),
    ]))));
  }

  Widget _receiptPage() {
    return Scaffold(appBar: AppBar(title: Text('রসিদ / বিল')), body: payments.isEmpty ? Center(child: Text('এখনো কোনো রসিদ নাই')) : ListView.builder(itemCount: payments.length, itemBuilder: (c, i) {
      var p = payments[i];
      return Card(margin: EdgeInsets.all(8), child: ListTile(leading: Icon(Icons.receipt, color: Colors.blue), title: Text('রসিদ R-${i + 1} - ${p.tenantName}'), subtitle: Text('মাস: ${p.month} | তারিখ: ${p.date} | ${p.method}\nটাকা: ৳${p.amount}'), trailing: ElevatedButton(onPressed: () { var tenant = tenants.firstWhere((e) => e.name == p.tenantName, orElse: () => tenants.first); printReceiptPDF(tenant, p, i + 1); }, child: Text('প্রিন্ট'))));
    }));
  }

  Widget _reportPage() {
    return Scaffold(appBar: AppBar(title: Text('রিপোর্ট - দিন/মাস/বছর')), body: Padding(padding: EdgeInsets.all(16), child: Column(children: [
      Card(child: ListTile(title: Text('মোট আদায়'), trailing: Text('৳${totalCollected.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)))),
      Card(child: ListTile(title: Text('মোট বকেয়া'), trailing: Text('৳${totalDue.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)))),
      Card(child: ListTile(title: Text('মোট জামানত জমা'), trailing: Text('৳${tenants.fold(0.0, (s, e) => s + e.deposit).toStringAsFixed(0)}'))),
      SizedBox(height: 16), Text('প্রপার্টি যোগ/বিয়োগ', style: TextStyle(fontWeight: FontWeight.bold)),
      ...properties.map((pr) => ListTile(title: Text(pr), trailing: IconButton(icon: Icon(Icons.delete), onPressed: () { setState(() => properties.remove(pr)); _saveAll(); }))),
      ElevatedButton.icon(onPressed: () { var c = TextEditingController(); showDialog(context: context, builder: (_) => AlertDialog(title: Text('নতুন প্রপার্টি'), content: TextField(controller: c, decoration: InputDecoration(hintText: 'যেমন: বাড়ি ৩ - ধানমন্ডি')), actions: [ElevatedButton(onPressed: () { if (c.text.isNotEmpty) { setState(() => properties.add(c.text)); _saveAll(); } Navigator.pop(context); }, child: Text('যোগ করো'))])); }, icon: Icon(Icons.add), label: Text('প্রপার্টি যোগ করো')),
    ])));
  }

  Widget _iconPickerPage() {
    List<Map<String, dynamic>> presets = [
      {'id': 'default', 'name': 'নীল - বাড়ি', 'color': Colors.blue, 'icon': Icons.home},
      {'id': 'green', 'name': 'সবুজ - টাকা', 'color': Colors.green, 'icon': Icons.attach_money},
      {'id': 'orange', 'name': 'কমলা - চাবি', 'color': Colors.orange, 'icon': Icons.key},
      {'id': 'dark', 'name': 'কালো - বিল্ডিং', 'color': Colors.black87, 'icon': Icons.apartment},
    ];
    return Scaffold(appBar: AppBar(title: Text('অ্যাপ আইকন বদলাও')), body: Padding(padding: EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Center(child: Container(width: 100, height: 100, decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(22)), child: selectedIcon == 'custom' && customIconPath != null ? ClipRRect(borderRadius: BorderRadius.circular(22), child: Image.file(File(customIconPath!), fit: BoxFit.cover)) : Icon(Icons.home, size: 50, color: Colors.white))),
      SizedBox(height: 20), Text('রেডি আইকন থেকে বাছো:', style: TextStyle(fontWeight: FontWeight.bold)), SizedBox(height: 10),
      GridView.builder(shrinkWrap: true, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4), itemCount: presets.length, itemBuilder: (c, i) { var it = presets[i]; bool sel = selectedIcon == it['id']; return GestureDetector(onTap: () async { setState(() => selectedIcon = it['id']); _saveAll(); }, child: Column(children: [Container(width: 60, height: 60, decoration: BoxDecoration(color: it['color'], borderRadius: BorderRadius.circular(16), border: sel ? Border.all(color: Colors.red, width: 3) : null), child: Icon(it['icon'], color: Colors.white)), Text(it['name'], style: TextStyle(fontSize: 10), textAlign: TextAlign.center)])); }),
      SizedBox(height: 20),
      SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: () async { var img = await ImagePicker().pickImage(source: ImageSource.gallery); if (img != null) { setState(() { selectedIcon = 'custom'; customIconPath = img.path; }); _saveAll(); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('নিজের আইকন সেভ হয়েছে ✅'))); } }, icon: Icon(Icons.upload), label: Text('নিজের আইকন দাও - গ্যালারি থেকে'))),
      SizedBox(height: 10),
      SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () async { var img = await ImagePicker().pickImage(source: ImageSource.camera); if (img != null) { setState(() { selectedIcon = 'custom'; customIconPath = img.path; }); _saveAll(); } }, icon: Icon(Icons.camera_alt), label: Text('ছবি তুলে আইকন বানাও'))),
      SizedBox(height: 16),
      Container(padding: EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.yellow[100], borderRadius: BorderRadius.circular(10)), child: Text('⚠️ হোম স্ক্রিনের আইকন বদলাতে: GitHub এ assets/icon.png ফাইলটা তোমার ছবি দিয়ে বদলে দাও। নতুন APK তে নতুন আইকন আসবে।', style: TextStyle(fontSize: 13))),
    ])));
  }
}
