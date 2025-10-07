import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';

class AyatCard extends StatefulWidget {
  final dynamic ayat;
  final int surahNomor;
  final String surahNama;
  final bool showTranslation;
  final bool showTransliteration;
  final double arabicFontSize;
  final VoidCallback onBookmarkChanged;
  final VoidCallback onTap;

  const AyatCard({
    super.key,
    required this.ayat,
    required this.surahNomor,
    required this.surahNama,
    required this.showTranslation,
    required this.showTransliteration,
    required this.arabicFontSize,
    required this.onBookmarkChanged,
    required this.onTap,
  });

  @override
  State<AyatCard> createState() => _AyatCardState();
}

class _AyatCardState extends State<AyatCard> {
  bool _isBookmarked = false;

  @override
  void initState() {
    super.initState();
    _checkBookmark();
  }

  Future<void> _checkBookmark() async {
    final bookmarked = await isBookmarked(
      widget.surahNomor,
      widget.ayat['nomor'],
    );
    if (mounted) {
      setState(() {
        _isBookmarked = bookmarked;
      });
    }
  }

  void _showAyatOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: Icon(
                  _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: Colors.teal,
                ),
                title: Text(_isBookmarked ? "Hapus Bookmark" : "Bookmark Ayat"),
                onTap: () async {
                  if (_isBookmarked) {
                    await deleteBookmark(
                      widget.surahNomor,
                      widget.ayat['nomor'],
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Bookmark dihapus"),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  } else {
                    await saveBookmark(
                      Bookmark(
                        surah: widget.surahNomor,
                        ayat: widget.ayat['nomor'],
                        namaSurah: widget.surahNama,
                      ),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          "Bookmark: ${widget.surahNama} ayat ${widget.ayat['nomor']}",
                        ),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  }
                  setState(() {
                    _isBookmarked = !_isBookmarked;
                  });
                  widget.onBookmarkChanged();
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy, color: Colors.teal),
                title: const Text("Salin Teks Arab"),
                onTap: () {
                  // Implement copy functionality
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Teks Arab disalin"),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.content_copy, color: Colors.teal),
                title: const Text("Salin Terjemahan"),
                onTap: () {
                  // Implement copy functionality
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Terjemahan disalin"),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.share, color: Colors.teal),
                title: const Text("Bagikan Ayat"),
                onTap: () {
                  // Implement share functionality
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Fitur berbagi segera hadir"),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header dengan nomor dan aksi
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF26A69A), Color(0xFF00897B)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      "${widget.ayat['nomor']}",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          _isBookmarked
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                          color: Colors.teal,
                          size: 24,
                        ),
                        onPressed: () async {
                          if (_isBookmarked) {
                            await deleteBookmark(
                              widget.surahNomor,
                              widget.ayat['nomor'],
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Bookmark dihapus"),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          } else {
                            await saveBookmark(
                              Bookmark(
                                surah: widget.surahNomor,
                                ayat: widget.ayat['nomor'],
                                namaSurah: widget.surahNama,
                              ),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  "Bookmark: ${widget.surahNama} ayat ${widget.ayat['nomor']}",
                                ),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          }
                          setState(() {
                            _isBookmarked = !_isBookmarked;
                          });
                          widget.onBookmarkChanged();
                        },
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.more_vert,
                          color: Colors.teal,
                          size: 24,
                        ),
                        onPressed: _showAyatOptions,
                      ),
                      // Button untuk menandai ayat terakhir dibaca
                      ElevatedButton.icon(
                        icon: const Icon(Icons.menu_book, size: 18),
                        label: const Text('Terakhir Dibaca'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        onPressed: () async {
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setInt("last_nomor", widget.surahNomor);
                          await prefs.setString("last_nama", widget.surahNama);
                          await prefs.setInt("last_ayat", widget.ayat['nomor']);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Ditandai sebagai terakhir dibaca!",
                              ),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Teks Arab
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  widget.ayat['ar'],
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: widget.arabicFontSize,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Amiri',
                    color: Colors.black87,
                    height: 2,
                  ),
                ),
              ),

              // Transliterasi
              if (widget.showTransliteration) ...[
                const SizedBox(height: 12),
                Text(
                  widget.ayat['latin'] ?? '-',
                  textAlign: TextAlign.left,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black54,
                    fontStyle: FontStyle.italic,
                    height: 1.5,
                  ),
                ),
              ],

              // Terjemahan
              if (widget.showTranslation) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Text(
                    widget.ayat['idn'],
                    textAlign: TextAlign.left,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
