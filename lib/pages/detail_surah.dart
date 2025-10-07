// INSTRUKSI: 
// 1. Tambahkan di pubspec.yaml: scrollable_positioned_list: ^0.3.8
// 2. Jalankan: flutter pub get
// 3. Ganti file lib/pages/detail_surah.dart dengan kode ini

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import '../main.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

class SurahDetailPage extends StatefulWidget {
  final int nomor;
  final String nama;
  final int? startAyat;
  final int? lastReadVerse;

  const SurahDetailPage({
    super.key,
    required this.nomor,
    required this.nama,
    this.startAyat,
    this.lastReadVerse,
  });

  @override
  State<SurahDetailPage> createState() => _SurahDetailPageState();
}

class _SurahDetailPageState extends State<SurahDetailPage> {
  late Future<Map<String, dynamic>> _surahFuture;
  bool _showTranslation = true;
  bool _showTransliteration = true;
  double _arabicFontSize = 28.0;
  
  final ItemScrollController _itemScrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener = ItemPositionsListener.create();

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  int? _currentPlayingAyat;
  List<String> _audioUrls = [];
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _surahFuture = fetchSurahDetail();
    _setupAudioPlayer();

    _surahFuture.then((_) {
      if (widget.lastReadVerse != null) {
        _scrollToLastRead();
      } else if (widget.startAyat != null) {
        _scrollToAyat(widget.startAyat!);
      }
    });
  }

  void _setupAudioPlayer() {
    _audioPlayer.onDurationChanged.listen((duration) {
      setState(() {
        _duration = duration;
      });
    });

    _audioPlayer.onPositionChanged.listen((position) {
      setState(() {
        _position = position;
      });
    });

    _audioPlayer.onPlayerComplete.listen((_) {
      if (_currentPlayingAyat != null &&
          _currentPlayingAyat! < _audioUrls.length) {
        _playAyat(_currentPlayingAyat! + 1);
      } else {
        setState(() {
          _isPlaying = false;
          _currentPlayingAyat = null;
          _position = Duration.zero;
        });
      }
    });
  }

  Future<Map<String, dynamic>> fetchSurahDetail() async {
    final response = await http.get(
      Uri.parse("https://equran.id/api/surat/${widget.nomor}"),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      await _fetchAudioUrls();
      return data;
    } else {
      throw Exception("Gagal mengambil detail surah");
    }
  }

  Future<void> _fetchAudioUrls() async {
    try {
      debugPrint('📡 Fetching audio URLs for surah ${widget.nomor}...');
      
      final response = await http.get(
        Uri.parse('https://api.quran.gading.dev/surah/${widget.nomor}'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final verses = data['data']['verses'] as List;
        
        if (kIsWeb) {
          // Web: hanya ambil .mp3
          _audioUrls = verses
              .map((v) => v['audio']['primary'] as String)
              .where((url) => url.toLowerCase().endsWith('.mp3'))
              .toList();
        } else {
          // Mobile/Desktop: ambil semua
          _audioUrls = verses
              .map((v) => v['audio']['primary'] as String)
              .toList();
        }
        
        debugPrint('✅ Loaded ${_audioUrls.length} audio URLs');
        if (_audioUrls.isNotEmpty) {
          debugPrint('🎵 First audio URL: ${_audioUrls[0]}');
        }
      } else {
        debugPrint('❌ Failed to fetch audio: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ Error fetching audio: $e');
    }
  }

  void _scrollToLastRead() {
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted || widget.lastReadVerse == null) return;
      
      final targetIndex = widget.lastReadVerse! - 1;
      
      if (_itemScrollController.isAttached) {
        _itemScrollController.scrollTo(
          index: targetIndex,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
          alignment: 0.1,
        );
      }
    });
  }

  void _scrollToAyat(int ayatNumber) {
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      
      final targetIndex = ayatNumber - 1;
      
      if (_itemScrollController.isAttached) {
        _itemScrollController.scrollTo(
          index: targetIndex,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
          alignment: 0.1,
        );
      }
    });
  }

  Future<void> _playAyat(int ayatNumber) async {
    if (_audioUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Audio tidak tersedia untuk platform ini'),
        ),
      );
      return;
    }
    final index = ayatNumber - 1;
    if (index >= 0 && index < _audioUrls.length) {
      final url = _audioUrls[index];
      
      // ✅ FIX: Debug print untuk melihat URL
      debugPrint('🎵 Playing audio from: $url');
      
      // Web hanya support .mp3
      if (kIsWeb && !url.toLowerCase().endsWith('.mp3')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Format audio tidak didukung di web')),
        );
        return;
      }
      
      try {
        // ✅ FIX: Set player mode untuk streaming
        await _audioPlayer.setReleaseMode(ReleaseMode.stop);
        await _audioPlayer.setVolume(1.0);
        
        // Stop audio sebelumnya
        await _audioPlayer.stop();
        
        // Reset duration dan position
        setState(() {
          _duration = Duration.zero;
          _position = Duration.zero;
        });
        
        // Play audio baru
        debugPrint('🎵 Starting playback...');
        await _audioPlayer.play(UrlSource(url));
        
        setState(() {
          _isPlaying = true;
          _currentPlayingAyat = ayatNumber;
        });
        
        debugPrint('✅ Audio playing successfully');
      } catch (e) {
        debugPrint('❌ Error playing audio: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memutar audio: $e')),
        );
        
        // Reset state jika error
        setState(() {
          _isPlaying = false;
          _currentPlayingAyat = null;
        });
      }
    }
  }

  Future<void> _stopAudio() async {
    await _audioPlayer.stop();
    setState(() {
      _isPlaying = false;
      _currentPlayingAyat = null;
      _position = Duration.zero;
    });
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Pengaturan Tampilan",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  SwitchListTile(
                    title: const Text("Tampilkan Terjemahan"),
                    value: _showTranslation,
                    activeColor: Colors.teal,
                    onChanged: (value) {
                      setState(() => _showTranslation = value);
                      setModalState(() => _showTranslation = value);
                    },
                  ),
                  SwitchListTile(
                    title: const Text("Tampilkan Transliterasi"),
                    value: _showTransliteration,
                    activeColor: Colors.teal,
                    onChanged: (value) {
                      setState(() => _showTransliteration = value);
                      setModalState(() => _showTransliteration = value);
                    },
                  ),
                  const SizedBox(height: 10),
                  const Text("Ukuran Font Arab"),
                  Slider(
                    value: _arabicFontSize,
                    min: 20,
                    max: 40,
                    divisions: 20,
                    activeColor: Colors.teal,
                    label: _arabicFontSize.round().toString(),
                    onChanged: (value) {
                      setState(() => _arabicFontSize = value);
                      setModalState(() => _arabicFontSize = value);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.nama),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettings,
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _surahFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.teal),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 60, color: Colors.red),
                  const SizedBox(height: 16),
                  Text("Error: ${snapshot.error}"),
                ],
              ),
            );
          }

          final surahData = snapshot.data!;
          final ayatList = surahData['ayat'] as List;

          return Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF26A69A), Color(0xFF00897B)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      surahData['nama_latin'],
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      surahData['arti'],
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "${surahData['tempat_turun'].toString().toUpperCase()} • ${surahData['jumlah_ayat']} Ayat",
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),

              if (_isPlaying && _currentPlayingAyat != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    border: Border(
                      bottom: BorderSide(color: Colors.teal.shade100),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.music_note, color: Colors.teal),
                          const SizedBox(width: 8),
                          Text(
                            'Memutar Ayat $_currentPlayingAyat',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.teal,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.stop, color: Colors.teal),
                            onPressed: _stopAudio,
                          ),
                        ],
                      ),
                      Slider(
                        value: _position.inSeconds.toDouble(),
                        max: _duration.inSeconds.toDouble() > 0 
                            ? _duration.inSeconds.toDouble() 
                            : 1.0, // ✅ FIX: Hindari max = 0
                        activeColor: Colors.teal,
                        onChanged: (value) async {
                          await _audioPlayer.seek(
                            Duration(seconds: value.toInt()),
                          );
                        },
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(_position),
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            _formatDuration(_duration),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              Expanded(
                child: ScrollablePositionedList.builder(
                  itemCount: ayatList.length,
                  itemScrollController: _itemScrollController,
                  itemPositionsListener: _itemPositionsListener,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final ayat = ayatList[index];
                    final isLastRead = widget.lastReadVerse == ayat['nomor'];

                    return Column(
                      children: [
                        if (isLastRead)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade100,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.amber.shade300),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(
                                  Icons.bookmark,
                                  size: 16,
                                  color: Colors.amber,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Terakhir Dibaca',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.amber,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        AyatCard(
                          ayat: ayat,
                          surahNomor: widget.nomor,
                          surahNama: widget.nama,
                          showTranslation: _showTranslation,
                          showTransliteration: _showTransliteration,
                          arabicFontSize: _arabicFontSize,
                          isPlaying: _currentPlayingAyat == ayat['nomor'],
                          onPlayAudio: () => _playAyat(ayat['nomor']),
                          onStopAudio: _stopAudio,
                          onBookmarkChanged: () {
                            setState(() {});
                          },
                          onTap: () {},
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class AyatCard extends StatefulWidget {
  final dynamic ayat;
  final int surahNomor;
  final String surahNama;
  final bool showTranslation;
  final bool showTransliteration;
  final double arabicFontSize;
  final bool isPlaying;
  final VoidCallback onPlayAudio;
  final VoidCallback onStopAudio;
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
    required this.isPlaying,
    required this.onPlayAudio,
    required this.onStopAudio,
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
                  Clipboard.setData(ClipboardData(text: widget.ayat['ar']));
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
                  Clipboard.setData(ClipboardData(text: widget.ayat['idn']));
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
                  final text = '''
${widget.surahNama} Ayat ${widget.ayat['nomor']}

${widget.ayat['ar']}

${widget.ayat['idn']}
''';
                  Share.share(text);
                  Navigator.pop(context);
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
          border: widget.isPlaying
              ? Border.all(color: Colors.teal, width: 2)
              : null,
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
                          widget.isPlaying ? Icons.stop : Icons.play_arrow,
                          color: Colors.teal,
                          size: 24,
                        ),
                        onPressed: widget.isPlaying
                            ? widget.onStopAudio
                            : widget.onPlayAudio,
                      ),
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
                      ElevatedButton.icon(
                        icon: const Icon(Icons.menu_book, size: 18),
                        label: const Text('Tandai'),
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