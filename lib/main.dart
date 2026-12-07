import 'dart:async';
import 'dart:math' as math;
import 'package:audio_service/audio_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.falcocenter.falcoplayer.audio',
    androidNotificationChannelName: 'FALCO PLAYER',
    androidNotificationOngoing: true,
  );
  runApp(const FalcoPlayerApp());
}

class FalcoPlayerApp extends StatelessWidget {
  const FalcoPlayerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'FALCO PLAYER',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF070707),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFD7B15E),
            secondary: Color(0xFF9B7535),
            surface: Color(0xFF11100E),
          ),
          useMaterial3: true,
        ),
        home: const PlayerHomePage(),
      );
}

class PlayerHomePage extends StatefulWidget {
  const PlayerHomePage({super.key});

  @override
  State<PlayerHomePage> createState() => _PlayerHomePageState();
}

class _PlayerHomePageState extends State<PlayerHomePage> {
  static const muted = Color(0xFF9B9589);
  _FalcoPalette _palette = _FalcoPalette.royal;
  Color get gold => _palette.accent;

  final AudioPlayer _player = AudioPlayer();
  final List<PlatformFile> _tracks = [];
  bool _loadingFiles = false;
  bool _shuffle = false;
  LoopMode _loopMode = LoopMode.off;
  String? _error;

  void _chooseTheme(_FalcoPalette palette) {
    setState(() => _palette = palette);
  }

  void _showThemes() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11100E),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('اختيار الثيم', textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFD7B15E), fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              _themeTile(sheetContext, 'الملكي الأصلي', _FalcoPalette.royal),
              _themeTile(sheetContext, 'أسود', _FalcoPalette.black),
              _themeTile(sheetContext, 'أزرق', _FalcoPalette.blue),
              _themeTile(sheetContext, 'أبيض', _FalcoPalette.white),
              _themeTile(sheetContext, 'ذهبي', _FalcoPalette.gold),
              _themeTile(sheetContext, 'أحمر', _FalcoPalette.red),
              ListTile(
                leading: const Icon(Icons.auto_awesome, color: Color(0xFFD7B15E)),
                title: const Text('خليط عشوائي جديد كل مرة'),
                subtitle: const Text('يمزج لون الخلفية مع لون اللمسات بشكل مختلف'),
                onTap: () {
                  const accents = [Color(0xFFD7B15E), Color(0xFF3F8CFF), Color(0xFFF4F4F4), Color(0xFFE34B4B), Color(0xFFB68A38)];
                  const backs = [Color(0xFF050505), Color(0xFF07172B), Color(0xFF202020), Color(0xFF160909), Color(0xFF282016)];
                  final random = math.Random();
                  _chooseTheme(_FalcoPalette('خليط عشوائي', accents[random.nextInt(accents.length)], backs[random.nextInt(backs.length)]));
                  Navigator.pop(sheetContext);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _themeTile(BuildContext sheetContext, String label, _FalcoPalette palette) => ListTile(
        leading: CircleAvatar(backgroundColor: palette.accent, radius: 13),
        title: Text(label),
        trailing: _palette.name == palette.name ? Icon(Icons.check_circle, color: gold) : null,
        onTap: () { _chooseTheme(palette); Navigator.pop(sheetContext); },
      );

  @override
  void initState() {
    super.initState();
    _player.shuffleModeEnabledStream.listen((value) {
      if (mounted) setState(() => _shuffle = value);
    });
    _player.loopModeStream.listen((value) {
      if (mounted) setState(() => _loopMode = value);
    });
    _player.errorStream.listen((error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _titleFor(PlatformFile file) {
    final name = file.name;
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  Future<void> _chooseMusic() async {
    if (_loadingFiles) return;
    setState(() {
      _loadingFiles = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: true,
        withData: false,
      );
      if (result == null || result.files.isEmpty) return;

      final valid = result.files.where((file) => file.path != null).toList();
      if (valid.isEmpty) {
        throw Exception('لم أستطع الوصول إلى مسارات الملفات المختارة.');
      }

      _tracks
        ..clear()
        ..addAll(valid);

      final sources = <AudioSource>[];
      for (var i = 0; i < valid.length; i++) {
        final file = valid[i];
        sources.add(
          AudioSource.file(
            file.path!,
            tag: MediaItem(
              id: file.path!,
              title: _titleFor(file),
              album: 'FALCO PLAYER',
              artist: 'Local music',
            ),
          ),
        );
      }

      await _player.setAudioSources(
        sources,
        initialIndex: 0,
        initialPosition: Duration.zero,
      );
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تمت إضافة ${valid.length} ملف صوتي إلى قائمة التشغيل')),
        );
      }
      await _player.play();
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر فتح الملفات: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingFiles = false);
    }
  }

  Future<void> _togglePlay() async {
    if (_tracks.isEmpty) {
      await _chooseMusic();
      return;
    }
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> _toggleShuffle() async {
    final next = !_player.shuffleModeEnabled;
    await _player.setShuffleModeEnabled(next);
    if (next) await _player.shuffle();
  }

  Future<void> _cycleRepeat() async {
    final next = switch (_player.loopMode) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    await _player.setLoopMode(next);
  }

  Future<void> _skipNext() async {
    if (_player.hasNext) await _player.seekToNext();
  }

  Future<void> _skipPrevious() async {
    if (_player.hasPrevious) {
      await _player.seekToPrevious();
    } else {
      await _player.seek(Duration.zero);
    }
  }

  void _showQueue() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11100E),
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .65,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'PLAY QUEUE',
                        style: TextStyle(
                          color: gold,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                    Text('${_tracks.length} tracks',
                        style: const TextStyle(color: muted)),
                  ],
                ),
              ),
              const Divider(color: Color(0xFF39342B), height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: _tracks.length,
                  itemBuilder: (context, index) => ListTile(
                    leading: const Icon(Icons.music_note, color: gold),
                    title: Text(
                      _titleFor(_tracks[index]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(_tracks[index].name,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    onTap: () {
                      _player.seek(Duration.zero, index: index);
                      _player.play();
                      Navigator.pop(sheetContext);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _time(Duration? value) {
    if (value == null) return '0:00';
    final seconds = value.inSeconds;
    final minutes = seconds ~/ 60;
    return '$minutes:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.82),
                radius: 1.15,
                colors: [_palette.background, Color.lerp(_palette.background, Colors.black, .25)!, Colors.black],
                stops: const [0, .48, 1],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 720;
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        22, compact ? 10 : 18, 22, compact ? 8 : 16,
                      ),
                      child: Column(
                        children: [
                          _Header(accent: gold, onThemes: _showThemes),
                          SizedBox(height: compact ? 12 : 22),
                          Expanded(
                            child: Column(
                              children: [
                                Expanded(
                                  flex: compact ? 4 : 5,
                                  child: _Artwork(accent: gold),
                                ),
                                SizedBox(height: compact ? 12 : 20),
                                _playerControls(),
                              ],
                            ),
                          ),
                          SizedBox(height: compact ? 8 : 14),
                          const Text(
                            'IMPLEMENTED BY FALCO-CENTER',
                            style: TextStyle(
                              color: Color(0xFF81796A),
                              fontSize: 9,
                              letterSpacing: 2.1,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _playerControls() => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'NOW PLAYING',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: gold,
              fontSize: 10,
              letterSpacing: 3,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          StreamBuilder<int?>(
            stream: _player.currentIndexStream,
            builder: (context, snapshot) {
              final index = snapshot.data;
              final title = index != null && index < _tracks.length
                  ? _titleFor(_tracks[index])
                  : 'Select your music';
              return Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            _tracks.isEmpty
                ? 'Your personal library, ready when you are.'
                : '${_tracks.length} tracks in your queue',
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 11),
          ),
          const SizedBox(height: 10),
          StreamBuilder<Duration?>(
            stream: _player.durationStream,
            builder: (context, durationSnapshot) {
              final duration = durationSnapshot.data ?? Duration.zero;
              return StreamBuilder<Duration>(
                stream: _player.positionStream,
                builder: (context, positionSnapshot) {
                  final position = positionSnapshot.data ?? Duration.zero;
                  final max = duration.inMilliseconds > 0
                      ? duration.inMilliseconds.toDouble()
                      : 1.0;
                  final value = position.inMilliseconds
                      .clamp(0, duration.inMilliseconds)
                      .toDouble();
                  return Column(
                    children: [
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          activeTrackColor: gold,
                          inactiveTrackColor: const Color(0xFF39342B),
                          thumbColor: gold,
                          overlayColor: gold.withValues(alpha: .15),
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 5,
                          ),
                        ),
                        child: Slider(
                          min: 0,
                          max: max,
                          value: value.clamp(0, max),
                          onChanged: duration == Duration.zero
                              ? null
                              : (v) => _player.seek(
                                    Duration(milliseconds: v.round()),
                                  ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_time(position),
                              style: const TextStyle(color: muted, fontSize: 10)),
                          Text(_time(duration),
                              style: const TextStyle(color: muted, fontSize: 10)),
                        ],
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: _toggleShuffle,
                tooltip: 'Shuffle',
                icon: Icon(Icons.shuffle_rounded,
                    color: _shuffle ? gold : muted, size: 20),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: _skipPrevious,
                tooltip: 'Previous',
                icon: const Icon(Icons.skip_previous_rounded,
                    color: Colors.white, size: 32),
              ),
              const SizedBox(width: 12),
              StreamBuilder<PlayerState>(
                stream: _player.playerStateStream,
                builder: (context, snapshot) {
                  final playing = snapshot.data?.playing ?? false;
                  final loading = snapshot.data?.processingState ==
                          ProcessingState.loading ||
                      snapshot.data?.processingState ==
                          ProcessingState.buffering;
                  return GestureDetector(
                    onTap: _togglePlay,
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFFE7CA80), Color(0xFF9C742E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(
                        child: loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF100D08),
                                ),
                              )
                            : Icon(
                                playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: const Color(0xFF100D08),
                                size: 36,
                              ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: _skipNext,
                tooltip: 'Next',
                icon: const Icon(Icons.skip_next_rounded,
                    color: Colors.white, size: 32),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: _cycleRepeat,
                tooltip: 'Repeat',
                icon: Icon(
                  _loopMode == LoopMode.one
                      ? Icons.repeat_one_rounded
                      : Icons.repeat_rounded,
                  color: _loopMode == LoopMode.off ? muted : gold,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: OutlinedButton.icon(
                  onPressed: _loadingFiles ? null : _chooseMusic,
                  icon: _loadingFiles
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: gold),
                        )
                      : const Icon(Icons.library_music_outlined, size: 18),
                  label: Text(_loadingFiles ? 'LOADING...' : 'CHOOSE MUSIC'),
                  style: _goldButtonStyle(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _tracks.isEmpty ? null : _showQueue,
                  icon: const Icon(Icons.queue_music, size: 18),
                  label: const Text('QUEUE'),
                  style: _goldButtonStyle(),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 5),
            Text(
              _error!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent, fontSize: 10),
            ),
          ],
        ],
      );

  ButtonStyle _goldButtonStyle() => OutlinedButton.styleFrom(
        foregroundColor: gold,
        disabledForegroundColor: muted,
        side: const BorderSide(color: Color(0xFF9B7535)),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        textStyle: const TextStyle(
          fontSize: 9,
          letterSpacing: 1.3,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );
}

class _Header extends StatelessWidget {
  const _Header({required this.accent, required this.onThemes});
  final Color accent;
  final VoidCallback onThemes;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Image.asset(
            'assets/images/falco_logo.png',
            width: 58,
            height: 58,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FALCO PLAYER',
                  style: TextStyle(
                    color: accent,
                    fontSize: 17,
                    letterSpacing: 2.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'YOUR MUSIC. YOUR CONTROL.',
                  style: TextStyle(
                    color: Color(0xFFC1B9A9),
                    fontSize: 9,
                    letterSpacing: 1.8,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onThemes,
            tooltip: 'Themes',
            icon: Icon(Icons.palette_outlined, color: accent, size: 25),
          ),
        ],
      );
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.accent});
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: accent.withValues(alpha: .5)),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: .12),
              blurRadius: 30,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/falco_artwork.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xAA080706)],
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text(
                  'THE ROYAL SOUND',
                  style: TextStyle(
                    color: accent,
                    fontSize: 10,
                    letterSpacing: 4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}


class _FalcoPalette {
  const _FalcoPalette(this.name, this.accent, this.background);
  final String name;
  final Color accent;
  final Color background;

  static const royal = _FalcoPalette('الملكي الأصلي', Color(0xFFD7B15E), Color(0xFF24190D));
  static const black = _FalcoPalette('أسود', Color(0xFFE8E8E8), Color(0xFF090909));
  static const blue = _FalcoPalette('أزرق', Color(0xFF55A6FF), Color(0xFF07172B));
  static const white = _FalcoPalette('أبيض', Color(0xFF252525), Color(0xFFECECEC));
  static const gold = _FalcoPalette('ذهبي', Color(0xFFFFD36A), Color(0xFF241A08));
  static const red = _FalcoPalette('أحمر', Color(0xFFFF5A5A), Color(0xFF240909));
}
