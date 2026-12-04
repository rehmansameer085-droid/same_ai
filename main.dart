import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image_picker/image_picker.dart';

const apiBase = String.fromEnvironment('SAM_API_BASE', defaultValue: '');

void main() => runApp(const SamApp());

class SamApp extends StatelessWidget {
  const SamApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'SAM AI',
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF050B18),
      colorScheme: const ColorScheme.dark(primary: Color(0xFF00C8FF), secondary: Color(0xFF00C8FF)),
    ), home: const ChatScreen());
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override State<ChatScreen> createState() => _ChatScreenState();
}
class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final speech = stt.SpeechToText();
  final tts = FlutterTts();
  final picker = ImagePicker();
  final messages = <Map<String,String>>[
    {'role':'assistant','text':'Hello! I am SAM AI. How can I help you?'}
  ];
  bool busy = false, listening = false;
  File? photo;

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty || busy) return;
    setState(() { messages.add({'role':'user','text':text}); input.clear(); busy=true; });
    try {
      if (apiBase.isEmpty) {
        throw Exception('Backend URL is not configured. Build the app with --dart-define=SAM_API_BASE=https://YOUR_BACKEND_URL');
      }
      final res = await http.post(Uri.parse('$apiBase/chat'),
        headers: {'Content-Type':'application/json'},
        body: jsonEncode({'message':text}));
      if (res.statusCode < 200 || res.statusCode >= 300) throw Exception('Server error ${res.statusCode}: ${res.body}');
      final data = jsonDecode(res.body) as Map<String,dynamic>;
      setState(() => messages.add({'role':'assistant','text':(data['reply'] ?? 'No reply').toString()}));
    } catch(e) {
      setState(() => messages.add({'role':'assistant','text':'Setup needed: $e'}));
    } finally {
      setState(() => busy=false);
      await Future.delayed(const Duration(milliseconds:100));
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds:250), curve: Curves.easeOut);
    }
  }

  Future<void> toggleMic() async {
    if (listening) { await speech.stop(); setState(()=>listening=false); return; }
    final ok = await speech.initialize();
    if (!ok) { setState(()=>messages.add({'role':'assistant','text':'Speech recognition is not available on this device.'})); return; }
    setState(()=>listening=true);
    await speech.listen(onResult:(r){ setState(()=>input.text=r.recognizedWords); if(r.finalResult) setState(()=>listening=false); });
  }
  Future<void> pickPhoto() async {
    final x = await picker.pickImage(source: ImageSource.gallery);
    if (x != null) setState(()=>photo=File(x.path));
  }
  @override void dispose(){ input.dispose(); scroll.dispose(); speech.stop(); tts.stop(); super.dispose(); }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor: const Color(0xFF07172A), title: const Row(children:[
      Icon(Icons.blur_circular,color:Color(0xFF00C8FF),size:30), SizedBox(width:10),
      Text('SAM AI',style:TextStyle(letterSpacing:3,fontWeight:FontWeight.bold))
    ]), actions:[IconButton(onPressed:()=>tts.stop(),icon:const Icon(Icons.volume_off))]),
    body: Column(children:[
      Container(width:double.infinity,padding:const EdgeInsets.all(14),child:const Text('PERSONAL AI ASSISTANT  •  ONLINE INTERFACE',style:TextStyle(color:Color(0xFF00C8FF),fontSize:11,letterSpacing:1.5))),
      Expanded(child:ListView.builder(controller:scroll,padding:const EdgeInsets.all(14),itemCount:messages.length,itemBuilder:(c,i){
        final m=messages[i]; final user=m['role']=='user';
        return Align(alignment:user?Alignment.centerRight:Alignment.centerLeft,child:Container(
          constraints:const BoxConstraints(maxWidth:320),margin:const EdgeInsets.symmetric(vertical:7),
          padding:const EdgeInsets.all(13),decoration:BoxDecoration(
            color:user?const Color(0xFF123B58):const Color(0xFF101E31),
            border:Border.all(color:const Color(0xFF00A9D8).withOpacity(.45)),borderRadius:BorderRadius.circular(16)),
          child:Text(m['text']??'',style:const TextStyle(fontSize:15,height:1.4))));
      })),
      if(photo!=null) Padding(padding:const EdgeInsets.all(8),child:Row(children:[const Icon(Icons.image,color:Color(0xFF00C8FF)),const SizedBox(width:8),Expanded(child:Text(photo!.path.split('/').last,overflow:TextOverflow.ellipsis)),IconButton(onPressed:()=>setState(()=>photo=null),icon:const Icon(Icons.close))])),
      SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(10,8,10,12),child:Row(children:[
        IconButton(onPressed:pickPhoto,icon:const Icon(Icons.camera_alt_outlined,color:Color(0xFF00C8FF))),
        IconButton(onPressed:toggleMic,icon:Icon(listening?Icons.mic:Icons.mic_none,color:listening?Colors.red:const Color(0xFF00C8FF))),
        Expanded(child:TextField(controller:input,minLines:1,maxLines:4,onSubmitted:(_)=>send(),decoration:InputDecoration(hintText:'Ask SAM anything...',filled:true,fillColor:const Color(0xFF101E31),border:OutlineInputBorder(borderRadius:BorderRadius.circular(24),borderSide:BorderSide.none),contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:12)))),
        const SizedBox(width:6),IconButton(onPressed:busy?null:send,icon:Icon(busy?Icons.hourglass_top:Icons.send,color:const Color(0xFF00C8FF)))
      ])))
    ]));
}
