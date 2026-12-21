import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const ScanDataApp());

class ScanDataApp extends StatelessWidget {
  const ScanDataApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF176B52);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ScanData Pro',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
        appBarTheme: const AppBarTheme(
          backgroundColor: green,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
      ),
      home: const ScannerHome(),
    );
  }
}

class ScannerHome extends StatefulWidget {
  const ScannerHome({super.key});

  @override
  State<ScannerHome> createState() => _ScannerHomeState();
}

class _ScannerHomeState extends State<ScannerHome> {
  final _picker = ImagePicker();
  final _textController = TextEditingController();
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  File? _image;
  bool _busy = false;
  String _status = 'Pilih foto atau ambil gambar dokumen.';
  List<String> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _history = prefs.getStringList('scan_history') ?? []);
  }

  Future<void> _saveHistory() async {
    final value = _textController.text.trim();
    if (value.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final items = [value, ..._history].take(30).toList();
    await prefs.setStringList('scan_history', items);
    if (mounted) setState(() => _history = items);
  }

  Future<void> _scan(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 95,
        maxWidth: 2400,
      );
      if (picked == null) return;
      setState(() {
        _busy = true;
        _image = File(picked.path);
        _status = 'Sedang membaca tulisan...';
      });
      final input = InputImage.fromFilePath(picked.path);
      final result = await _recognizer.processImage(input);
      if (!mounted) return;
      setState(() {
        _textController.text = result.text;
        _status = result.text.trim().isEmpty
            ? 'Tulisan belum terbaca. Coba foto lebih terang dan fokus.'
            : 'Pemindaian selesai. Periksa hasil sebelum menyimpan.';
      });
    } catch (e) {
      if (mounted) setState(() => _status = 'Gagal memindai: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareText() async {
    final value = _textController.text.trim();
    if (value.isEmpty) return;
    await Share.share(value, subject: 'Hasil ScanData Pro');
  }

  Future<void> _shareJson() async {
    final value = _textController.text.trim();
    if (value.isEmpty) return;
    final payload = {
      'app': 'ScanData Pro',
      'created_at': DateTime.now().toIso8601String(),
      'raw_text': value,
      'lines': value.split(RegExp(r'\\r?\\n')).where((e) => e.trim().isNotEmpty).toList(),
    };
    await Share.share(
      const JsonEncoder.withIndent('  ').convert(payload),
      subject: 'Data ScanData Pro - JSON',
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _recognizer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ScanData Pro', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Scanner Pintar Universal', style: TextStyle(fontSize: 11)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Riwayat',
            onPressed: () => showModalBottomSheet(
              context: context,
              showDragHandle: true,
              builder: (_) => SafeArea(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    const ListTile(title: Text('Riwayat pemindaian', style: TextStyle(fontWeight: FontWeight.bold))),
                    if (_history.isEmpty)
                      const ListTile(title: Text('Belum ada riwayat.'))
                    else
                      ..._history.map((item) => ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(item, maxLines: 2, overflow: TextOverflow.ellipsis),
                        onTap: () {
                          _textController.text = item;
                          Navigator.pop(context);
                          setState(() => _status = 'Riwayat dimuat. Periksa kembali datanya.');
                        },
                      )),
                  ],
                ),
              ),
            ),
            icon: const Icon(Icons.history),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pindai dokumen', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    const Text('Foto tulisan di kertas atau pilih gambar dari galeri.'),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _busy ? null : () => _scan(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Kamera'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy ? null : () => _scan(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Galeri'),
                          ),
                        ),
                      ],
                    ),
                    if (_image != null) ...[
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(_image!, height: 170, width: double.infinity, fit: BoxFit.cover),
                      ),
                    ],
                    if (_busy) ...[
                      const SizedBox(height: 14),
                      const LinearProgressIndicator(),
                    ],
                    const SizedBox(height: 10),
                    Text(_status, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hasil pembacaan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _textController,
                      onChanged: (_) => setState(() {}),
                      minLines: 7,
                      maxLines: 14,
                      decoration: const InputDecoration(
                        hintText: 'Hasil tulisan yang terbaca akan muncul di sini. Anda dapat mengoreksinya.',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _textController.text.trim().isEmpty ? null : () async {
                            await _saveHistory();
                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Disimpan ke riwayat lokal.')),
                            );
                          },
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Simpan riwayat'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _textController.text.trim().isEmpty ? null : () {
                            Clipboard.setData(ClipboardData(text: _textController.text));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Teks disalin.')),
                            );
                          },
                          icon: const Icon(Icons.copy),
                          label: const Text('Salin teks'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _textController.text.trim().isEmpty ? null : _shareText,
                          icon: const Icon(Icons.share),
                          label: const Text('Bagikan teks'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _textController.text.trim().isEmpty ? null : _shareJson,
                          icon: const Icon(Icons.data_object),
                          label: const Text('Bagikan JSON'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Card(
              elevation: 0,
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Color(0xFF176B52)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Versi awal membaca teks cetak dengan OCR offline. Tulisan tangan, terutama sambung/cursive, belum dijamin akurat. Selalu periksa hasil sebelum dipakai untuk transaksi atau catatan penting.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
