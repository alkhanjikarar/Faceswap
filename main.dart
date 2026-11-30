import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

// غيّر العنوان لعنوان سيرفرك
const serverUrl = 'http://YOUR_SERVER_IP:8000/swap';

void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1F6F6B), useMaterial3: true),
      home: const Directionality(textDirection: TextDirection.rtl, child: SwapPage()),
    ));

class SwapPage extends StatefulWidget {
  const SwapPage({super.key});
  @override
  State<SwapPage> createState() => _SwapPageState();
}

class _SwapPageState extends State<SwapPage> {
  XFile? face, target;
  Uint8List? result;
  bool busy = false;
  String? msg;

  Future<void> pick(bool isFace) async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600);
    if (f == null) return;
    setState(() => isFace ? face = f : target = f);
  }

  Future<void> swap() async {
    setState(() { busy = true; msg = null; result = null; });
    try {
      final req = http.MultipartRequest('POST', Uri.parse(serverUrl))
        ..files.add(await http.MultipartFile.fromPath('face', face!.path))
        ..files.add(await http.MultipartFile.fromPath('target', target!.path));
      final res = await http.Response.fromStream(await req.send());
      if (res.statusCode == 200) {
        result = res.bodyBytes;
      } else {
        msg = 'فشل التبديل. جرّب صور أوضح.';
      }
    } catch (_) {
      msg = 'تعذر الاتصال بالسيرفر.';
    }
    setState(() => busy = false);
  }

  Future<void> save() async {
    try {
      await Gal.putImageBytes(result!);
      setState(() => msg = 'تم الحفظ في المعرض.');
    } catch (_) {
      setState(() => msg = 'تعذر الحفظ.');
    }
  }

  Widget box(String label, XFile? f, bool isFace) => Expanded(
        child: InkWell(
          onTap: () => pick(isFace),
          child: AspectRatio(
            aspectRatio: 0.8,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: f == null
                  ? Center(child: Text(label, textAlign: TextAlign.center))
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(File(f.path), fit: BoxFit.cover)),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ready = face != null && target != null && !busy;
    return Scaffold(
      appBar: AppBar(title: const Text('مبدّل الوجوه')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          box('صورة الوجه\n(اللي تريد تنقله)', face, true),
          const SizedBox(width: 12),
          box('صورة الهدف\n(اللي ينحط عليها)', target, false),
        ]),
        const SizedBox(height: 16),
        FilledButton(onPressed: ready ? swap : null, child: Text(busy ? 'جاري التبديل...' : 'بدّل')),
        if (busy) const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator()),
        if (msg != null) Padding(padding: const EdgeInsets.all(8), child: Text(msg!, textAlign: TextAlign.center)),
        if (result != null) ...[
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(result!)),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: save, child: const Text('حفظ في المعرض')),
        ],
      ]),
    );
  }
}
