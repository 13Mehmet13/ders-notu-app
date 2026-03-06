import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class UploadNoteScreen extends StatefulWidget {
  const UploadNoteScreen({super.key});

  @override
  State<UploadNoteScreen> createState() => _UploadNoteScreenState();
}

class _UploadNoteScreenState extends State<UploadNoteScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  int _categoryId = 1;

  PlatformFile? _file;
  bool _loading = false;

  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ["pdf"],
      withData: true,
    );
    if (result != null) {
      setState(() => _file = result.files.single);
    }
  }

  Future<void> _upload() async {
    if (_file == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("PDF seç")));
      return;
    }
    if (_title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Başlık gir")));
      return;
    }

    setState(() => _loading = true);
    try {
      await ApiService.uploadNote(
        title: _title.text.trim(),
        description: _desc.text.trim(),
        categoryId: _categoryId,
        file: _file!,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Yüklendi ✅")));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll("Exception: ", ""))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Not Yükle")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: "Başlık"),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _desc,
              maxLines: 3,
              decoration: const InputDecoration(labelText: "Açıklama"),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _categoryId,
              items: const [
                DropdownMenuItem(value: 1, child: Text("Matematik")),
                DropdownMenuItem(value: 2, child: Text("Fizik")),
                DropdownMenuItem(value: 3, child: Text("Programlama")),
                DropdownMenuItem(value: 4, child: Text("Veri Yapıları")),
              ],
              onChanged: (v) => setState(() => _categoryId = v ?? 1),
              decoration: const InputDecoration(labelText: "Kategori"),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _pickPdf,
              icon: const Icon(Icons.picture_as_pdf),
              label: Text(_file == null ? "PDF Seç" : "Seçildi: ${_file!.name}"),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _upload,
                child: Text(_loading ? "Yükleniyor..." : "Yükle"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}