import 'package:audio_service/audio_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_handler.dart';

late final FalcoAudioHandler audioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  audioHandler = await AudioService.init(
    builder: FalcoAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.falcocenter.falcoplayer.audio',
      androidNotificationChannelName: 'FALCO PLAYER',
      androidNotificationOngoing: true,
    ),
  ) as FalcoAudioHandler;
  runApp(const FalcoPlayerApp());
}

class FalcoPlayerApp extends StatelessWidget {
  const FalcoPlayerApp({super.key});

  static const gold = Color(0xFFD6AD55);
  static const background = Color(0xFF090909);
  static const panel = Color(0xFF171717);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FALCO PLAYER',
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
      home: const LibraryScreen(),
    );
  }
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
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
        withData: false,
      );
      if (result != null) {
        final tracks = result.files
            .where((file) => file.path != null)
            .map(
              (file) => MediaItem(
                id: Uri.file(file.path!).toString(),
                title: file.name.replaceAll(RegExp(r'\.[^.]+$'), ''),
                artist: 'Unknown artist',
                album: 'Local files',
              ),
            )
            .toList();
        if (tracks.isNotEmpty) {
          await audioHandler.addFiles(tracks);
        } else if (mounted) {
          setState(() => _error = 'Could not access the selected audio files.');
        }
      }
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not add music: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FALCO PLAYER',
          style: TextStyle(
            color: FalcoPlayerApp.gold,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.2,
          ),
        ),
        centerTitle: true,
        backgroundColor: FalcoPlayerApp.background,
        actions: [
          IconButton(
            tooltip: 'Add music',
            onPressed: _busy ? null : _addMusic,
            icon: const Icon(Icons.add_rounded, color: FalcoPlayerApp.gold),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<MediaItem>>(
                stream: audioHandler.queue,
                initialData: audioHandler.queue.value,
                builder: (context, snapshot) {
                  final tracks = snapshot.data ?? const <MediaItem>[];
                  if (tracks.isEmpty) return _emptyLibrary();
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                    itemCount: tracks.length,
                    separatorBuilder: (_, __) =>
                        const Divider(color: Colors.white10, height: 1),
                    itemBuilder: (context, index) {
                      final track = tracks[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        leading: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: FalcoPlayerApp.panel,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.music_note_rounded,
                            color: FalcoPlayerApp.gold,
                          ),
                        ),
                        title: Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          track.artist ?? 'Unknown artist',
                          style: const TextStyle(color: Colors.white54),
                        ),
                        onTap: () => audioHandler.skipToQueueItem(index),
                      );
                    },
                  );
                },
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            _nowPlayingPanel(),
          ],
        ),
      ),
    );
  }

  Widget _emptyLibrary() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.library_music_rounded,
              size: 64,
              color: FalcoPlayerApp.gold,
            ),
            const SizedBox(height: 18),
            const Text(
              'Your library is waiting',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose audio files stored on your device and enjoy your music offline.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, height: 1.5),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _busy ? null : _addMusic,
              icon: const Icon(Icons.add_rounded),
              label: Text(_busy ? 'Opening files...' : 'Add music'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nowPlayingPanel() {
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final item = snapshot.data;
        return Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          decoration: const BoxDecoration(
            color: FalcoPlayerApp.panel,
            border: Border(top: BorderSide(color: Colors.white12)),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.graphic_eq, color: FalcoPlayerApp.gold),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item?.title ?? 'NOT PLAYING',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          item?.artist ?? 'Your Music. Your Control.',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StreamBuilder<PlaybackState>(
                    stream: audioHandler.playbackState,
                    builder: (context, state) {
                      final shuffle = audioHandler.shuffleEnabled;
                      return IconButton(
                        tooltip: 'Shuffle',
                        onPressed: audioHandler.toggleShuffle,
                        color: shuffle ? FalcoPlayerApp.gold : Colors.white54,
                        icon: const Icon(Icons.shuffle_rounded),
                      );
                    },
                  ),
                  StreamBuilder<PlaybackState>(
                    stream: audioHandler.playbackState,
                    builder: (context, state) {
                      final mode = audioHandler.loopMode;
                      return IconButton(
                        tooltip: 'Repeat mode',
                        onPressed: audioHandler.cycleRepeatMode,
                        color: mode == LoopMode.off
                            ? Colors.white54
                            : FalcoPlayerApp.gold,
                        icon: Icon(
                          mode == LoopMode.one
                              ? Icons.repeat_one_rounded
                              : Icons.repeat_rounded,
                        ),
                      );
                    },
                  ),
                ],
              ),
              StreamBuilder<Duration>(
                stream: audioHandler.positionStream,
                builder: (context, positionSnapshot) {
                  final position = positionSnapshot.data ?? Duration.zero;
                  return StreamBuilder<Duration?>(
                    stream: audioHandler.durationStream,
                    builder: (context, durationSnapshot) {
                      final duration = durationSnapshot.data ?? Duration.zero;
                      final max = duration.inMilliseconds.toDouble();
                      final value = position.inMilliseconds
                          .toDouble()
                          .clamp(0.0, max > 0 ? max : 1.0);
                      return Column(
                        children: [
                          Slider(
                            value: value,
                            max: max > 0 ? max : 1,
                            onChanged: max <= 0
                                ? null
                                : (next) => audioHandler.seek(
                                      Duration(milliseconds: next.round()),
                                    ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _time(position),
                              _time(duration),
                            ],
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
              StreamBuilder<PlaybackState>(
                stream: audioHandler.playbackState,
                builder: (context, snapshot) {
                  final playing = snapshot.data?.playing ?? false;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        iconSize: 32,
                        onPressed: audioHandler.skipToPrevious,
                        icon: const Icon(Icons.skip_previous_rounded),
                      ),
                      const SizedBox(width: 18),
                      Container(
                        decoration: const BoxDecoration(
                          color: FalcoPlayerApp.gold,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          iconSize: 34,
                          color: Colors.black,
                          onPressed: playing
                              ? audioHandler.pause
                              : audioHandler.play,
                          icon: Icon(
                            playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      IconButton(
                        iconSize: 32,
                        onPressed: audioHandler.skipToNext,
                        icon: const Icon(Icons.skip_next_rounded),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _time(Duration duration) {
    String two(int value) => value.toString().padLeft(2, '0');
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return Text(
      '${two(minutes)}:${two(seconds)}',
      style: const TextStyle(color: Colors.white54, fontSize: 11),
    );
  }
}
), ''),
                artist: 'Unknown artist',
                album: 'Local files',
              ),
            )
            .toList();
        if (tracks.isNotEmpty) {
          await audioHandler.addFiles(tracks);
        } else if (mounted) {
          setState(() => _error = 'Could not access the selected audio files.');
        }
      }
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not add music: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FALCO PLAYER',
          style: TextStyle(
            color: FalcoPlayerApp.gold,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.2,
          ),
        ),
        centerTitle: true,
        backgroundColor: FalcoPlayerApp.background,
        actions: [
          IconButton(
            tooltip: 'Add music',
            onPressed: _busy ? null : _addMusic,
            icon: const Icon(Icons.add_rounded, color: FalcoPlayerApp.gold),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<MediaItem>>(
                stream: audioHandler.queue,
                initialData: audioHandler.queue.value,
                builder: (context, snapshot) {
                  final tracks = snapshot.data ?? const <MediaItem>[];
                  if (tracks.isEmpty) return _emptyLibrary();
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                    itemCount: tracks.length,
                    separatorBuilder: (_, __) =>
                        const Divider(color: Colors.white10, height: 1),
                    itemBuilder: (context, index) {
                      final track = tracks[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        leading: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: FalcoPlayerApp.panel,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.music_note_rounded,
                            color: FalcoPlayerApp.gold,
                          ),
                        ),
                        title: Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          track.artist ?? 'Unknown artist',
                          style: const TextStyle(color: Colors.white54),
                        ),
                        onTap: () => audioHandler.skipToQueueItem(index),
                      );
                    },
                  );
                },
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            _nowPlayingPanel(),
          ],
        ),
      ),
    );
  }

  Widget _emptyLibrary() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.library_music_rounded,
              size: 64,
              color: FalcoPlayerApp.gold,
            ),
            const SizedBox(height: 18),
            const Text(
              'Your library is waiting',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose audio files stored on your device and enjoy your music offline.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, height: 1.5),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _busy ? null : _addMusic,
              icon: const Icon(Icons.add_rounded),
              label: Text(_busy ? 'Opening files...' : 'Add music'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nowPlayingPanel() {
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final item = snapshot.data;
        return Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          decoration: const BoxDecoration(
            color: FalcoPlayerApp.panel,
            border: Border(top: BorderSide(color: Colors.white12)),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.graphic_eq, color: FalcoPlayerApp.gold),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item?.title ?? 'NOT PLAYING',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          item?.artist ?? 'Your Music. Your Control.',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StreamBuilder<PlaybackState>(
                    stream: audioHandler.playbackState,
                    builder: (context, state) {
                      final shuffle = audioHandler.shuffleEnabled;
                      return IconButton(
                        tooltip: 'Shuffle',
                        onPressed: audioHandler.toggleShuffle,
                        color: shuffle ? FalcoPlayerApp.gold : Colors.white54,
                        icon: const Icon(Icons.shuffle_rounded),
                      );
                    },
                  ),
                  StreamBuilder<PlaybackState>(
                    stream: audioHandler.playbackState,
                    builder: (context, state) {
                      final mode = audioHandler.loopMode;
                      return IconButton(
                        tooltip: 'Repeat mode',
                        onPressed: audioHandler.cycleRepeatMode,
                        color: mode == LoopMode.off
                            ? Colors.white54
                            : FalcoPlayerApp.gold,
                        icon: Icon(
                          mode == LoopMode.one
                              ? Icons.repeat_one_rounded
                              : Icons.repeat_rounded,
                        ),
                      );
                    },
                  ),
                ],
              ),
              StreamBuilder<Duration>(
                stream: audioHandler.positionStream,
                builder: (context, positionSnapshot) {
                  final position = positionSnapshot.data ?? Duration.zero;
                  return StreamBuilder<Duration?>(
                    stream: audioHandler.durationStream,
                    builder: (context, durationSnapshot) {
                      final duration = durationSnapshot.data ?? Duration.zero;
                      final max = duration.inMilliseconds.toDouble();
                      final value = position.inMilliseconds
                          .toDouble()
                          .clamp(0.0, max > 0 ? max : 1.0);
                      return Column(
                        children: [
                          Slider(
                            value: value,
                            max: max > 0 ? max : 1,
                            onChanged: max <= 0
                                ? null
                                : (next) => audioHandler.seek(
                                      Duration(milliseconds: next.round()),
                                    ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _time(position),
                              _time(duration),
                            ],
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
              StreamBuilder<PlaybackState>(
                stream: audioHandler.playbackState,
                builder: (context, snapshot) {
                  final playing = snapshot.data?.playing ?? false;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        iconSize: 32,
                        onPressed: audioHandler.skipToPrevious,
                        icon: const Icon(Icons.skip_previous_rounded),
                      ),
                      const SizedBox(width: 18),
                      Container(
                        decoration: const BoxDecoration(
                          color: FalcoPlayerApp.gold,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          iconSize: 34,
                          color: Colors.black,
                          onPressed: playing
                              ? audioHandler.pause
                              : audioHandler.play,
                          icon: Icon(
                            playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      IconButton(
                        iconSize: 32,
                        onPressed: audioHandler.skipToNext,
                        icon: const Icon(Icons.skip_next_rounded),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _time(Duration duration) {
    String two(int value) => value.toString().padLeft(2, '0');
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return Text(
      '${two(minutes)}:${two(seconds)}',
      style: const TextStyle(color: Colors.white54, fontSize: 11),
    );
  }
}
