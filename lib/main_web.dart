import 'dart:html' as html;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FalcoWebPlayerApp());
}

class FalcoWebPlayerApp extends StatelessWidget {
  const FalcoWebPlayerApp({super.key});

  static const gold = Color(0xFFD6AD55);
  static const background = Color(0xFF090909);
  static const panel = Color(0xFF171717);

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'FALCO PLAYER',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: background,
          colorScheme: const ColorScheme.dark(
            primary: gold,
            secondary: gold,
            surface: panel,
          ),
          useMaterial3: true,
        ),
        home: const FalcoWebLibrary(),
      );
}

class _WebTrack {
  const _WebTrack({required this.name, required this.url, required this.type});
  final String name;
  final String url;
  final String type;
}

class FalcoWebLibrary extends StatefulWidget {
  const FalcoWebLibrary({super.key});

  @override
  State<FalcoWebLibrary> createState() => _FalcoWebLibraryState();
}

class _FalcoWebLibraryState extends State<FalcoWebLibrary> {
  final AudioPlayer _player = AudioPlayer();
  final List<_WebTrack> _tracks = [];
  final List<String> _objectUrls = [];
  bool _busy = false;
  String? _error;

  Future<void> _addMusic() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: true,
        withData: true,
      );
      if (result == null) return;

      final added = <_WebTrack>[];
      for (final file in result.files) {
        final bytes = file.bytes;
        if (bytes == null || bytes.isEmpty) continue;
        final extension = (file.extension ?? '').toLowerCase();
        final mime = switch (extension) {
          'mp3' => 'audio/mpeg',
          'm4a' => 'audio/mp4',
          'wav' => 'audio/wav',
          'ogg' => 'audio/ogg',
          'flac' => 'audio/flac',
          'aac' => 'audio/aac',
          'opus' => 'audio/opus',
          _ => 'application/octet-stream',
        };
        final blob = html.Blob([bytes], mime);
        final url = html.Url.createObjectUrlFromBlob(blob);
        _objectUrls.add(url);
        added.add(_WebTrack(
          name: file.name.replaceFirst(RegExp(r'\\.[^.]+$'), ''),
          url: url,
          type: extension.toUpperCase().isEmpty ? 'AUDIO' : extension.toUpperCase(),
        ));
      }

      if (added.isEmpty && mounted) {
        setState(() => _error = 'The selected files could not be read by this browser.');
        return;
      }

      final firstNewIndex = _tracks.length;
      _tracks.addAll(added);
      final sources = _tracks
          .map((track) => AudioSource.uri(
                Uri.parse(track.url),
                tag: track.name,
              ))
          .toList();
      await _player.setAudioSource(
        ConcatenatingAudioSource(children: sources),
        initialIndex: firstNewIndex,
      );
      await _player.play();
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not load audio: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _playIndex(int index) async {
    await _player.seek(Duration.zero, index: index);
    await _player.play();
  }

  String _time(Duration value) {
    final minutes = value.inMinutes.toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _player.dispose();
    for (final url in _objectUrls) {
      html.Url.revokeObjectUrl(url);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = FalcoWebPlayerApp.gold;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: FalcoWebPlayerApp.background,
        centerTitle: true,
        title: const Text(
          'FALCO PLAYER',
          style: TextStyle(
            color: FalcoWebPlayerApp.gold,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.4,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Add music',
            onPressed: _busy ? null : _addMusic,
            icon: const Icon(Icons.add_rounded, color: FalcoWebPlayerApp.gold),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              children: [
                const SizedBox(height: 18),
                Icon(Icons.graphic_eq_rounded, size: 58, color: gold),
                const SizedBox(height: 8),
                const Text(
                  'YOUR MUSIC. YOUR CONTROL.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    letterSpacing: 2.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'YOUR LIBRARY',
                          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
                        ),
                      ),
                      Text('${_tracks.length} tracks', style: const TextStyle(color: Colors.white54)),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: _busy ? null : _addMusic,
                        icon: const Icon(Icons.library_add_rounded),
                        label: Text(_busy ? 'Loading...' : 'Add music'),
                      ),
                    ],
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
                  ),
                Expanded(
                  child: _tracks.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.queue_music_rounded, size: 54, color: Colors.white24),
                              const SizedBox(height: 12),
                              const Text('Your library is waiting', style: TextStyle(fontSize: 18)),
                              const SizedBox(height: 6),
                              const Text(
                                'Choose audio files from this device to start listening.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white54),
                              ),
                              const SizedBox(height: 18),
                              FilledButton.icon(
                                onPressed: _busy ? null : _addMusic,
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('Choose audio files'),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _tracks.length,
                          separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                          itemBuilder: (context, index) {
                            final track = _tracks[index];
                            return StreamBuilder<int?>(
                              stream: _player.currentIndexStream,
                              builder: (context, snapshot) {
                                final selected = snapshot.data == index;
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: FalcoWebPlayerApp.panel,
                                    child: Icon(
                                      selected ? Icons.equalizer_rounded : Icons.music_note_rounded,
                                      color: gold,
                                    ),
                                  ),
                                  title: Text(track.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  subtitle: Text(track.type, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                                  trailing: selected
                                      ? const Icon(Icons.volume_up_rounded, color: FalcoWebPlayerApp.gold)
                                      : const Icon(Icons.play_arrow_rounded, color: Colors.white54),
                                  onTap: () => _playIndex(index),
                                );
                              },
                            );
                          },
                        ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                  decoration: const BoxDecoration(
                    color: FalcoWebPlayerApp.panel,
                    border: Border(top: BorderSide(color: Colors.white12)),
                    borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StreamBuilder<SequenceState?>(
                        stream: _player.sequenceStateStream,
                        builder: (context, snapshot) {
                          final index = snapshot.data?.currentIndex;
                          final title = index != null && index < _tracks.length
                              ? _tracks[index].name
                              : 'NOT PLAYING';
                          return Row(
                            children: [
                              Icon(Icons.graphic_eq_rounded, color: gold),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              ),
                              StreamBuilder<bool>(
                                stream: _player.shuffleModeEnabledStream,
                                builder: (context, state) => IconButton(
                                  tooltip: 'Shuffle',
                                  onPressed: () => _player.setShuffleModeEnabled(!(state.data ?? false)),
                                  color: (state.data ?? false) ? gold : Colors.white54,
                                  icon: const Icon(Icons.shuffle_rounded),
                                ),
                              ),
                              StreamBuilder<LoopMode>(
                                stream: _player.loopModeStream,
                                builder: (context, state) => IconButton(
                                  tooltip: 'Repeat',
                                  onPressed: () {
                                    final current = state.data ?? LoopMode.off;
                                    _player.setLoopMode(current == LoopMode.off
                                        ? LoopMode.all
                                        : current == LoopMode.all ? LoopMode.one : LoopMode.off);
                                  },
                                  color: (state.data ?? LoopMode.off) == LoopMode.off ? Colors.white54 : gold,
                                  icon: Icon((state.data ?? LoopMode.off) == LoopMode.one
                                      ? Icons.repeat_one_rounded : Icons.repeat_rounded),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      StreamBuilder<Duration>(
                        stream: _player.positionStream,
                        builder: (context, positionSnapshot) {
                          final position = positionSnapshot.data ?? Duration.zero;
                          return StreamBuilder<Duration?>(
                            stream: _player.durationStream,
                            builder: (context, durationSnapshot) {
                              final duration = durationSnapshot.data ?? Duration.zero;
                              final max = duration.inMilliseconds.toDouble();
                              final value = position.inMilliseconds.toDouble().clamp(0.0, max > 0 ? max : 1.0);
                              return Column(
                                children: [
                                  Slider(
                                    value: value,
                                    max: max > 0 ? max : 1,
                                    onChanged: max <= 0 ? null : (next) =>
                                        _player.seek(Duration(milliseconds: next.round())),
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(_time(position), style: const TextStyle(color: Colors.white54, fontSize: 11)),
                                      Text(_time(duration), style: const TextStyle(color: Colors.white54, fontSize: 11)),
                                    ],
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                      StreamBuilder<PlayerState>(
                        stream: _player.playerStateStream,
                        builder: (context, snapshot) {
                          final playing = snapshot.data?.playing ?? false;
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(iconSize: 30, onPressed: _player.seekToPrevious, icon: const Icon(Icons.skip_previous_rounded)),
                              const SizedBox(width: 18),
                              Container(
                                decoration: const BoxDecoration(color: FalcoWebPlayerApp.gold, shape: BoxShape.circle),
                                child: IconButton(
                                  iconSize: 34,
                                  color: Colors.black,
                                  onPressed: playing ? _player.pause : _player.play,
                                  icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                                ),
                              ),
                              const SizedBox(width: 18),
                              IconButton(iconSize: 30, onPressed: _player.seekToNext, icon: const Icon(Icons.skip_next_rounded)),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
