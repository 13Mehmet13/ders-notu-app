import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';

class NoteCard extends StatefulWidget {
  final Map<String, dynamic> note;
  final VoidCallback onChanged;

  const NoteCard({
    super.key,
    required this.note,
    required this.onChanged,
  });

  @override
  State<NoteCard> createState() => _NoteCardState();
}

class _NoteCardState extends State<NoteCard> {
  bool _liking = false;
  bool _opening = false;
  bool _downloading = false;
  bool _rating = false;

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Future<void> _like() async {
    setState(() => _liking = true);
    try {
      await ApiService.toggleLike(widget.note["id"]);
      widget.onChanged();
    } catch (e) {
      _snack(e.toString().replaceAll("Exception: ", ""));
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  Future<void> _rate(int value) async {
    setState(() => _rating = true);
    try {
      await ApiService.rateNote(
        noteId: widget.note["id"],
        rating: value,
      );
      _snack("Puan verildi: $value yıldız");
      widget.onChanged();
    } catch (e) {
      _snack(e.toString().replaceAll("Exception: ", ""));
    } finally {
      if (mounted) setState(() => _rating = false);
    }
  }

  String _viewUrl() {
    return widget.note["file_url"]?.toString() ?? "";
  }

  String _downloadUrl() {
    final direct = widget.note["download_url"]?.toString() ?? "";
    if (direct.isNotEmpty) return direct;

    final fileUrl = _viewUrl();
    if (fileUrl.isEmpty) return "";

    return fileUrl.contains("/raw/upload/")
        ? fileUrl.replaceFirst("/raw/upload/", "/raw/upload/fl_attachment/")
        : fileUrl;
  }

  Future<void> _openPdf() async {
    final url = _viewUrl();
    if (url.isEmpty) return _snack("PDF linki bulunamadı");

    setState(() => _opening = true);
    try {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: "_blank",
      );
      if (!ok) _snack("PDF açılamadı");
    } catch (e) {
      _snack("Hata: $e");
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _downloadPdf() async {
    final url = _downloadUrl();
    if (url.isEmpty) return _snack("İndirme linki bulunamadı");

    setState(() => _downloading = true);
    try {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: "_blank",
      );
      if (!ok) _snack("İndirme başlatılamadı");
    } catch (e) {
      _snack("Hata: $e");
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Widget _buildStarRow(double avgRating) {
    return Row(
      children: List.generate(5, (index) {
        final star = index + 1;
        final filled = star <= avgRating.round();

        return IconButton(
          onPressed: _rating ? null : () => _rate(star),
          splashRadius: 18,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          icon: Icon(
            filled ? Icons.star : Icons.star_border,
            color: Colors.amber,
            size: 22,
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.note["title"]?.toString() ?? "";
    final desc = widget.note["description"]?.toString() ?? "";
    final likes = widget.note["likes_count"]?.toString() ?? "0";
    final user = widget.note["user_name"]?.toString() ?? "";
    final cat = widget.note["category_name"]?.toString() ?? "";

    final ratingAvg =
        double.tryParse(widget.note["rating_avg"]?.toString() ?? "0") ?? 0.0;
    final ratingCount = widget.note["rating_count"]?.toString() ?? "0";

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            if (cat.isNotEmpty)
              Text(
                "Kategori: $cat",
                style: const TextStyle(fontSize: 13),
              ),
            if (user.isNotEmpty)
              Text(
                "Yükleyen: $user",
                style: const TextStyle(fontSize: 13),
              ),
            const SizedBox(height: 8),
            if (desc.isNotEmpty)
              Text(
                desc,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),

            const SizedBox(height: 10),

            Row(
              children: [
                _buildStarRow(ratingAvg),
                const SizedBox(width: 8),
                Text(
                  "${ratingAvg.toStringAsFixed(1)} / 5 ($ratingCount oy)",
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _liking ? null : _like,
                  icon: const Icon(Icons.thumb_up),
                  label: Text(_liking ? "..." : "Beğen ($likes)"),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _opening ? null : _openPdf,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: Text(_opening ? "Açılıyor..." : "PDF Aç"),
                ),
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: _downloading ? null : _downloadPdf,
                  icon: const Icon(Icons.download),
                  label: Text(_downloading ? "İndiriliyor..." : "İndir"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}