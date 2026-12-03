import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const gold = Color(0xFFD8B56A);
const bg = Color(0xFF090909);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  runApp(const LoveApp());
}

class LoveApp extends StatelessWidget {
  const LoveApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'من جوزك 😉 ❤️',
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: gold, secondary: Color(0xFFB77B86), surface: Color(0xFF171411)),
      fontFamily: 'sans-serif', appBarTheme: const AppBarTheme(backgroundColor: bg, foregroundColor: gold)),
    home: const Home(),
  );
}

class Home extends StatefulWidget { const Home({super.key}); @override State<Home> createState()=>_HomeState(); }
class _HomeState extends State<Home> with TickerProviderStateMixin {
  final audio=AudioPlayer(); int tab=0; bool ready=false, musicOn=true, messageUsed=false, photosLocked=false;
  double volume=.55; String message='يا غزالتي الجميلة، وجودك في حياتي أجمل حكاية. كل يوم معك نعمة، وكل لحظة بقربك عيد. أحبك اليوم وبكرة وكل العمر ❤️';
  List<String> photos=[]; final picker=ImagePicker();
  late final AnimationController hearts=AnimationController(vsync:this,duration:const Duration(seconds:9))..repeat();
  final pages=['رسالة حب','موسيقانا','صورنا','ألعاب الحب','الإعدادات'];
  @override void initState(){super.initState(); _load();}
  Future<void> _load() async {
    final s=await SharedPreferences.getInstance();
    message=s.getString('message')??message; messageUsed=s.getBool('messageUsed')??false;
    photos=s.getStringList('photos')??[]; photosLocked=s.getBool('photosLocked')??false;
    volume=s.getDouble('volume')??.55; musicOn=s.getBool('musicOn')??true;
    try { await audio.setAsset('assets/romantic.wav'); await audio.setLoopMode(LoopMode.one); await audio.setVolume(volume); if(musicOn) await audio.play(); } catch (_) {}
    if(mounted)setState(()=>ready=true);
  }
  Future<void> save() async { final s=await SharedPreferences.getInstance(); await s.setString('message',message); await s.setBool('messageUsed',messageUsed); await s.setStringList('photos',photos); await s.setBool('photosLocked',photosLocked); await s.setDouble('volume',volume); await s.setBool('musicOn',musicOn); }
  Future<void> toggleMusic() async { musicOn=!musicOn; if(musicOn){try{await audio.play();}catch(_){}}else{await audio.pause();} await save(); if(mounted)setState((){}); }
  Future<void> addPhotos() async {
    if(photosLocked){_snack('معرض الصور مقفول نهائيًا حفاظًا على ذكرياتكما');return;}
    try {
      final picked=await picker.pickMultiImage(imageQuality:92);
      if(picked.isEmpty)return;
      final dir=await getApplicationDocumentsDirectory();
      for(final x in picked){final name='memory_${DateTime.now().microsecondsSinceEpoch}_${p.basename(x.path)}'; final dest=p.join(dir.path,name); await File(x.path).copy(dest); photos.add(dest);}
      await save(); if(mounted)setState((){});
    }catch(_){_snack('تعذر إضافة الصور. تحقّق من إذن الوصول للصور.');}
  }
  Future<void> lockPhotos() async {
    if(photos.isEmpty){_snack('أضف صوركما أولًا ثم اقفل المعرض');return;}
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(backgroundColor:const Color(0xFF211B13),title:const Text('قفل المعرض نهائيًا؟'),content:const Text('بعد القفل لن يمكن إضافة الصور أو حذفها من داخل التطبيق.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('رجوع')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('قفل نهائي'))]));
    if(yes==true){photosLocked=true;await save();setState((){});}
  }
  void _snack(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s),backgroundColor:const Color(0xFF40331D)));
  @override void dispose(){hearts.dispose();audio.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final wide=MediaQuery.sizeOf(context).width>700;
    return Directionality(textDirection:TextDirection.rtl,child:Scaffold(
      appBar:AppBar(title:const Text('من جوزك 😉 ❤️',style:TextStyle(fontWeight:FontWeight.bold,letterSpacing:.4)),centerTitle:true,
        actions:[IconButton(tooltip:musicOn?'إيقاف الموسيقى':'تشغيل الموسيقى',onPressed:toggleMusic,icon:Icon(musicOn?Icons.music_note:Icons.music_off,color:gold))]),
      body:!ready?const Center(child:CircularProgressIndicator(color:gold)):Stack(children:[
        Positioned.fill(child:CustomPaint(painter:GlowPainter())),
        AnimatedBuilder(animation:hearts,builder:(c,_)=>Positioned.fill(child:CustomPaint(painter:HeartPainter(hearts.value)))),
        Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:1000),child:AnimatedSwitcher(duration:const Duration(milliseconds:420),child:KeyedSubtree(key:ValueKey(tab),child:_page(wide))))),
      ]),
      bottomNavigationBar:NavigationBar(backgroundColor:const Color(0xFF15120E),indicatorColor:gold.withOpacity(.18),selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),
        destinations:const [NavigationDestination(icon:Icon(Icons.mail_outline),selectedIcon:Icon(Icons.mail),label:'رسالة'),NavigationDestination(icon:Icon(Icons.music_note),label:'موسيقانا'),NavigationDestination(icon:Icon(Icons.photo_library_outlined),label:'صورنا'),NavigationDestination(icon:Icon(Icons.favorite_outline),label:'ألعاب'),NavigationDestination(icon:Icon(Icons.settings_outlined),label:'الإعدادات')]),
    ));
  }
  Widget _page(bool wide)=>Padding(padding:const EdgeInsets.all(18),child: switch(tab){
    0=>_letter(),1=>_music(),2=>_gallery(wide),3=>_games(),_=>_settings()
  });
  Widget _title(String t,String sub)=>Column(children:[Text(t,textAlign:TextAlign.center,style:const TextStyle(color:gold,fontSize:wideFont,fontWeight:FontWeight.bold)),const SizedBox(height:7),Text(sub,textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70,fontSize:14))]);
  Widget _letter()=>SingleChildScrollView(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
    const SizedBox(height:18),const Text('🌹',style:TextStyle(fontSize:48)),_title('إلى غزالتي','من جوز الغزالة بكل الحب'),const SizedBox(height:22),
    Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:const Color(0xFF19150F),borderRadius:BorderRadius.circular(24),border:Border.all(color:gold.withOpacity(.55)),boxShadow:[BoxShadow(color:gold.withOpacity(.08),blurRadius:30)]),
      child:Column(children:[Text(message,textAlign:TextAlign.center,style:const TextStyle(fontSize:20,height:1.9,color:Color(0xFFFFE9BD))),const SizedBox(height:18),if(!messageUsed)OutlinedButton.icon(onPressed:_editMessage,icon:const Icon(Icons.edit),label:const Text('اكتبي رسالتك مرة واحدة')) else const Text('♡ للأبد حكايتنا ♡',style:TextStyle(color:gold,fontSize:16))])),
    const SizedBox(height:22),const Text('«أنتِ أجمل صدفة وأحلى نصيب»',style:TextStyle(color:gold,fontStyle:FontStyle.italic,fontSize:17)),const SizedBox(height:14)
  ]));
  Future<void> _editMessage() async {final c=TextEditingController(text:message);final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(backgroundColor:const Color(0xFF211B13),title:const Text('رسالة من القلب'),content:TextField(controller:c,maxLines:6,maxLength:500,decoration:const InputDecoration(hintText:'اكتب رسالتك...')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:const Text('حفظ مرة واحدة'))])); if(result!=null&&result.isNotEmpty){message=result;messageUsed=true;await save();setState((){});}}
  Widget _music()=>Center(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
    const Icon(Icons.album_rounded,size:112,color:gold),const SizedBox(height:20),_title('موسيقانا','لحن هادئ يعمل دون إنترنت'),const SizedBox(height:30),
    IconButton.filledTonal(onPressed:toggleMusic,icon:Icon(musicOn?Icons.pause_rounded:Icons.play_arrow_rounded,size:42),iconSize:64,style:IconButton.styleFrom(backgroundColor:gold.withOpacity(.2),foregroundColor:gold)),
    const SizedBox(height:24),Text(musicOn?'الموسيقى تعمل':'الموسيقى متوقفة',style:const TextStyle(color:gold,fontSize:18)),const SizedBox(height:20),
    Row(children:[const Icon(Icons.volume_down,color:gold),Expanded(child:Slider(value:volume,min:0,max:1,onChanged:(v)async{volume=v;await audio.setVolume(v);await save();setState((){});})),const Icon(Icons.volume_up,color:gold)]),
    const Text('تبدأ تلقائيًا عند فتح التطبيق حسب سماح نظام أندرويد',textAlign:TextAlign.center,style:TextStyle(color:Colors.white54))
  ]));
  Widget _gallery(bool wide)=>Column(children:[
    _title('ذكرياتنا الجميلة','صور تبقى قريبة من القلب'),const SizedBox(height:16),
    Row(mainAxisAlignment:MainAxisAlignment.center,children:[FilledButton.icon(onPressed:photosLocked?null:addPhotos,icon:const Icon(Icons.add_photo_alternate),label:const Text('إضافة صور')),const SizedBox(width:10),if(!photosLocked&&photos.isNotEmpty)OutlinedButton.icon(onPressed:lockPhotos,icon:const Icon(Icons.lock_outline),label:const Text('قفل المعرض'))]),
    if(photosLocked)const Padding(padding:EdgeInsets.all(8),child:Text('🔒 المعرض مقفول ولا يمكن تغيير محتواه',style:TextStyle(color:gold))),
    const SizedBox(height:12),Expanded(child:photos.isEmpty?const Center(child:Text('ستظهر صوركما هنا ❤️',style:TextStyle(color:Colors.white54))):GridView.builder(gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:wide?4:2,crossAxisSpacing:12,mainAxisSpacing:12),itemCount:photos.length,itemBuilder:(c,i)=>ClipRRect(borderRadius:BorderRadius.circular(18),child:Stack(fit:StackFit.expand,children:[Image.file(File(photos[i]),fit:BoxFit.cover,errorBuilder:(c,e,s)=>const ColoredBox(color:Colors.black26,child:Icon(Icons.broken_image))),if(!photosLocked)Positioned(top:4,left:4,child:IconButton.filled(onPressed:()async{final f=File(photos[i]);if(await f.exists())await f.delete();photos.removeAt(i);await save();setState((){});},icon:const Icon(Icons.delete_outline),style:IconButton.styleFrom(backgroundColor:Colors.black54,foregroundColor:Colors.white))) ]))))),
  ]);
  final List<Map<String,String>> games=[
    {'t':'اختبار قلبك','q':'ما الشيء الذي يجعل الحب يكبر؟','a':'الاهتمام الصغير كل يوم، والصدق، والاحتواء ❤️'},
    {'t':'رسالة حظك','q':'افتحي رسالة اليوم','a':'اليوم يحمل لكِ ابتسامة جميلة؛ تذكري أنكِ محبوبة أكثر مما تتخيلين 🌷'},
    {'t':'اختاري وردتك','q':'أي وردة تشبه مزاجك؟','a':'اختيارك جميل مثلك! خلي يومك مليان ألوان وفرح 🌹'},
    {'t':'تحدي الابتسامة','q':'خذي نفسًا عميقًا وابتسمي 5 ثوانٍ','a':'تم التحدي! ابتسامتك أحلى إنجاز اليوم 😊'},
    {'t':'لغز المشاعر','q':'شيء يزيد كلما تقاسمناه ولا ينقص، ما هو؟','a':'الحب والفرح! كلما شاركناهما زادا 💛'},
    {'t':'صندوق الأمنيات','q':'تمني أمنية من قلبك ثم اضغطي كشف','a':'أتمنى أن تتحقق أمنيتك وتكون أيامك أحنّ وأجمل ✨'},
    {'t':'بطاقة الدلال','q':'هل أنتِ مستعدة لجرعة دلال؟','a':'أنتِ أميرة الحكاية، وتستحقين وردًا وكلامًا حلوًا كل يوم 👑'},
  ];
  Widget _games()=>Column(children:[_title('ألعاب الحب','سبع لحظات لطيفة… لكِ وحدك'),const SizedBox(height:14),Expanded(child:ListView.separated(itemCount:games.length,separatorBuilder:(c,i)=>const SizedBox(height:10),itemBuilder:(c,i)=>Card(color:const Color(0xFF19150F),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),side:BorderSide(color:gold.withOpacity(.25))),child:ListTile(leading:CircleAvatar(backgroundColor:gold.withOpacity(.15),child:Text('${i+1}',style:const TextStyle(color:gold))),title:Text(games[i]['t']!,style:const TextStyle(color:gold,fontWeight:FontWeight.bold)),subtitle:Text(games[i]['q']!),trailing:const Icon(Icons.arrow_forward_ios,color:gold,size:16),onTap:()=>_playGame(i)))))]));
  void _playGame(int i){final g=games[i];showDialog(context:context,builder:(c)=>AlertDialog(backgroundColor:const Color(0xFF211B13),title:Text(g['t']!,style:const TextStyle(color:gold)),content:Column(mainAxisSize:MainAxisSize.min,children:[Text(g['q']!,style:const TextStyle(fontSize:17)),const SizedBox(height:18),Text(g['a']!,textAlign:TextAlign.center,style:const TextStyle(height:1.6,color:Color(0xFFFFE9BD)))]),actions:[FilledButton(onPressed:()=>Navigator.pop(c),child:const Text('حلوة اللعبة ❤️'))]));}
  Widget _settings()=>ListView(children:[
    _title('إعدادات حكايتنا','كل شيء محفوظ على هذا الجهاز'),const SizedBox(height:18),
    SwitchListTile(activeColor:gold,title:const Text('تشغيل الموسيقى تلقائيًا'),subtitle:const Text('عند فتح التطبيق'),value:musicOn,onChanged:(v)async{musicOn=v;if(v){try{await audio.play();}catch(_){}}else{await audio.pause();}await save();setState((){});}),
    ListTile(leading:const Icon(Icons.volume_up,color:gold),title:const Text('مستوى الصوت'),subtitle:Slider(value:volume,min:0,max:1,onChanged:(v)async{volume=v;await audio.setVolume(v);await save();setState((){});})),
    ListTile(leading:const Icon(Icons.lock,color:gold),title:const Text('حالة معرض الصور'),subtitle:Text(photosLocked?'مقفل نهائيًا':'يمكنك إضافة الصور ثم قفله')),
    const Divider(color:gold),const ListTile(leading:Icon(Icons.favorite,color:gold),title:Text('صُنع بكل الحب'),subtitle:Text('من جوزك 😉 ❤️')),
    const Padding(padding:EdgeInsets.all(12),child:Text('ملاحظة: تشغيل الموسيقى تلقائيًا قد يخضع لقيود إصدار أندرويد ووضع توفير الطاقة.',style:TextStyle(color:Colors.white54)))
  ]);
}
const double wideFont=27;
class GlowPainter extends CustomPainter {
 @override void paint(Canvas c,Size s){final p=Paint()..shader=RadialGradient(colors:[gold.withOpacity(.09),Colors.transparent]).createShader(Rect.fromCircle(center:Offset(s.width*.5,s.height*.38),radius:s.shortestSide*.7));c.drawRect(Offset.zero& s,p);}
 @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}
class HeartPainter extends CustomPainter {
 final double t; HeartPainter(this.t);
 @override void paint(Canvas c,Size s){final p=Paint()..color=const Color(0xFFD8B56A).withOpacity(.18);for(int i=0;i<13;i++){final x=((i*83.7)%s.width);final y=((t* (s.height+100)+i*97)%(s.height+100))-40; final size=5+(i%4)*2;c.save();c.translate(x,y);c.rotate(sin(t*6+i)*.2);final path=Path()..moveTo(0,size*.35)..cubicTo(-size*1.3,-size*.7,-size*1.6,size*.8,0,size*1.5)..cubicTo(size*1.6,size*.8,size*1.3,-size*.7,0,size*.35);c.drawPath(path,p);c.restore();}}
 @override bool shouldRepaint(covariant HeartPainter old)=>old.t!=t;
}
