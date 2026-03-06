import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/note_card.dart';

class NotesHomeScreen extends StatefulWidget {
  const NotesHomeScreen({super.key});

  @override
  State<NotesHomeScreen> createState() => _NotesHomeScreenState();
}

class _NotesHomeScreenState extends State<NotesHomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  bool _loading = true;
  List<dynamic> _notes = [];
  int? _myUserId;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() {
      if (!_tab.indexIsChanging) _load();
    });
    _init();
  }

  Future<void> _init() async {
    _myUserId = await ApiService.getUserId();
    await _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final sort = _tab.index == 0 ? "new" : "popular";
      _notes = await ApiService.getNotes(sort: sort);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll("Exception: ", ""))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, "/login");
  }

  Future<void> _confirmDelete(Map<String, dynamic> note) async {
    final noteId = note["id"];
    final ownerId = note["user_id"];

    // sadece paylaşan silebilsin
    if (_myUserId == null || ownerId != _myUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Sadece paylaşan kişi silebilir.")),
      );
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Not Sil"),
        content: const Text("Bu notu silmek istediğine emin misin?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Vazgeç"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Sil"),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await ApiService.deleteNote(noteId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Not silindi ✅")),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll("Exception: ", ""))),
      );
    }
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Ders Notları"),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(text: "Yeni"),
            Tab(text: "Popüler"),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, "/upload").then((_) => _load()),
            icon: const Icon(Icons.upload_file),
            tooltip: "Not Yükle",
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: "Çıkış",
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _notes.length,
          itemBuilder: (context, i) {
            final note = _notes[i] as Map<String, dynamic>;

            return GestureDetector(
              onLongPress: () => _confirmDelete(note),
              child: NoteCard(
                note: note,
                onChanged: _load,
              ),
            );
          },
        ),
      ),
    );
  }
}