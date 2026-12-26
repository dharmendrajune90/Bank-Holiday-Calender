import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
  runApp(const BankHolidayApp());
}

class Holiday {
  final String id;
  final DateTime date;
  final String name, type, state, note, status, sourceUrl;
  final List<String> cities;
  final bool lunar;
  Holiday({required this.id, required this.date, required this.name,
    required this.type, required this.state, this.note='', this.lunar=false, this.status='confirmed', this.sourceUrl='', this.cities=const []});
  factory Holiday.fromJson(Map<String,dynamic> j) => Holiday(
    id: j['id']?.toString() ?? '${j['date']}-${j['state']}-${j['name']}',
    date: DateTime.parse(j['date']), name:j['name']??'Bank holiday',
    type:j['type']??(j['cities']!=null?'City holiday':'State notified'), state:j['state']??'All India',
    note:j['note']??'', lunar:j['lunar']??false, status:j['status']??'confirmed', sourceUrl:j['source_url']??'',
    cities:(j['cities'] as List<dynamic>?)?.map((x)=>x.toString()).toList()??const []);
  Map<String,dynamic> toJson()=>{'id':id,'date':DateFormat('yyyy-MM-dd').format(date),
    'name':name,'type':type,'state':state,'note':note,'lunar':lunar,'status':status,'source_url':sourceUrl,'cities':cities};
}

const states = [
'Andaman and Nicobar Islands','Andhra Pradesh','Arunachal Pradesh','Assam','Bihar',
'Chandigarh','Chhattisgarh','Dadra and Nagar Haveli and Daman and Diu','Delhi','Goa',
'Gujarat','Haryana','Himachal Pradesh','Jammu and Kashmir','Jharkhand','Karnataka',
'Kerala','Ladakh','Lakshadweep','Madhya Pradesh','Maharashtra','Manipur','Meghalaya',
'Mizoram','Nagaland','Odisha','Puducherry','Punjab','Rajasthan','Sikkim','Tamil Nadu',
'Telangana','Tripura','Uttar Pradesh','Uttarakhand','West Bengal'
];

class BankHolidayApp extends StatelessWidget {
 const BankHolidayApp({super.key});
 @override Widget build(BuildContext context)=>MaterialApp(
  title:'All Indian Bank Holiday · KD INFO',debugShowCheckedModeBanner:false,
  theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFF0C3852),primary:const Color(0xFF0C3852),secondary:const Color(0xFFC99A54)),
   scaffoldBackgroundColor:const Color(0xFFF3F6F8), appBarTheme:const AppBarTheme(backgroundColor:Colors.transparent,foregroundColor:Color(0xFF14384C),elevation:0),
   cardTheme:CardThemeData(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20))),
   inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:const Color(0xFFF6F8FA),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none))),
  home:const CalendarHome());
}

class CalendarHome extends StatefulWidget {
 const CalendarHome({super.key});
 @override State<CalendarHome> createState()=>_CalendarHomeState();
}

class _CalendarHomeState extends State<CalendarHome> {
 String selectedState='Uttar Pradesh';
 int selectedYear=2027;
 DateTime month=DateTime(2027,1), selectedDate=DateTime(2027,1,1);
 List<Holiday> official=[], holidays2027=[], custom=[];
 final Map<String,String> cityStates={};
 final List<String> awaitingCities=[];
 String? selectedCity;
 bool loading=true, reminders=false;
 String query='';
 final notifications=FlutterLocalNotificationsPlugin();
 static const sourceUrl='https://www.canarabank.bank.in/documents/d/guest/holiday-list-2026';
 String get currentSourceUrl {
  if(month.year==2027)return '';
  final matches=holidaysForYear(month.year).where((h)=>h.date.month==month.month&&h.sourceUrl.isNotEmpty).toList();
  return matches.isEmpty?sourceUrl:matches.first.sourceUrl;
 }

 @override void initState(){super.initState();_init();}
 Future<void> _init() async {
  const android=AndroidInitializationSettings('@mipmap/ic_launcher');
  await notifications.initialize(const InitializationSettings(android:android));
  final raw=await rootBundle.loadString('assets/holidays_2026.json');
  final decoded=jsonDecode(raw) as Map<String,dynamic>;
  official=(decoded['holidays'] as List).map((e)=>Holiday.fromJson(e)).toList();
  final nextRaw=await rootBundle.loadString('assets/holidays_2027.json');
  final nextDecoded=jsonDecode(nextRaw) as Map<String,dynamic>;
  holidays2027=(nextDecoded['holidays'] as List).map((e)=>Holiday.fromJson(e)).toList();
  for(final rawCity in nextDecoded['cities'] as List){
   final city=rawCity as Map<String,dynamic>;
   cityStates[city['name'].toString()]=city['state'].toString();
   if(city['status']=='awaiting')awaitingCities.add(city['name'].toString());
  }
  final prefs=await SharedPreferences.getInstance();
  selectedState=prefs.getString('state')??'Uttar Pradesh';
  selectedCity=prefs.getString('city');
  final availableCities=cityStates.entries.where((e)=>e.value==selectedState).map((e)=>e.key).toList();
  if(selectedCity==null||!availableCities.contains(selectedCity))selectedCity=availableCities.isEmpty?null:availableCities.first;
  selectedYear=prefs.getInt('year')??2027;
  reminders=prefs.getBool('reminders')??false;
  final customRaw=prefs.getString('custom');
  if(customRaw!=null){try{custom=(jsonDecode(customRaw) as List).map((e)=>Holiday.fromJson(e)).toList();}catch(_){}}
  month=DateTime(selectedYear,DateTime.now().year==selectedYear?DateTime.now().month:1);
  selectedDate=DateTime(month.year,month.month,1);
  if(reminders) await _scheduleReminders();
  if(mounted)setState(()=>loading=false);
 }
 Future<void> _persist() async {
  final p=await SharedPreferences.getInstance();
  await p.setString('state',selectedState);await p.setString('city',selectedCity??'');await p.setInt('year',selectedYear);
  await p.setBool('reminders',reminders);
  await p.setString('custom',jsonEncode(custom.map((e)=>e.toJson()).toList()));
 }
 DateTime day(DateTime d)=>DateTime(d.year,d.month,d.day);
 bool same(DateTime a,DateTime b)=>a.year==b.year&&a.month==b.month&&a.day==b.day;
 bool sunday(DateTime d)=>d.weekday==DateTime.sunday;
 bool saturdayOff(DateTime d)=>d.weekday==DateTime.saturday&&((d.day-1)~/7==1||(d.day-1)~/7==3);
 List<Holiday> get all=>[...official,...holidays2027,...custom];
 List<Holiday> holidaysForYear(int y)=>all.where((h)=>h.date.year==y&&(y==2027
  ?(selectedCity!=null&&h.cities.contains(selectedCity))
  :(h.state==selectedState||h.state=='All India'))).toList()
  ..sort((a,b)=>a.date.compareTo(b.date));
 List<Holiday> onDate(DateTime d)=>holidaysForYear(d.year).where((h)=>same(h.date,d)).toList();
 String? offLabel(DateTime d)=>sunday(d)?'Sunday':saturdayOff(d)?'2nd / 4th Saturday':null;

 Future<void> _changeState(String s) async {setState((){selectedState=s;final options=cityStates.entries.where((e)=>e.value==s).map((e)=>e.key).toList();selectedCity=options.isEmpty?null:options.first;});await _persist();if(reminders)await _scheduleReminders();}
 Future<void> _changeCity(String city) async {setState(()=>selectedCity=city);await _persist();if(reminders)await _scheduleReminders();}
 Future<void> _changeYear(int y) async {setState((){selectedYear=y;month=DateTime(y,1);if(y==2027){final options=cityStates.entries.where((e)=>e.value==selectedState).map((e)=>e.key).toList();if(!options.contains(selectedCity))selectedCity=options.isEmpty?null:options.first;}});await _persist();if(reminders)await _scheduleReminders();}
 Future<void> _toggleReminders(bool v) async {
  setState(()=>reminders=v);
  final android=notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  if(v){await android?.requestNotificationsPermission();await _scheduleReminders();}
  else{await notifications.cancelAll();}
  await _persist();
 }
 Future<void> _scheduleReminders() async {
  await notifications.cancelAll();
  final now=tz.TZDateTime.now(tz.local);
  final upcoming=holidaysForYear(selectedYear).where((h)=>h.date.isAfter(DateTime.now().subtract(const Duration(days:1)))).toList();
  for(final h in upcoming){
   final when=tz.TZDateTime(tz.local,h.date.year,h.date.month,h.date.day).subtract(const Duration(days:1)).add(const Duration(hours:9));
   if(when.isAfter(now)){
    await notifications.zonedSchedule(h.id.hashCode & 0x7fffffff,'Bank holiday tomorrow',
     '${h.name} · $selectedState',when,
     const NotificationDetails(android:AndroidNotificationDetails('bank_holidays','Bank Holiday Reminders',
      channelDescription:'Reminder one day before bank holidays',importance:Importance.high,priority:Priority.high)),
     androidScheduleMode:AndroidScheduleMode.inexactAllowWhileIdle,
     uiLocalNotificationDateInterpretation:UILocalNotificationDateInterpretation.absoluteTime);
   }
  }
 }
 Future<void> _addHoliday() async {
  final name=TextEditingController(),note=TextEditingController();
  DateTime date=selectedDate;String state=selectedState,type='Regional';
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
   title:const Text('Add holiday'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    TextField(controller:name,decoration:const InputDecoration(labelText:'Holiday name')),
    ListTile(contentPadding:EdgeInsets.zero,title:Text(DateFormat('dd MMM yyyy').format(date)),
     trailing:const Icon(Icons.calendar_month),onTap:()async{final d=await showDatePicker(context:ctx,
      initialDate:date,firstDate:DateTime(2020),lastDate:DateTime(2035));if(d!=null)refresh(()=>date=d);}),
    DropdownButtonFormField<String>(value:type,decoration:const InputDecoration(labelText:'Category'),
     items:['Regional','Festival','State notified','Other'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),
     onChanged:(v)=>refresh(()=>type=v??type)),
    DropdownButtonFormField<String>(value:state,isExpanded:true,decoration:const InputDecoration(labelText:'Applies to'),
     items:['All India',...states].map((x)=>DropdownMenuItem(value:x,child:Text(x,overflow:TextOverflow.ellipsis))).toList(),
     onChanged:(v)=>refresh(()=>state=v??state)),
    TextField(controller:note,decoration:const InputDecoration(labelText:'Notes / source'))
   ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
    FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save'))])));
  if(ok==true&&name.text.trim().isNotEmpty){
   setState(()=>custom.add(Holiday(id:DateTime.now().microsecondsSinceEpoch.toString(),date:date,
    name:name.text.trim(),type:type,state:state,note:note.text.trim(),cities:date.year==2027&&selectedCity!=null?[selectedCity!]:const [])));
   await _persist();if(reminders)await _scheduleReminders();
  }
 }
 Future<void> _exportPdf() async {
  final pdf=pw.Document();
  final list=holidaysForYear(month.year).where((h)=>h.date.month==month.month).toList();
  final lastDay=DateTime(month.year,month.month+1,0).day;
  for(var n=1;n<=lastDay;n++){
   final d=DateTime(month.year,month.month,n),off=offLabel(d);
   if(off!=null)list.add(Holiday(id:'weekly-${DateFormat('yyyyMMdd').format(d)}',date:d,name:'$off bank closure',type:'RBI weekly closure',state:selectedState,cities:selectedCity==null?const []:[selectedCity!]));
  }
  list.sort((a,b)=>a.date.compareTo(b.date));
  final place=month.year==2027?(selectedCity??selectedState):selectedState;
  pdf.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,build:(ctx)=>[
   pw.Container(padding:const pw.EdgeInsets.all(18),decoration:const pw.BoxDecoration(color:PdfColor.fromInt(0xFF0C3852)),child:pw.Row(children:[
    pw.Container(width:42,height:42,alignment:pw.Alignment.center,decoration:const pw.BoxDecoration(color:PdfColor.fromInt(0xFFD9B46E),borderRadius:pw.BorderRadius.all(pw.Radius.circular(13))),child:pw.Text('KD',style:pw.TextStyle(color:const PdfColor.fromInt(0xFF0C3852),fontSize:13,fontWeight:pw.FontWeight.bold))),
    pw.SizedBox(width:12),pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[pw.Text('All Indian Bank Holiday',style:pw.TextStyle(color:PdfColors.white,fontSize:20,fontWeight:pw.FontWeight.bold)),pw.Text('A Banking Holiday Calendar Initiative by KD INFO',style:const pw.TextStyle(color:PdfColors.white,fontSize:9))])])),
   pw.SizedBox(height:18),pw.Text('${DateFormat('MMMM yyyy').format(month)} · $place',style:pw.TextStyle(fontSize:17,fontWeight:pw.FontWeight.bold,color:const PdfColor.fromInt(0xFF0C3852))),
   if(month.year==2027)pw.Text('State / UT: $selectedState · RBI centre: ${selectedCity??'Awaiting Official Notification'}',style:const pw.TextStyle(fontSize:10)),
   if(month.year==2027&&(selectedCity==null||awaitingCities.contains(selectedCity)))pw.Padding(padding:const pw.EdgeInsets.only(top:9),child:pw.Text('Awaiting Official Notification',style:pw.TextStyle(fontSize:11,fontWeight:pw.FontWeight.bold,color:const PdfColor.fromInt(0xFFAA7422)))),
   pw.Text('Generated ${DateFormat('dd MMM yyyy').format(DateTime.now())}',style:const pw.TextStyle(fontSize:9,color:PdfColors.grey)),pw.SizedBox(height:12),
   if(list.isEmpty)pw.Padding(padding:const pw.EdgeInsets.symmetric(vertical:20),child:pw.Text('No verified holiday entries are currently available for this state and month.')),
   if(list.isNotEmpty)pw.Table.fromTextArray(headers:['Date','Weekday','Holiday','Category'],
    data:list.map((h)=>[DateFormat('dd MMM yyyy').format(h.date),DateFormat('EEEE').format(h.date),h.name,h.type]).toList(),
    headerStyle:pw.TextStyle(color:PdfColors.white,fontWeight:pw.FontWeight.bold,fontSize:9),headerDecoration:const pw.BoxDecoration(color:PdfColor.fromInt(0xFF0C3852)),
    cellStyle:const pw.TextStyle(fontSize:9),cellPadding:const pw.EdgeInsets.all(7),border:pw.TableBorder(horizontalInside:const pw.BorderSide(color:PdfColor.fromInt(0xFFE1E7EB),width:.5))),
   pw.SizedBox(height:12),pw.Text(month.year==2027?'Source: uploaded Bank Holidays 2027 reference PDF. City applicability follows the city rows in that document. Moon-based dates may shift.':'Holiday dates follow the 2026 reference data.',style:const pw.TextStyle(fontSize:8,color:PdfColors.grey)),
   if(month.year==2026&&currentSourceUrl.isNotEmpty)pw.UrlLink(destination:currentSourceUrl,child:pw.Text('Open the 2026 reference source',style:const pw.TextStyle(fontSize:8,color:PdfColors.blue)))
  ]));
  final bytes=await pdf.save();
  await Share.shareXFiles([XFile.fromData(bytes,mimeType:'application/pdf',name:'Bank_Holidays_${place.replaceAll(' ','_')}_${DateFormat('yyyy_MM').format(month)}.pdf')],
   subject:'${DateFormat('MMMM yyyy').format(month)} Bank Holidays · $place');
 }
 Future<void> _shareMonth() async {
  final list=holidaysForYear(month.year).where((h)=>h.date.month==month.month).toList();
  final place=month.year==2027?(selectedCity??selectedState):selectedState;
  final text='${DateFormat('MMMM yyyy').format(month)} · $place\n'+
   list.map((h)=>'${DateFormat('dd MMM').format(h.date)} - ${h.name}').join('\n');
  await Share.share(text,subject:'Bank Holiday Calendar');
 }
 void _showDay(DateTime d) {
  final hs=onDate(d),off=offLabel(d);
  showModalBottomSheet(context:context,showDragHandle:true,builder:(ctx)=>Padding(
   padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(DateFormat('EEEE, dd MMMM yyyy').format(d),style:Theme.of(ctx).textTheme.titleLarge),
    if(off!=null)ListTile(leading:const Icon(Icons.weekend),title:Text(off),subtitle:const Text('Weekly off')),
    if(hs.isEmpty&&off==null)const Padding(padding:EdgeInsets.all(12),child:Text('No holiday entry loaded for this date.')),
    ...hs.map((h)=>ListTile(leading:const Icon(Icons.event_busy,color:Colors.red),title:Text(h.name),
      subtitle:Text('${h.type} · ${month.year==2027?selectedCity:h.state}\n${h.note}')))
   ])));
 }
 Widget _legend(Color c,String t)=>Row(mainAxisSize:MainAxisSize.min,children:[
  Container(width:8,height:8,decoration:BoxDecoration(color:c,shape:BoxShape.circle)),
  const SizedBox(width:5),Text(t,style:const TextStyle(fontSize:10,color:Colors.blueGrey))]);
 List<Widget> _calendarCells(){
  final first=DateTime(month.year,month.month,1),offset=first.weekday%7;
  final days=DateTime(month.year,month.month+1,0).day,count=((offset+days+6)~/7)*7;
  return List.generate(count,(i){
   final n=i-offset+1;if(n<1||n>days)return const SizedBox(height:46);
   final d=DateTime(month.year,month.month,n),hs=onDate(d),off=offLabel(d),sel=same(d,selectedDate);
   final color=hs.isNotEmpty?const Color(0xFFD94C4C):off!=null?const Color(0xFF557DA8):const Color(0xFF26384C);
   return InkWell(onTap:(){setState(()=>selectedDate=d);_showDay(d);},child:Container(height:46,margin:const EdgeInsets.all(2),
    decoration:BoxDecoration(color:sel?const Color(0xFF123B66):Colors.white,borderRadius:BorderRadius.circular(10),
     border:Border.all(color:sel?const Color(0xFF123B66):const Color(0xFFE7ECF2))),
    child:Stack(children:[Center(child:Text('$n',style:TextStyle(fontWeight:FontWeight.bold,color:sel?Colors.white:color))),
     if(hs.isNotEmpty||off!=null)Positioned(bottom:4,left:0,right:0,child:Center(child:Container(width:5,height:5,
      decoration:BoxDecoration(shape:BoxShape.circle,color:sel?Colors.white:color))))])));
  });
 }

 @override Widget build(BuildContext context){
  final monthList=holidaysForYear(month.year).where((h)=>h.date.month==month.month&&
   (query.isEmpty||h.name.toLowerCase().contains(query.toLowerCase()))).toList();
  final annual=holidaysForYear(selectedYear);
  final stateCities=cityStates.entries.where((e)=>e.value==selectedState).map((e)=>e.key).toList();
  return Scaffold(appBar:AppBar(toolbarHeight:72,title:const Row(children:[BrandMark(),SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
   Text('All Indian Bank Holiday',style:TextStyle(fontWeight:FontWeight.bold,fontSize:16)),
   Text('A Banking Holiday Calendar Initiative by KD INFO',style:TextStyle(fontSize:9))]))]),
   actions:[IconButton(tooltip:'Share month',onPressed:_shareMonth,icon:const Icon(Icons.share_outlined)),
    IconButton(tooltip:'Download this month PDF',onPressed:_exportPdf,icon:const Icon(Icons.picture_as_pdf_outlined))]),
   floatingActionButton:FloatingActionButton.extended(onPressed:_addHoliday,icon:const Icon(Icons.add),label:const Text('Add holiday')),
   body:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(16),children:[
    Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF0C3852),Color(0xFF17617B)],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(22)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     const Text('YOUR BANKING YEAR, AT A GLANCE',style:TextStyle(color:Color(0xFFD8B678),fontSize:10,fontWeight:FontWeight.bold,letterSpacing:1)),
     const SizedBox(height:8),Text('Plan with confidence.',style:Theme.of(context).textTheme.headlineSmall?.copyWith(color:Colors.white,fontWeight:FontWeight.w700)),
     const SizedBox(height:4),Text('Explore official bank holidays by state and month.',style:TextStyle(color:Colors.white70,fontSize:12)),
     const SizedBox(height:16),const Text('SELECT STATE / UNION TERRITORY',style:TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.bold,letterSpacing:1)),
     const SizedBox(height:6),DropdownButtonFormField<String>(value:selectedState,isExpanded:true,
      decoration:const InputDecoration(prefixIcon:Icon(Icons.location_on_outlined),border:OutlineInputBorder()),
      items:states.map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v){if(v!=null)_changeState(v);}),
     if(selectedYear==2027)...[
      const SizedBox(height:10),
      if(stateCities.isNotEmpty)DropdownButtonFormField<String>(value:selectedCity,isExpanded:true,
       decoration:const InputDecoration(prefixIcon:Icon(Icons.location_city),labelText:'RBI city'),
       items:stateCities.map((city)=>DropdownMenuItem(value:city,child:Text(awaitingCities.contains(city)?'$city · Awaiting Official Notification':city,overflow:TextOverflow.ellipsis))).toList(),
       onChanged:(v){if(v!=null)_changeCity(v);}),
      if(stateCities.isEmpty)const Padding(padding:EdgeInsets.only(top:10),child:Text('Awaiting Official Notification',style:TextStyle(color:Color(0xFFFFDDA2),fontWeight:FontWeight.w700)))
     ],
     const SizedBox(height:12),Row(children:[const Text('Calendar year',style:TextStyle(fontWeight:FontWeight.w600,color:Colors.white)),
      const Spacer(),DropdownButton<int>(value:selectedYear,style:const TextStyle(color:Colors.white),items:List.generate(5,(i)=>2026+i).map((y)=>DropdownMenuItem(value:y,child:Text('$y'))).toList(),
       onChanged:(v){if(v!=null)_changeYear(v);})]),
     SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Holiday reminders',style:TextStyle(color:Colors.white)),
      subtitle:const Text('Notify at 9 AM one day before listed holidays',style:TextStyle(color:Colors.white70)),value:reminders,onChanged:_toggleReminders)
    ])),
    const SizedBox(height:12),
    Card(elevation:0,child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[
     Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
      IconButton(onPressed:()=>setState(()=>month=DateTime(month.year,month.month-1)),icon:const Icon(Icons.chevron_left)),
      Column(children:[Text(DateFormat('MMMM').format(month),style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
       Text('${month.year}',style:const TextStyle(color:Colors.blueGrey))]),
      IconButton(onPressed:()=>setState(()=>month=DateTime(month.year,month.month+1)),icon:const Icon(Icons.chevron_right))]),
     Row(children:['SUN','MON','TUE','WED','THU','FRI','SAT'].map((d)=>Expanded(child:Center(
      child:Text(d,style:const TextStyle(fontSize:10,fontWeight:FontWeight.bold,color:Colors.blueGrey))))).toList()),
     const SizedBox(height:8),GridView.count(crossAxisCount:7,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),
      childAspectRatio:.95,children:_calendarCells()),
     const SizedBox(height:8),Wrap(spacing:14,children:[
      _legend(const Color(0xFFD94C4C),'Holiday'),_legend(const Color(0xFF557DA8),'Weekly off')])
    ]))),
    const SizedBox(height:14),Row(children:[const Text('HOLIDAYS THIS MONTH',style:TextStyle(fontWeight:FontWeight.bold)),
     const Spacer(),Text('${monthList.length} listed',style:const TextStyle(color:Colors.blueGrey,fontSize:12))]),
    if(month.year==2027&&(selectedCity==null||awaitingCities.contains(selectedCity)))Padding(padding:const EdgeInsets.only(top:8),child:Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xFFFFF5E4),borderRadius:BorderRadius.circular(14)),child:const Row(children:[Icon(Icons.hourglass_top_rounded,color:Color(0xFFAA7422),size:18),SizedBox(width:8),Expanded(child:Text('Awaiting Official Notification',style:TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:Color(0xFF77551F))))]))),
    const SizedBox(height:8),TextField(onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(
     hintText:'Search holidays',prefixIcon:const Icon(Icons.search),filled:true,fillColor:Colors.white,
     border:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:BorderSide.none))),
    const SizedBox(height:8),
    if(monthList.isEmpty)Card(elevation:0,child:Padding(padding:const EdgeInsets.all(16),
     child:Text(month.year==2027&&(selectedCity==null||awaitingCities.contains(selectedCity))?'Awaiting Official Notification':'No city-specific holiday is listed for this month in the uploaded 2027 reference.'))),
    ...monthList.map((h)=>Card(elevation:0,child:ListTile(leading:CircleAvatar(backgroundColor:const Color(0xFFFFEEEE),
     child:Text(DateFormat('dd').format(h.date),style:const TextStyle(color:Color(0xFFB43C3C),fontWeight:FontWeight.bold))),
     title:Text(h.name),subtitle:Text('${DateFormat('dd MMM').format(h.date)} · ${h.type}${h.lunar?' · Lunar date':''}'),
     onTap:()=>_showDay(h.date)))),
    const SizedBox(height:16),Row(children:[Text('ANNUAL OVERVIEW · $selectedYear',style:const TextStyle(fontWeight:FontWeight.bold)),
     const Spacer(),Text('${annual.length} entries',style:const TextStyle(color:Colors.blueGrey,fontSize:12))]),
    const SizedBox(height:8),
    ...List.generate(12,(i){final m=i+1;final count=annual.where((h)=>h.date.month==m).length;
     return Card(elevation:0,child:ListTile(leading:const Icon(Icons.calendar_month,color:Color(0xFF123B66)),
      title:Text(DateFormat('MMMM').format(DateTime(selectedYear,m))),trailing:Text('$count holidays'),
      onTap:()=>setState(()=>month=DateTime(selectedYear,m))));}),
    const SizedBox(height:12),
    Card(elevation:0,child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     const Text('DATA SOURCE & IMPORTANT NOTE',style:TextStyle(fontWeight:FontWeight.bold)),
     const SizedBox(height:6),const Text('2027 date and city coverage is transcribed from the uploaded six-page Bank Holidays 2027 reference. The document names 30 RBI cities and marks Belapur, Bhopal, Chandigarh, and Srinagar as awaiting dates.'),
     if(month.year==2027)const Text('Sundays and second/fourth Saturdays are shown as weekly bank closures. Other states and UTs without a city in the PDF remain Awaiting Official Notification.')
     else TextButton.icon(onPressed:()=>Share.share(currentSourceUrl),icon:const Icon(Icons.link),label:const Text('Share 2026 reference source'))
    ]))),
    const SizedBox(height:80)
   ]));
 }
}

class BrandMark extends StatelessWidget {
 const BrandMark({super.key,this.size=42});
 final double size;
 @override Widget build(BuildContext context)=>Container(width:size,height:size,decoration:BoxDecoration(
  gradient:const LinearGradient(colors:[Color(0xFFD9B46E),Color(0xFFB98235)],begin:Alignment.topLeft,end:Alignment.bottomRight),
  borderRadius:BorderRadius.circular(size*.32)),child:Stack(alignment:Alignment.center,children:[
   Icon(Icons.account_balance_rounded,color:const Color(0xFF12364B),size:size*.58),
   Positioned(bottom:size*.08,child:Text('KD',style:TextStyle(fontSize:size*.14,fontWeight:FontWeight.w900,color:const Color(0xFF12364B))))
  ]));
}

