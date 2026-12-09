import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const BasaVaraApp());

class BasaVaraApp extends StatelessWidget {
  const BasaVaraApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Basa Vara Hisab',
      theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6C3BFF))),
      home: const HomePage(),
    );
  }
}

class Tenant {
  String name, phone, house, flat; double rent, paid;
  Tenant({required this.name, required this.phone, required this.house, required this.flat, required this.rent, this.paid=0});
  Map<String,dynamic> toJson()=>{'name':name,'phone':phone,'house':house,'flat':flat,'rent':rent,'paid':paid};
  factory Tenant.fromJson(Map<String,dynamic> j)=>Tenant(name:j['name']??'',phone:j['phone']??'',house:j['house']??'',flat:j['flat']??'',rent:(j['rent']??0).toDouble(),paid:(j['paid']??0).toDouble());
}
class House { String name, address; House({required this.name, required this.address}); Map<String,dynamic> toJson()=>{'name':name,'address':address}; factory House.fromJson(Map<String,dynamic> j)=>House(name:j['name']??'',address:j['address']??''); }

class HomePage extends StatefulWidget { const HomePage({super.key}); @override State<HomePage> createState()=>_HomePageState(); }

class _HomePageState extends State<HomePage> {
  int tab = 0;
  String lang = 'bn';
  List<Tenant> tenants = [];
  List<House> houses = [House(name:'মিরপুর বাড়ি', address:'মিরপুর, ঢাকা'), House(name:'উত্তরা বাড়ি', address:'উত্তরা, ঢাকা')];
  List<String> history = ['রহিম - ১২০০০ টাকা - আদায়'];
  String filter = 'সব বাড়ি';
  String search = '';

  @override void initState(){ super.initState(); _load(); }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final t = p.getString('tenants'); final h = p.getString('houses');
    if(t!=null) tenants = (jsonDecode(t) as List).map((e)=>Tenant.fromJson(e)).toList();
    if(h!=null) houses = (jsonDecode(h) as List).map((e)=>House.fromJson(e)).toList();
    setState((){});
  }
  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('tenants', jsonEncode(tenants.map((e)=>e.toJson()).toList()));
    await p.setString('houses', jsonEncode(houses.map((e)=>e.toJson()).toList()));
  }
  String tr(String bn, String en)=> lang=='bn'?bn:en;
  double get totalRent => tenants.fold(0,(s,e)=>s+e.rent);
  double get totalPaid => tenants.fold(0,(s,e)=>s+e.paid);
  double get totalDue => totalRent - totalPaid;
  List<Tenant> get filtered => tenants.where((e)=> (filter=='সব বাড়ি'||filter=='All'||e.house==filter) && (search.isEmpty||e.name.toLowerCase().contains(search.toLowerCase()))).toList();

  @override Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C3BFF), foregroundColor: Colors.white, elevation: 0,
        title: Row(children:[Container(padding:const EdgeInsets.all(8), decoration:BoxDecoration(color:Colors.white.withOpacity(0.2), borderRadius:BorderRadius.circular(12)), child:const Icon(Icons.home_work_rounded,size:26)), const SizedBox(width:10), Column(crossAxisAlignment:CrossAxisAlignment.start, children:[Text(tr('বাসা ভাড়া হিসাব','Basa Vara Hisab'), style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)), Text(tr('মালিক ড্যাশবোর্ড','Owner Dashboard'), style:const TextStyle(fontSize:12))])]),
        actions:[IconButton(icon:const Icon(Icons.language), onPressed:()=>setState(()=>lang=lang=='bn'?'en':'bn'))],
      ),
      body: Column(children:[
        Container(color: const Color(0xFF6C3BFF), padding:const EdgeInsets.fromLTRB(12,0,12,12), child: Container(padding:const EdgeInsets.all(4), decoration:BoxDecoration(color:Colors.white.withOpacity(0.18), borderRadius:BorderRadius.circular(16)), child: Row(children:[
          _topTab(0, Icons.dashboard_rounded, tr('হোম','Home')),
          _topTab(1, Icons.home_work_rounded, tr('বাড়ি','Houses')),
          _topTab(2, Icons.history_rounded, tr('হিস্ট্রি','History')),
          _topTab(3, Icons.person_rounded, tr('প্রোফাইল','Profile')),
        ]))),
        Expanded(child: tab==0?_homeTab(): tab==1?_housesTab(): tab==2?_historyTab(): _profileTab()),
      ]),
      floatingActionButton: tab==0?FloatingActionButton.extended(onPressed:_addTenantDialog, icon:const Icon(Icons.person_add_alt_1_rounded), label:Text(tr('+ ভাড়াটে যোগ করো','+ Add Tenant')), backgroundColor:const Color(0xFF6C3BFF), foregroundColor:Colors.white): tab==1?FloatingActionButton.extended(onPressed:_addHouseDialog, icon:const Icon(Icons.add_home_work_rounded), label:Text(tr('+ বাড়ি যোগ করো','+ Add House')), backgroundColor:const Color(0xFF6C3BFF), foregroundColor:Colors.white):null,
    );
  }

  Widget _topTab(int i, IconData icon, String label){
    bool sel = tab==i;
    return Expanded(child: InkWell(onTap:()=>setState(()=>tab=i), borderRadius:BorderRadius.circular(12), child: Container(padding:const EdgeInsets.symmetric(vertical:10), decoration:BoxDecoration(color: sel?Colors.white:Colors.transparent, borderRadius:BorderRadius.circular(12)), child: Column(mainAxisSize:MainAxisSize.min, children:[Icon(icon, size:22, color: sel?const Color(0xFF6C3BFF):Colors.white), const SizedBox(height:2), Text(label, style:TextStyle(fontSize:12, fontWeight:FontWeight.bold, color: sel?const Color(0xFF6C3BFF):Colors.white))]))));
  }

  Widget _homeTab(){
    return SingleChildScrollView(padding:const EdgeInsets.all(14), child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
      Row(children:[Expanded(child: Container(padding:const EdgeInsets.symmetric(horizontal:12), decoration:BoxDecoration(color:Colors.white, borderRadius:BorderRadius.circular(12)), child: DropdownButton<String>(value: filter, isExpanded:true, underline:const SizedBox(), items:['সব বাড়ি',...houses.map((e)=>e.name)].map((e)=>DropdownMenuItem(value:e, child:Text(e))).toList(), onChanged:(v){ setState(()=>filter=v!); }))), const SizedBox(width:8), Expanded(child: TextField(onChanged:(v)=>setState(()=>search=v), decoration:InputDecoration(hintText:tr('খুঁজুন...','Search...'), prefixIcon:const Icon(Icons.search), filled:true, fillColor:Colors.white, border:OutlineInputBorder(borderRadius:BorderRadius.circular(12), borderSide:BorderSide.none))))]),
      const SizedBox(height:14),
      Row(children:[ _statCard(tr('মোট ভাড়া','Total Rent'), totalRent, Icons.account_balance_wallet_rounded, const Color(0xFF6C3BFF), const Color(0xFF9D6BFF)), const SizedBox(width:10), _statCard(tr('আদায়','Collected'), totalPaid, Icons.check_circle_rounded, const Color(0xFF00C853), const Color(0xFF69F0AE)), ]),
      const SizedBox(height:10),
      Row(children:[ _statCard(tr('বাকি','Due'), totalDue, Icons.warning_rounded, const Color(0xFFFF6D00), const Color(0xFFFFAB91)), const SizedBox(width:10), _statCard(tr('ভাড়াটে','Tenants'), tenants.length.toDouble(), Icons.people_rounded, const Color(0xFF2962FF), const Color(0xFF82B1FF), isMoney:false), ]),
      const SizedBox(height:16),
      Text(tr('📊 মাসের হিসাব - গ্রাফ','📊 Monthly Graph'), style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold)),
      const SizedBox(height:8),
      Container(padding:const EdgeInsets.all(16), decoration:BoxDecoration(color:Colors.white, borderRadius:BorderRadius.circular(16)), child: SizedBox(height:140, child: CustomPaint(painter: _BarPainter(values:[0.6,0.8,0.5,0.9,0.7,1.0,0.85]), child: Container()))),
      const SizedBox(height:16),
      Text(tr('ভাড়াটে তালিকা','Tenants'), style:const TextStyle(fontWeight:FontWeight.bold, fontSize:16)),
      const SizedBox(height:8),
      if(filtered.isEmpty) Container(padding:const EdgeInsets.all(20), decoration:BoxDecoration(color:Colors.white, borderRadius:BorderRadius.circular(12)), child: Center(child: Text(tr('কোনো ভাড়াটে নাই। + বাটনে চাপ দিয়ে যোগ করো।','No tenants yet. Tap + to add.')))),
      ...filtered.map((t)=> Card(margin:const EdgeInsets.only(bottom:10), shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)), child: ListTile(leading: CircleAvatar(backgroundColor:const Color(0xFF6C3BFF), child: Text(t.name.isEmpty?'?':t.name[0], style:const TextStyle(color:Colors.white))), title: Text(t.name, style:const TextStyle(fontWeight:FontWeight.bold)), subtitle: Text('${t.house} • ${t.flat} • ${t.phone}\n${tr('ভাড়া','Rent')}: ${t.rent.toInt()} Tk • ${tr('আদায়','Paid')}: ${t.paid.toInt()} Tk • ${tr('বাকি','Due')}: ${(t.rent-t.paid).toInt()} Tk'), isThreeLine:true, trailing: Row(mainAxisSize:MainAxisSize.min, children:[IconButton(icon:const Icon(Icons.receipt_long_rounded, color:Colors.green), onPressed:()=>_billDialog(t)), IconButton(icon:const Icon(Icons.delete, color:Colors.red), onPressed:(){ setState(()=>tenants.remove(t)); _save(); })])))),
      const SizedBox(height:80),
    ]));
  }

  Widget _statCard(String title, double val, IconData icon, Color c1, Color c2, {bool isMoney=true}){
    return Expanded(child: Container(padding:const EdgeInsets.all(14), decoration:BoxDecoration(gradient:LinearGradient(colors:[c1,c2], begin:Alignment.topLeft, end:Alignment.bottomRight), borderRadius:BorderRadius.circular(16)), child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[Icon(icon, color:Colors.white, size:28), const SizedBox(height:8), Text(isMoney?'${val.toInt()} Tk':'${val.toInt()}', style:const TextStyle(color:Colors.white, fontSize:18, fontWeight:FontWeight.bold)), Text(title, style:const TextStyle(color:Colors.white, fontSize:12)) ])));
  }

  Widget _housesTab(){
    return ListView(padding:const EdgeInsets.all(14), children:[
      Text(tr('তোমার বাড়িগুলো','Your Houses'), style:const TextStyle(fontSize:18, fontWeight:FontWeight.bold)),
      const SizedBox(height:10),
      ...houses.map((h)=> Card(margin:const EdgeInsets.only(bottom:12), shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)), child: ListTile(leading: Container(padding:const EdgeInsets.all(10), decoration:BoxDecoration(color:const Color(0xFF6C3BFF).withOpacity(0.1), borderRadius:BorderRadius.circular(12)), child:const Icon(Icons.home_work_rounded, color:Color(0xFF6C3BFF))), title: Text(h.name, style:const TextStyle(fontWeight:FontWeight.bold, fontSize:16)), subtitle: Text(h.address), trailing: IconButton(icon:const Icon(Icons.delete, color:Colors.red, size:28), onPressed:()=>_confirmDeleteHouse(h))))),
      const SizedBox(height:12),
      ElevatedButton.icon(onPressed:_addHouseDialog, icon:const Icon(Icons.add), label:Text(tr('নতুন বাড়ি যোগ করো','Add New House')), style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFF6C3BFF), foregroundColor:Colors.white, padding:const EdgeInsets.symmetric(vertical:14))),
    ]);
  }

  Widget _historyTab(){
    return ListView(padding:const EdgeInsets.all(14), children:[
      Text(tr('পেমেন্ট হিস্ট্রি','Payment History'), style:const TextStyle(fontSize:18, fontWeight:FontWeight.bold)),
      const SizedBox(height:10),
      ...history.map((e)=> Card(child: ListTile(leading:const Icon(Icons.receipt, color:Colors.green), title:Text(e)))),
      const SizedBox(height:16),
      Text(tr('নোটিফিকেশন','Notifications'), style:const TextStyle(fontSize:16, fontWeight:FontWeight.bold)),
      Card(child: ListTile(leading:const Icon(Icons.notifications_active, color:Colors.orange), title:Text(tr('এই মাসের ভাড়া বাকি আছে','Rent due this month')))),
    ]);
  }

  Widget _profileTab(){
    return ListView(padding:const EdgeInsets.all(14), children:[
      Center(child: Column(children:[const CircleAvatar(radius:45, backgroundColor:Color(0xFF6C3BFF), child:Icon(Icons.person, size:50, color:Colors.white)), const SizedBox(height:10), Text(tr('মালিক','Owner'), style:const TextStyle(fontSize:18, fontWeight:FontWeight.bold)), Text(tr('ঢাকা, বাংলাদেশ','Dhaka, Bangladesh'))])),
      const SizedBox(height:16),
      Card(child: ListTile(title:Text(tr('ভাষা / Language','Language')), subtitle:Text(lang=='bn'?'বাংলা':'English'), trailing: Switch(value:lang=='en', onChanged:(v)=>setState(()=>lang=v?'en':'bn')))),
      Card(child: ListTile(leading:const Icon(Icons.image), title:Text(tr('প্রোফাইল ছবি বদলাও','Change Profile Photo')), subtitle:Text(tr('গ্যালারি থেকে বাছো','Pick from gallery')))),
      Card(child: ListTile(leading:const Icon(Icons.backup), title:Text(tr('ব্যাকআপ','Backup')), subtitle:Text(tr('সব ডাটা ফোনে সেভ থাকে','All data saved in phone')))),
    ]);
  }

  void _confirmDeleteHouse(House h){
    showDialog(context:context, builder:(c)=>AlertDialog(title:Text(tr('ডিলিট করবো?','Delete?')), content:Text('${h.name} ${tr('ডিলিট করবো?','delete?')}'), actions:[TextButton(onPressed:()=>Navigator.pop(c), child:Text(tr('বাতিল','Cancel'))), ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:Colors.red), onPressed:(){ setState(()=>houses.remove(h)); _save(); Navigator.pop(c); }, child:Text(tr('ডিলিট','Delete'), style:const TextStyle(color:Colors.white)))]));
  }

  void _addHouseDialog(){
    final n=TextEditingController(); final a=TextEditingController();
    showDialog(context:context, builder:(c)=>AlertDialog(title:Text(tr('নতুন বাড়ি যোগ করো','Add New House')), content:Column(mainAxisSize:MainAxisSize.min, children:[TextField(controller:n, decoration:InputDecoration(labelText:tr('বাড়ির নাম','House Name'))), TextField(controller:a, decoration:InputDecoration(labelText:tr('ঠিকানা','Address')))]), actions:[TextButton(onPressed:()=>Navigator.pop(c), child:Text(tr('বাতিল','Cancel'))), ElevatedButton(onPressed:(){ if(n.text.isNotEmpty){ setState(()=>houses.add(House(name:n.text, address:a.text))); _save(); Navigator.pop(c);} }, child:Text(tr('সেভ করো','Save')))]));
  }

  void _addTenantDialog(){
    final name=TextEditingController(); final phone=TextEditingController(); final flat=TextEditingController(); final rent=TextEditingController(); String house = houses.isNotEmpty?houses.first.name:'';
    showDialog(context:context, builder:(c)=>AlertDialog(title:Text(tr('নতুন ভাড়াটে যোগ করো','Add New Tenant')), content:SingleChildScrollView(child: Column(mainAxisSize:MainAxisSize.min, children:[TextField(controller:name, decoration:InputDecoration(labelText:tr('নাম','Name'))), TextField(controller:phone, decoration:InputDecoration(labelText:tr('ফোন','Phone')), keyboardType:TextInputType.phone), TextField(controller:flat, decoration:InputDecoration(labelText:tr('ফ্ল্যাট','Flat'))), TextField(controller:rent, decoration:InputDecoration(labelText:tr('ভাড়া (Tk)','Rent (Tk)')), keyboardType:TextInputType.number), const SizedBox(height:8), DropdownButton<String>(value:house, isExpanded:true, items:houses.map((e)=>DropdownMenuItem(value:e.name, child:Text(e.name))).toList(), onChanged:(v){ house=v!; (c as Element).markNeedsBuild(); })])), actions:[TextButton(onPressed:()=>Navigator.pop(c), child:Text(tr('বাতিল','Cancel'))), ElevatedButton(onPressed:(){ if(name.text.isNotEmpty){ setState(()=>tenants.add(Tenant(name:name.text, phone:phone.text, house:house, flat:flat.text, rent:double.tryParse(rent.text)??0))); _save(); Navigator.pop(c);} }, child:Text(tr('সেভ করো','Save')))]));
  }

  void _billDialog(Tenant t){
    final amt=TextEditingController(text:t.rent.toInt().toString());
    showDialog(context:context, builder:(c)=>AlertDialog(title:Text(tr('বিল বানাও - ${t.name}','Make Bill')), content:Column(mainAxisSize:MainAxisSize.min, children:[Text('${tr('ভাড়া','Rent')}: ${t.rent.toInt()} Tk'), TextField(controller:amt, decoration:InputDecoration(labelText:tr('আদায় টাকা','Amount')), keyboardType:TextInputType.number)]), actions:[TextButton(onPressed:()=>Navigator.pop(c), child:Text(tr('বাতিল','Cancel'))), ElevatedButton(onPressed:(){
      double v=double.tryParse(amt.text)??0;
      setState((){
        t.paid+=v;
        history.insert(0,'${t.name} - ${v.toInt()} Tk - ${tr('আদায়','Collected')}');
      });
      _save();
      Navigator.pop(c);
    }, child:Text(tr('আদায় হইছে','Paid')))]));
  }
}

class _BarPainter extends CustomPainter {
  final List<double> values; _BarPainter({required this.values});
  @override void paint(Canvas canvas, Size size){
    final paint = Paint()..style=PaintingStyle.fill;
    double w = size.width / (values.length*2);
    for(int i=0;i<values.length;i++){
      double h = values[i]*size.height;
      paint.color = i==values.length-1? const Color(0xFF6C3BFF) : const Color(0xFFD1C4FF);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(i*2*w+4, size.height-h, w, h), const Radius.circular(8)), paint);
    }
  }
  @override bool shouldRepaint(covariant CustomPainter old)=>true;
}
