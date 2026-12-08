import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';

const MethodChannel _falcoVisualizerMethods = MethodChannel('com.falcocenter.falco_player/visualizer');
const EventChannel _falcoVisualizerEvents = EventChannel('com.falcocenter.falco_player/visualizer_events');
final ValueNotifier<Locale> falcoLocale = ValueNotifier<Locale>(const Locale('ar'));
String falcoText(String arabic, String english) =>
    falcoLocale.value.languageCode == 'ar' ? arabic : english;

String _equalizerPresetLabel(String name) {
  if (falcoLocale.value.languageCode != 'ar') return name;
  const labels = <String, String>{
    'Flat': 'مسطح',
    'Pop': 'بوب',
    'Rock': 'روك',
    'Rap / Hip-Hop': 'راب / هيب هوب',
    'Metal': 'ميتال',
    'Classical': 'كلاسيكي',
    'Jazz': 'جاز',
    'Blues': 'بلوز',
    'EDM': 'موسيقى إلكترونية',
    'Dance': 'دانس',
    'R&B': 'آر أند بي',
    'Acoustic': 'أكوستيك',
    'Vocal': 'صوت بشري',
    'Bass Boost': 'تعزيز الباس',
    'Treble Boost': 'تعزيز التريبل',
    'Country': 'كانتري',
    'Reggae': 'ريجي',
    'Podcast': 'بودكاست',
    'Spoken Word': 'كلام منطوق',
    'Deep Bass': 'باس عميق',
    'Soft': 'هادئ',
    'Loudness': 'رفع مستوى الصوت',
    'Headphones': 'سماعات رأس',
    'Small Speakers': 'سماعات صغيرة',
    'Custom': 'مخصص',
  };
  return labels[name] ?? name;
}

// Initialize the media service BEFORE constructing AudioPlayer.
// just_audio_background registers its AudioService handler during init; eager
// top-level construction can create the player before that registration exists.
late final AndroidEqualizer _falcoEqualizer;
late final AudioPlayer _falcoPlayer;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('[FALCO][BOOT] initializing JustAudioBackground');
  try {
    await JustAudioBackground.init(
    // Use a fresh channel ID so Android recreates the media channel instead of
    // reusing a previously muted/blocked channel from earlier test builds.
    androidNotificationChannelId: 'com.falcocenter.falcoplayer.media.v2',
    androidNotificationChannelName: 'FALCO PLAYER - تشغيل الوسائط',
    androidNotificationChannelDescription: 'إشعار تشغيل الموسيقى وأزرار التحكم',
    androidNotificationOngoing: true,
    // Keep the media service in foreground while paused as well. This avoids
    // Xiaomi/Android reclaiming the service between playback state changes.
      androidStopForegroundOnPause: false,
    );
    debugPrint('[FALCO][BOOT] JustAudioBackground initialized');
    _falcoEqualizer = AndroidEqualizer();
    _falcoPlayer = AudioPlayer(
      audioPipeline: AudioPipeline(androidAudioEffects: [_falcoEqualizer]),
    );
    debugPrint('[FALCO][BOOT] AudioPlayer created');
    runApp(const FalcoPlayerApp());
  } catch (error, stackTrace) {
    debugPrint('[FALCO][BOOT][FATAL] media initialization failed: $error\\n$stackTrace');
    rethrow;
  }
}

class FalcoPlayerApp extends StatelessWidget {
  const FalcoPlayerApp({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Locale>(
        valueListenable: falcoLocale,
        builder: (context, locale, _) => MaterialApp(
        locale: locale,
        title: 'FALCO PLAYER',
        builder: (context, child) => Directionality(
          textDirection: locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        ),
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
      ));
}

class PlayerHomePage extends StatefulWidget {
  const PlayerHomePage({super.key});

  @override
  State<PlayerHomePage> createState() => _PlayerHomePageState();
}

class _PlayerHomePageState extends State<PlayerHomePage> with WidgetsBindingObserver {
  static const muted = Color(0xFF9B9589);
  _FalcoPalette _palette = _FalcoPalette.royal;
  Color get gold => _palette.accent;

  Future<void> _loadAppearancePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final language = prefs.getString('falco_language') ?? 'ar';
    falcoLocale.value = Locale(language);
    final accent = prefs.getInt('falco_custom_accent');
    if (accent != null && mounted) {
      final color = Color(accent);
      setState(() => _palette = _FalcoPalette(
        'Custom', color, HSLColor.fromColor(color).withLightness(.075).toColor()));
    }
  }

  Future<void> _setLanguage(String language) async {
    falcoLocale.value = Locale(language);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('falco_language', language);
    if (mounted) setState(() {});
  }

  Future<void> _showColorPicker() async {
    final initial = HSVColor.fromColor(_palette.accent);
    double hue = initial.hue;
    double saturation = initial.saturation;
    double brightness = initial.value;
    final picked = await showDialog<Color>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final selected = HSVColor.fromAHSV(1, hue, saturation, brightness).toColor();
          return AlertDialog(
            backgroundColor: const Color(0xFF17130D),
            title: Text(falcoText('اختر لونك','Choose your color'), style: TextStyle(color: selected)),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(height: 58, decoration: BoxDecoration(color: selected, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white54))),
              const SizedBox(height: 16),
              Align(alignment: Alignment.centerLeft, child: Text(falcoText('درجة اللون','Hue'), style: const TextStyle(color: Colors.white70))),
              Slider(min: 0, max: 360, value: hue, activeColor: selected, onChanged: (v) => setDialogState(() => hue = v)),
              Align(alignment: Alignment.centerLeft, child: Text(falcoText('تشبع اللون','Saturation'), style: const TextStyle(color: Colors.white70))),
              Slider(min: 0, max: 1, value: saturation, activeColor: selected, onChanged: (v) => setDialogState(() => saturation = v)),
              Align(alignment: Alignment.centerLeft, child: Text(falcoText('سطوع اللون','Brightness'), style: const TextStyle(color: Colors.white70))),
              Slider(min: .15, max: 1, value: brightness, activeColor: selected, onChanged: (v) => setDialogState(() => brightness = v)),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(falcoText('إلغاء','Cancel'))),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, selected), child: Text(falcoText('اعتماد اللون','Apply color'))),
            ],
          );
        },
      ),
    );
    if (picked == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('falco_custom_accent', picked.value);
    _chooseTheme(_FalcoPalette('Custom', picked, HSLColor.fromColor(picked).withLightness(.075).toColor()));
  }

  final OnAudioQuery _audioQuery = OnAudioQuery();
  AndroidEqualizer get _equalizer => _falcoEqualizer;
  AudioPlayer get _player => _falcoPlayer;
  final List<_FalcoTrack> _tracks = [];
  final List<_FalcoTrack> _libraryTracks = [];
  bool _loadingFiles = false;
  bool _libraryLoading = false;
  bool _shuffle = false;
  LoopMode _loopMode = LoopMode.off;
  String? _error;
  String? _customBackgroundPath;
  int _visualizerStyle = 0;
  final ImagePicker _imagePicker = ImagePicker();
  StreamSubscription<int?>? _audioSessionSubscription;
  StreamSubscription<dynamic>? _visualizerSubscription;
  int? _lastAudioSessionId;
  final StreamController<_AudioFrame> _audioFrameController = StreamController<_AudioFrame>.broadcast();
  Timer? _playbackSaveTimer;
  bool _restoringPlayback = false;
  bool _playbackSaveInProgress = false;
  bool _playbackSavePending = false;

  void _schedulePlaybackSave() {
    if (_restoringPlayback || _tracks.isEmpty) return;
    _playbackSaveTimer?.cancel();
    _playbackSaveTimer = Timer(const Duration(seconds: 2), () {
      unawaited(_savePlaybackState());
    });
  }

  Future<void> _savePlaybackState() async {
    if (_restoringPlayback || _tracks.isEmpty) return;
    if (_playbackSaveInProgress) {
      _playbackSavePending = true;
      return;
    }
    _playbackSaveInProgress = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentIndex = _player.currentIndex ?? 0;
      final currentPath = currentIndex >= 0 && currentIndex < _tracks.length
          ? _tracks[currentIndex].path
          : null;
      await prefs.setString('falco_last_session', jsonEncode({
        'tracks': _tracks.map((track) => {
          'path': track.path, 'title': track.title, 'artist': track.artist,
        }).toList(),
        'index': currentIndex,
        'currentPath': currentPath,
        'positionMs': _player.position.inMilliseconds,
        'wasPlaying': _player.playing,
        'shuffle': _player.shuffleModeEnabled,
        'shuffleIndices': _player.shuffleIndices,
        'loop': _player.loopMode.name,
        'savedAt': DateTime.now().toIso8601String(),
      }));
      debugPrint('[FALCO][SESSION] saved tracks=${_tracks.length} index=$currentIndex '
          'shuffle=${_player.shuffleModeEnabled} order=${_player.shuffleIndices} '
          'playing=${_player.playing} positionMs=${_player.position.inMilliseconds}');
    } catch (error, stackTrace) {
      debugPrint('[FALCO][SESSION][SAVE_ERROR] $error\\n$stackTrace');
    } finally {
      _playbackSaveInProgress = false;
      if (_playbackSavePending) {
        _playbackSavePending = false;
        _schedulePlaybackSave();
      }
    }
  }

  Future<void> _restorePlaybackState() async {
    _restoringPlayback = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('falco_last_session');
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final saved = (data['tracks'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => _FalcoTrack(
                path: item['path'] as String? ?? '',
                title: item['title'] as String? ?? '',
                artist: item['artist'] as String? ?? '',
              ))
          .where((track) => track.path.isNotEmpty && File(track.path).existsSync())
          .toList();
      if (saved.isEmpty) return;
      final storedPath = data['currentPath'] as String?;
      final pathIndex = storedPath == null
          ? -1
          : saved.indexWhere((track) => track.path == storedPath);
      final fallbackIndex = (data['index'] as num? ?? 0).toInt();
      final index = (pathIndex >= 0 ? pathIndex : fallbackIndex)
          .clamp(0, saved.length - 1);
      final position = Duration(milliseconds: (data['positionMs'] as num? ?? 0).toInt());
      final rawOrder = data['shuffleIndices'];
      final restoredOrder = rawOrder is List
          ? rawOrder.whereType<num>().map((value) => value.toInt()).toList()
          : <int>[];
      final validOrder = restoredOrder.length == saved.length &&
          restoredOrder.toSet().length == saved.length &&
          restoredOrder.every((value) => value >= 0 && value < saved.length);
      setState(() { _tracks..clear()..addAll(saved); });
      await _player.setAudioSources(
        saved.map(_sourceFor).toList(),
        initialIndex: index,
        initialPosition: position,
        shuffleOrder: _RestoredShuffleOrder(validOrder ? restoredOrder : const []),
      );
      await _player.setShuffleModeEnabled(data['shuffle'] == true);
      debugPrint('[FALCO][SESSION] restored tracks=${saved.length} index=$index '
          'currentPath=${saved[index].path} shuffle=${data['shuffle'] == true} '
          'order=${_player.shuffleIndices} validSavedOrder=$validOrder');
      final loop = data['loop'] as String? ?? 'off';
      await _player.setLoopMode(LoopMode.values.firstWhere(
        (mode) => mode.name == loop, orElse: () => LoopMode.off));
      if (data['wasPlaying'] == true) {
        try {
          await _player.play();
          debugPrint('[FALCO][PLAYBACK] restore_play_started');
        } catch (error, stackTrace) {
          debugPrint('[FALCO][PLAYBACK][RESTORE_PLAY_ERROR] $error\\n$stackTrace');
          if (mounted) setState(() => _error = error.toString());
        }
      }
      if (mounted) setState(() {});
    } catch (error, stackTrace) {
      debugPrint('[FALCO][SESSION][RESTORE_ERROR] $error\\n$stackTrace');
      // Missing or inaccessible files must not prevent the app from opening.
    } finally {
      _restoringPlayback = false;
    }
  }

  Future<void> _loadCustomBackground() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('custom_theme_background');
    if (path != null && await File(path).exists() && mounted) {
      setState(() => _customBackgroundPath = path);
    }
  }

  Future<void> _pickCustomBackground() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1800,
      );
      if (image == null) return;
      final directory = await getApplicationDocumentsDirectory();
      final extension = image.path.contains('.') ? image.path.split('.').last : 'jpg';
      final saved = await File(image.path).copy(
        '${directory.path}/falco_theme_background.$extension',
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('custom_theme_background', saved.path);
      if (mounted) setState(() => _customBackgroundPath = saved.path);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر اختيار الخلفية: $e')),
      );
    }
  }

  Future<void> _resetCustomBackground() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('custom_theme_background');
    if (mounted) setState(() => _customBackgroundPath = null);
  }

  void _chooseTheme(_FalcoPalette palette) {
    setState(() => _palette = palette);
  }

  void _showThemes() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11100E),
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: StatefulBuilder(
          builder: (context, refreshSheet) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(falcoText('ألوان الواجهة والخلفية','Colors & background'), textAlign: TextAlign.center,
                  style: TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                ListTile(
                  leading: Icon(Icons.color_lens_outlined, color: gold),
                  title: Text(falcoText('اختيار لون الواجهة','Choose interface color')),
                  subtitle: Text(falcoText('لوحة ألوان مرئية سهلة دون أكواد','Visual color controls — no codes')),
                  onTap: () { Navigator.pop(sheetContext); _showColorPicker(); },
                ),
                const Divider(color: Color(0xFF39342B)),
                ListTile(
                  leading: Icon(Icons.wallpaper, color: gold),
                  title: Text(falcoText('اختيار صورة كخلفية مخصصة','Choose custom background image')),
                  subtitle: Text(falcoText('تظل محفوظة بعد إغلاق التطبيق','Saved after closing the app')),
                  onTap: () { Navigator.pop(sheetContext); _pickCustomBackground(); },
                ),
                if (_customBackgroundPath != null)
                  ListTile(
                    leading: Icon(Icons.restore, color: gold),
                    title: Text(falcoText('استعادة الخلفية الأصلية','Restore default background')),
                    onTap: () { Navigator.pop(sheetContext); _resetCustomBackground(); },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _audioAnalysisPermissionGranted = false;
  int? _attachedSessionId;

  Future<void> _requestAudioAnalysisPermission() async {
    if (!Platform.isAndroid || !mounted) return;
    try {
      final status = await Permission.microphone.status;
      if (!status.isGranted && status.isPermanentlyDenied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('إذن تحليل الصوت مرفوض نهائياً. افتح إعدادات التطبيق ثم الأذونات ثم الميكروفون واسمح به.')),
          );
        }
        return;
      }
      final result = status.isGranted ? status : await Permission.microphone.request();
      _audioAnalysisPermissionGranted = result.isGranted;
      if (!result.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('لم يُمنح إذن تحليل الصوت؛ ستعمل الموسيقى لكن المؤثرات الحية ستظل متوقفة. يمكنك السماح به من إعدادات التطبيق.')),
          );
        }
        return;
      }
      if (_lastAudioSessionId != null) {
        await _attachVisualizer(_lastAudioSessionId!);
      }
    } catch (e) {
      _audioAnalysisPermissionGranted = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تفعيل تحليل الصوت: $e')),
        );
      }
    }
  }

  Future<void> _attachVisualizer(int sessionId) async {
    if (!Platform.isAndroid || !_audioAnalysisPermissionGranted || !mounted) return;
    if (_attachedSessionId == sessionId) return;
    try {
      final attached = await _falcoVisualizerMethods.invokeMethod<bool>(
        'attach',
        {'sessionId': sessionId},
      );
      if (attached == true) {
        _attachedSessionId = sessionId;
      } else {
        throw PlatformException(code: 'ATTACH_FAILED', message: 'لم يؤكد Android اتصال محلل الصوت.');
      }
    } on PlatformException catch (e) {
      _attachedSessionId = null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل تحليل الصوت (${e.code}): ${e.message ?? "سبب غير معروف"}')),
        );
      }
    } catch (e) {
      _attachedSessionId = null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في ربط محلل الصوت: $e')),
        );
      }
    }
  }

  Future<void> _requestNotificationPermission() async {
    if (!Platform.isAndroid) return;
    try {
      final before = await Permission.notification.status;
      debugPrint('[FALCO][NOTIFICATION_PERMISSION] before=$before');
      final after = before.isGranted ? before : await Permission.notification.request();
      debugPrint('[FALCO][NOTIFICATION_PERMISSION] after=$after granted=${after.isGranted}');
    } catch (error, stackTrace) {
      debugPrint('[FALCO][NOTIFICATION_PERMISSION][ERROR] $error\\n$stackTrace');
      // Android versions without runtime notification permission need no prompt.
    }
  }

  Future<void> _showPermissionsSettings() async {
    if (!Platform.isAndroid) return;
    var mediaGranted = await _audioQuery.permissionsStatus();
    var notificationGranted = await Permission.notification.isGranted;
    var microphoneGranted = await Permission.microphone.isGranted;
    var overlayGranted = await Permission.systemAlertWindow.isGranted;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11100E),
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          Future<void> refresh() async {
            final media = await _audioQuery.permissionsStatus();
            final notifications = await Permission.notification.isGranted;
            final microphone = await Permission.microphone.isGranted;
            final overlay = await Permission.systemAlertWindow.isGranted;
            setSheetState(() {
              mediaGranted = media;
              notificationGranted = notifications;
              microphoneGranted = microphone;
              overlayGranted = overlay;
            });
          }

          Future<void> grantOverlay() async {
            try {
              if (!await Permission.systemAlertWindow.isGranted) {
                await Permission.systemAlertWindow.request();
              }
            } catch (_) {
              // Android opens a dedicated system settings screen for this special access.
            }
            await refresh();
          }

          Future<void> grantRequired() async {
            // These are the only runtime permissions Falco Player needs:
            // local music access, live FFT analysis, and media notifications.
            await _audioQuery.checkAndRequest();
            await _requestNotificationPermission();
            await _requestAudioAnalysisPermission();
            await refresh();
            if (mounted) await _loadDeviceLibrary();
          }

          Widget permissionRow(String title, String description, bool granted, IconData icon) =>
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon, color: gold),
                title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                subtitle: Text(description, style: const TextStyle(color: muted, fontSize: 11)),
                trailing: Icon(
                  granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                  color: granted ? Colors.greenAccent : Colors.orangeAccent,
                ),
              );

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(falcoText('إعدادات FALCO PLAYER','FALCO PLAYER Settings'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: gold, fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(falcoText('اختر لغة التطبيق ثم راجع الأذونات اللازمة.','Choose the app language, then review required permissions.'),
                    textAlign: TextAlign.center, style: const TextStyle(color: muted, fontSize: 11)),
                  const SizedBox(height: 10),
                  Align(alignment: Alignment.centerLeft, child: Text(falcoText('لغة التطبيق','App language'),
                    style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold))),
                  RadioListTile<String>(dense: true, contentPadding: EdgeInsets.zero,
                    value: 'ar', groupValue: falcoLocale.value.languageCode, activeColor: gold,
                    title: const Text('العربية'),
                    onChanged: (value) { if (value != null) { _setLanguage(value); setSheetState(() {}); } }),
                  RadioListTile<String>(dense: true, contentPadding: EdgeInsets.zero,
                    value: 'en', groupValue: falcoLocale.value.languageCode, activeColor: gold,
                    title: const Text('English'),
                    onChanged: (value) { if (value != null) { _setLanguage(value); setSheetState(() {}); } }),
                  const Divider(color: Color(0xFF39342B)),
                  const SizedBox(height: 6),
                  permissionRow(falcoText('ملفات الموسيقى','Music files'), falcoText('قراءة الأغاني والمجلدات من الهاتف','Read songs and folders from your phone'), mediaGranted, Icons.library_music_rounded),
                  permissionRow(falcoText('تحليل الصوت المباشر','Live audio analysis'), falcoText('إذن الميكروفون اللازم لتحليل FFT والجهير','Microphone access required for FFT and bass analysis'), microphoneGranted, Icons.graphic_eq_rounded),
                  permissionRow(falcoText('إشعارات المشغل','Player notifications'), falcoText('إظهار إشعار التحكم بالموسيقى وشاشة القفل','Show music controls and lock-screen media notification'), notificationGranted, Icons.notifications_active_rounded),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.picture_in_picture_alt_rounded, color: gold),
                    title: Text(falcoText('الظهور فوق التطبيقات الأخرى', 'Display over other apps'),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    subtitle: Text(falcoText(
                      'إذن اختياري للنوافذ العائمة؛ لا يتحكم وحده في أزرار شاشة القفل.',
                      'Optional access for floating windows; it does not control lock-screen media buttons.'),
                      style: const TextStyle(color: muted, fontSize: 11)),
                    trailing: Icon(
                      overlayGranted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                      color: overlayGranted ? Colors.greenAccent : Colors.orangeAccent),
                    onTap: grantOverlay,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: grantRequired,
                    icon: const Icon(Icons.verified_user_outlined),
                    label: Text(falcoText('منح الأذونات المطلوبة','Grant required permissions')),
                    style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      await openAppSettings();
                      await refresh();
                    },
                    icon: Icon(Icons.settings, color: gold),
                    label: Text(falcoText('فتح إعدادات التطبيق في الهاتف','Open app settings on phone'), style: TextStyle(color: gold)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    debugPrint('[FALCO][APP] player page initialized');
    _loadCustomBackground();
    _loadAppearancePreferences();
    _requestNotificationPermission();
    _visualizerSubscription = _falcoVisualizerEvents.receiveBroadcastStream().listen((event) {
      if (event is Map) {
        final rawBands = event['bands'];
        final bands = rawBands is List
            ? rawBands.map((value) => (value as num).toDouble().clamp(0.0, 1.0).toDouble()).toList()
            : List<double>.filled(thirtyBars, 0);
        final frame = _AudioFrame(
          bands: bands,
          bass: ((event['bass'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0).toDouble(),
          mid: ((event['mid'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
          treble: ((event['treble'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
        );
        _audioFrameController.add(frame);
      }
    }, onError: (_) {});
    _audioSessionSubscription = _player.androidAudioSessionIdStream.listen((sessionId) {
      _lastAudioSessionId = sessionId;
      debugPrint('[FALCO][AUDIO_SESSION] id=$sessionId');
      _attachedSessionId = null;
      if (sessionId != null && _audioAnalysisPermissionGranted) {
        unawaited(_attachVisualizer(sessionId));
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadDeviceLibrary(requestPermission: true);
      await _restorePlaybackState();
    });
    _player.positionStream.listen((_) => _schedulePlaybackSave());
    _player.currentIndexStream.listen((_) => _schedulePlaybackSave());
    _player.playerStateStream.listen((state) {
      _schedulePlaybackSave();
      debugPrint('[FALCO][PLAYER_STATE] playing=${state.playing} processing=${state.processingState} index=${_player.currentIndex} positionMs=${_player.position.inMilliseconds}');
    }, onError: (Object error, StackTrace stackTrace) {
      debugPrint('[FALCO][PLAYER_STATE][STREAM_ERROR] $error\\n$stackTrace');
    });
    _player.shuffleModeEnabledStream.listen((value) {
      if (mounted) setState(() => _shuffle = value);
      _schedulePlaybackSave();
    });
    _player.shuffleIndicesStream.listen((_) => _schedulePlaybackSave());
    _player.loopModeStream.listen((value) {
      if (mounted) setState(() => _loopMode = value);
    });
    _player.errorStream.listen((error) {
      debugPrint('[FALCO][PLAYER][ERROR_STREAM] code=${error.code} message=${error.message}');
      if (mounted) setState(() => _error = error.message);
    }, onError: (Object error, StackTrace stackTrace) {
      debugPrint('[FALCO][PLAYER][ERROR_STREAM_FAILURE] $error\\n$stackTrace');
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('[FALCO][APP_LIFECYCLE] state=$state playing=${_player.playing} processing=${_player.processingState} index=${_player.currentIndex} sessionId=$_lastAudioSessionId');
    if (Platform.isAndroid) {
      _falcoVisualizerMethods.invokeMapMethod<String, dynamic>('mediaServiceStatus')
          .then((status) => debugPrint('[FALCO][ANDROID_MEDIA_SERVICE] lifecycle=$state status=$status'))
          .catchError((error) => debugPrint('[FALCO][ANDROID_MEDIA_SERVICE][QUERY_ERROR] $error'));
    }
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive || state == AppLifecycleState.detached) {
      _schedulePlaybackSave();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _playbackSaveTimer?.cancel();
    unawaited(_savePlaybackState());
    _audioSessionSubscription?.cancel();
    _visualizerSubscription?.cancel();
    _audioFrameController.close();
    _falcoVisualizerMethods.invokeMethod<void>('detach').catchError((_) {});
    // Do not dispose the shared AudioPlayer here: the Android media session and
    // foreground playback service must outlive this screen widget.
    super.dispose();
  }

  String _titleFor(_FalcoTrack file) => file.title;

  AudioSource _sourceFor(_FalcoTrack track) => AudioSource.file(
        track.path,
        tag: MediaItem(
          id: track.path,
          title: track.title,
          album: falcoText('مشغل فالكو','FALCO PLAYER'),
          artist: track.artist.isEmpty ? falcoText('موسيقى محلية', 'Local music') : track.artist,
        ),
      );

  Future<void> _loadDeviceLibrary({bool requestPermission = false}) async {
    if (_libraryLoading) return;
    setState(() => _libraryLoading = true);
    try {
      final allowed = requestPermission
          ? await _audioQuery.checkAndRequest()
          : await _audioQuery.permissionsStatus();
      if (!allowed) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('اسمح للتطبيق بالوصول إلى ملفات الصوت لعرض مكتبتك.')),
          );
        }
        return;
      }
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
      );
      final found = songs
          .where((song) => song.data.isNotEmpty)
          .map((song) => _FalcoTrack(
                path: song.data,
                title: song.title.trim().isEmpty ? song.displayNameWOExt : song.title,
                artist: song.artist ?? '',
              ))
          .toList();
      if (!mounted) return;
      setState(() {
        _libraryTracks
          ..clear()
          ..addAll(found);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر قراءة مكتبة الهاتف: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _libraryLoading = false);
      if (mounted && !_audioAnalysisPermissionGranted) {
        // Request audio-analysis permission after the library permission flow, even when
        // the media query returns no tracks. Visualizer needs RECORD_AUDIO independently
        // of whether the library currently contains indexed songs.
        await _requestAudioAnalysisPermission();
      }
    }
  }

  Map<String, List<_FalcoTrack>> _folderGroups() {
    final folders = <String, List<_FalcoTrack>>{};
    for (final track in _libraryTracks) {
      final folder = File(track.path).parent.path;
      folders.putIfAbsent(folder, () => <_FalcoTrack>[]).add(track);
    }
    return folders;
  }

  Future<void> _playTracks(List<_FalcoTrack> tracks, {int startIndex = 0}) async {
    if (tracks.isEmpty) return;
    try {
      setState(() {
        _tracks
          ..clear()
          ..addAll(tracks);
        _error = null;
      });
      await _player.setAudioSources(
        tracks.map(_sourceFor).toList(),
        initialIndex: startIndex,
        initialPosition: Duration.zero,
      );
      await _player.play();
      debugPrint('[FALCO][PLAYBACK] play_started tracks=${tracks.length} index=$startIndex');
      if (mounted) setState(() {});
    } catch (e, stackTrace) {
      debugPrint('[FALCO][PLAYBACK][START_ERROR] $e\\n$stackTrace');
      if (mounted) setState(() => _error = e.toString());
    }
  }

  void _showLibrary() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11100E),
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .72,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Expanded(child: Text(falcoText('مكتبة الموسيقى  •  ${_libraryTracks.length} ملف','MUSIC LIBRARY  •  ${_libraryTracks.length} TRACKS'),
                    style: TextStyle(color: gold, fontWeight: FontWeight.w800, letterSpacing: 1.2))),
                  IconButton(onPressed: () => _loadDeviceLibrary(requestPermission: true), icon: Icon(Icons.refresh, color: gold)),
                  TextButton(onPressed: _libraryTracks.isEmpty ? null : () {
                    Navigator.pop(sheetContext);
                    _playTracks(_libraryTracks);
                  }, child: Text(falcoText('تشغيل الكل','PLAY ALL'), style: TextStyle(color: gold))),
                ]),
              ),
              const Divider(color: Color(0xFF39342B), height: 1),
              Expanded(
                child: _libraryLoading
                    ? Center(child: CircularProgressIndicator(color: gold))
                    : ListView.builder(
                        itemCount: _libraryTracks.length,
                        itemBuilder: (context, index) {
                          final track = _libraryTracks[index];
                          return ListTile(
                            leading: Icon(Icons.music_note, color: gold),
                            title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(track.artist.isEmpty ? File(track.path).parent.path : track.artist,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                            onTap: () {
                              Navigator.pop(sheetContext);
                              _playTracks([track]);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFolders() {
    final folders = _folderGroups();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11100E),
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .72,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Expanded(child: Text(falcoText('تصفح المجلدات  •  ${folders.length} مجلد','BROWSE FOLDERS  •  ${folders.length} FOLDERS'),
                    style: TextStyle(color: gold, fontWeight: FontWeight.w800, letterSpacing: 1.2))),
                  IconButton(onPressed: _loadDeviceLibrary, icon: Icon(Icons.refresh, color: gold)),
                ]),
              ),
              const Divider(color: Color(0xFF39342B), height: 1),
              Expanded(
                child: folders.isEmpty
                    ? Center(child: Text(_libraryLoading ? falcoText('جارٍ فحص الموسيقى...','Scanning music...') : falcoText('لم يتم العثور على مجلدات موسيقى','No music folders found'),
                        style: const TextStyle(color: muted)))
                    : ListView(
                        children: folders.entries.map((entry) {
                          final folderName = entry.key.split(Platform.pathSeparator).last;
                          return ListTile(
                            leading: Icon(Icons.folder_rounded, color: gold),
                            title: Text(folderName.isEmpty ? entry.key : folderName,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(falcoText('${entry.value.length} ملف صوتي','${entry.value.length} tracks'),
                              style: const TextStyle(color: muted)),
                            trailing: Icon(Icons.chevron_right, color: gold),
                            onTap: () {
                              Navigator.pop(sheetContext);
                              _showFolderContents(entry.key, entry.value);
                            },
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFolderContents(String folder, List<_FalcoTrack> tracks) {
    final folderName = folder.split(Platform.pathSeparator).last;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11100E),
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .72,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(folderName.isEmpty ? folder : folderName,
                      style: TextStyle(color: gold, fontWeight: FontWeight.w800)),
                    Text(falcoText('${tracks.length} ملف صوتي','${tracks.length} tracks'), style: const TextStyle(color: muted, fontSize: 11)),
                  ])),
                  TextButton(onPressed: () {
                    Navigator.pop(sheetContext);
                    _playTracks(tracks);
                  }, child: Text(falcoText('تشغيل الكل','PLAY ALL'), style: TextStyle(color: gold))),
                ]),
              ),
              const Divider(color: Color(0xFF39342B), height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: tracks.length,
                  itemBuilder: (context, index) {
                    final track = tracks[index];
                    return ListTile(
                      leading: Icon(Icons.music_note, color: gold),
                      title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _playTracks([track]);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEqualizer() async {
    if (_player.audioSource == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('شغّل أغنية أولاً لتفعيل معادل الصوت.')),
      );
      return;
    }
    try {
      final params = await _equalizer.parameters;
      await _equalizer.setEnabled(true);
      const presets = <String, List<double>>{
        'Flat': [0, 0, 0, 0, 0],
        'Pop': [-1, 2, 4, 2, -1],
        'Rock': [4, 2, -1, 2, 4],
        'Rap / Hip-Hop': [5, 3, 0, 2, 4],
        'Metal': [4, 1, -2, 3, 4],
        'Classical': [3, 2, 0, 2, 3],
        'Jazz': [3, 1, -1, 2, 3],
        'Blues': [2, 1, 0, 2, 3],
        'EDM': [5, 3, 0, 3, 5],
        'Dance': [4, 2, 0, 2, 4],
        'R&B': [4, 2, 0, 3, 2],
        'Acoustic': [2, 1, 2, 2, 1],
        'Vocal': [-2, 0, 3, 4, 2],
        'Bass Boost': [6, 4, 1, 0, 0],
        'Treble Boost': [0, 0, 1, 4, 6],
        'Country': [2, 1, 0, 2, 3],
        'Reggae': [4, 2, 0, 3, 2],
        'Podcast': [-3, 0, 4, 3, -2],
        'Spoken Word': [-2, 1, 4, 2, -2],
        'Deep Bass': [6, 5, 2, 0, -1],
        'Soft': [-2, 0, 2, 1, -2],
        'Loudness': [4, 2, 0, 2, 4],
        'Headphones': [2, 1, 0, 1, 2],
        'Small Speakers': [4, 2, 1, 3, 4],
      };
      final prefs = await SharedPreferences.getInstance();
      String selectedPreset = prefs.getString('falco_eq_preset') ?? 'Flat';
      if (selectedPreset != 'Custom' && !presets.containsKey(selectedPreset)) {
        selectedPreset = 'Flat';
      }
      final savedGains = prefs.getStringList('falco_eq_gains');
      if (savedGains != null && savedGains.length == params.bands.length) {
        for (var i = 0; i < params.bands.length; i++) {
          final value = double.tryParse(savedGains[i]);
          if (value != null) {
            await params.bands[i].setGain(
              value.clamp(params.minDecibels, params.maxDecibels).toDouble(),
            );
          }
        }
      } else {
        selectedPreset = 'Flat';
      }
      await _equalizer.setEnabled(prefs.getBool('falco_eq_enabled') ?? true);
      if (!mounted) return;
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: const Color(0xFF11100E),
        isScrollControlled: true,
        builder: (sheetContext) => StatefulBuilder(
          builder: (context, setSheetState) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * .62,
                child: Column(
                  children: [
                    Row(children: [
                      Expanded(child: Text(falcoText('معادل الصوت FALCO','FALCO EQUALIZER'),
                        style: TextStyle(color: gold, fontWeight: FontWeight.w800, letterSpacing: 2))),
                      Switch(
                        value: _equalizer.enabled,
                        activeColor: gold,
                        onChanged: (value) async {
                          await _equalizer.setEnabled(value);
                          await prefs.setBool('falco_eq_enabled', value);
                          setSheetState(() {});
                        },
                      ),
                    ]),
                    Text(falcoText('اضبط نطاقات التردد لتشكيل الصوت','Adjust each frequency band to shape your sound'),
                      style: const TextStyle(color: muted, fontSize: 11)),
                    const SizedBox(height: 8),
                    DropdownButton<String>(
                      value: selectedPreset,
                      isExpanded: true,
                      dropdownColor: const Color(0xFF201B13),
                      underline: Container(height: 1, color: gold),
                      items: [...presets.keys, 'Custom'].map((name) => DropdownMenuItem(
                        value: name,
                        child: Text(_equalizerPresetLabel(name), style: TextStyle(color: gold)),
                      )).toList(),
                      onChanged: (name) async {
                        if (name == null) return;
                        selectedPreset = name;
                        await prefs.setString('falco_eq_preset', name);
                        if (name == 'Custom') {
                          setSheetState(() {});
                          return;
                        }
                        final profile = presets[name]!;
                        for (var i = 0; i < params.bands.length; i++) {
                          final sourceIndex = params.bands.length <= 1
                              ? 2
                              : (i * 4 / (params.bands.length - 1)).round();
                          final gain = profile[sourceIndex].clamp(
                            params.minDecibels, params.maxDecibels,
                          ).toDouble();
                          await params.bands[i].setGain(gain);
                        }
                        await prefs.setStringList(
                          'falco_eq_gains',
                          params.bands.map((band) => band.gain.toString()).toList(),
                        );
                        setSheetState(() {});
                      },
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: params.bands.map((band) => Expanded(
                          child: Column(
                            children: [
                              Expanded(
                                child: RotatedBox(
                                  quarterTurns: 3,
                                  child: Slider(
                                    min: params.minDecibels,
                                    max: params.maxDecibels,
                                    value: band.gain.clamp(params.minDecibels, params.maxDecibels).toDouble(),
                                    activeColor: gold,
                                    inactiveColor: const Color(0xFF51452F),
                                    onChanged: (value) async {
                                      await band.setGain(value);
                                      selectedPreset = 'Custom';
                                      await prefs.setString('falco_eq_preset', 'Custom');
                                      await prefs.setStringList(
                                        'falco_eq_gains',
                                        params.bands.map((item) => item.gain.toString()).toList(),
                                      );
                                      setSheetState(() {});
                                    },
                                  ),
                                ),
                              ),
                              Text(band.centerFrequency >= 1000
                                  ? '${(band.centerFrequency / 1000).toStringAsFixed(1)}k'
                                  : band.centerFrequency.round().toString(),
                                style: const TextStyle(color: muted, fontSize: 9)),
                              Text(band.gain.toStringAsFixed(1),
                                style: TextStyle(color: gold, fontSize: 9)),
                            ],
                          ),
                        )).toList(),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        for (final band in params.bands) {
                          await band.setGain(0);
                        }
                        selectedPreset = 'Flat';
                        await prefs.setString('falco_eq_preset', 'Flat');
                        await prefs.setStringList(
                          'falco_eq_gains',
                          params.bands.map((band) => band.gain.toString()).toList(),
                        );
                        setSheetState(() {});
                      },
                      icon: Icon(Icons.restart_alt, color: gold),
                      label: Text(falcoText('إعادة ضبط المعادل','RESET EQUALIZER'), style: TextStyle(color: gold)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تهيئة معادل الصوت: $e')),
        );
      }
    }
  }

  Future<void> _chooseMusic() async {
    if (_loadingFiles) return;
    setState(() {
      _loadingFiles = true;
      _error = null;
    });
    try {
      final result = await FilePicker.pickFiles(type: FileType.audio);
      if (result.isEmpty) return;
      final valid = result.where((file) => file.path != null)
          .map((file) {
            final dot = file.name.lastIndexOf('.');
            return _FalcoTrack(
              path: file.path!,
              title: dot > 0 ? file.name.substring(0, dot) : file.name,
              artist: '',
            );
          }).toList();
      if (valid.isEmpty) {
        throw Exception('لم أستطع الوصول إلى مسارات الملفات المختارة.');
      }
      await _playTracks(valid);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تمت إضافة ${valid.length} ملف صوتي إلى قائمة التشغيل')),
        );
      }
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

  Future<void> _exitPlayer() async {
    // Back backgrounds the app without stopping or disposing the player/service.
    await _savePlaybackState();
    try {
      final moved = await _falcoVisualizerMethods.invokeMethod<bool>('moveTaskToBack');
      debugPrint('[FALCO][APP] moveTaskToBack result=$moved');
    } catch (error, stackTrace) {
      debugPrint('[FALCO][APP][BACKGROUND_ERROR] $error\\n$stackTrace');
      await SystemNavigator.pop();
    }
  }

  Future<void> _togglePlay() async {
    if (_tracks.isEmpty) {
      await _chooseMusic();
      return;
    }
    try {
      if (_player.playing) {
        await _player.pause();
        debugPrint('[FALCO][PLAYBACK] pause_completed');
      } else {
        await _player.play();
        debugPrint('[FALCO][PLAYBACK] play_completed');
      }
    } catch (error, stackTrace) {
      debugPrint('[FALCO][PLAYBACK][TOGGLE_ERROR] $error\\n$stackTrace');
      if (mounted) setState(() => _error = error.toString());
    }
  }

  Future<void> _toggleShuffle() async {
    try {
      final next = !_player.shuffleModeEnabled;
      if (next) await _player.shuffle();
      await _player.setShuffleModeEnabled(next);
      _schedulePlaybackSave();
      debugPrint('[FALCO][SHUFFLE] enabled=$next order=${_player.shuffleIndices}');
    } catch (error, stackTrace) {
      debugPrint('[FALCO][SHUFFLE][ERROR] $error\\n$stackTrace');
      if (mounted) setState(() => _error = error.toString());
    }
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
                    Expanded(
                      child: Text(
                        falcoText('قائمة الانتظار','PLAY QUEUE'),
                        style: TextStyle(
                          color: gold,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                    Text(falcoText('${_tracks.length} ملف صوتي','${_tracks.length} tracks'),
                        style: const TextStyle(color: muted)),
                  ],
                ),
              ),
              const Divider(color: Color(0xFF39342B), height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: _tracks.length,
                  itemBuilder: (context, index) => ListTile(
                    leading: Icon(Icons.music_note, color: gold),
                    title: Text(
                      _titleFor(_tracks[index]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(_tracks[index].artist,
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
    return WillPopScope(
      onWillPop: () async { await _exitPlayer(); return false; },
      child: Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_customBackgroundPath != null && File(_customBackgroundPath!).existsSync())
            Image.file(File(_customBackgroundPath!), fit: BoxFit.cover)
          else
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
          DecoratedBox(
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: _customBackgroundPath == null ? 0 : .48)),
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
                          _Header(accent: gold, onThemes: _showThemes, onSettings: _showPermissionsSettings),
                          SizedBox(height: compact ? 12 : 22),
                          Expanded(
                            child: Column(
                              children: [
                                Expanded(
                                  flex: compact ? 4 : 5,
                                  child: _Artwork(
                                    accent: gold,
                                    playingStream: _player.playingStream,
                                    style: _visualizerStyle,
                                    audioFrameStream: _audioFrameController.stream,
                                    onStyleChanged: (value) => setState(() => _visualizerStyle = value),
                                  ),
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
      ),
    );
  }

  Widget _playerControls() => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            falcoText('يعمل الآن','NOW PLAYING'),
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
                  : falcoText('اختر الموسيقى','Select your music');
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
                ? (_libraryTracks.isEmpty
                    ? falcoText('مكتبتك الموسيقية جاهزة','Your personal library, ready when you are.')
                    : falcoText('${_libraryTracks.length} أغنية في مكتبتك','${_libraryTracks.length} songs in your library'))
                : falcoText('${_tracks.length} ملف في قائمة الانتظار','${_tracks.length} tracks in your queue'),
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
                tooltip: falcoText('خلط','Shuffle'),
                icon: Icon(Icons.shuffle_rounded,
                    color: _shuffle ? gold : muted, size: 20),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: _skipPrevious,
                tooltip: falcoText('السابق','Previous'),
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
                tooltip: falcoText('التالي','Next'),
                icon: const Icon(Icons.skip_next_rounded,
                    color: Colors.white, size: 32),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: _cycleRepeat,
                tooltip: falcoText('تكرار','Repeat'),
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
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: gold),
                        )
                      : const Icon(Icons.library_music_outlined, size: 18),
                  label: Text(_loadingFiles ? falcoText('جارٍ التحميل...','LOADING...') : falcoText('اختيار الموسيقى','CHOOSE MUSIC')),
                  style: _goldButtonStyle(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _tracks.isEmpty ? null : _showQueue,
                  icon: const Icon(Icons.queue_music, size: 18),
                  label: Text(falcoText('قائمة الانتظار','QUEUE')),
                  style: _goldButtonStyle(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: _libraryLoading ? null : _showLibrary,
                icon: const Icon(Icons.library_music, size: 15),
                label: Text(falcoText('المكتبة','LIBRARY')),
                style: _goldButtonStyle(),
              )),
              const SizedBox(width: 6),
              Expanded(child: OutlinedButton.icon(
                onPressed: _libraryLoading ? null : _showFolders,
                icon: const Icon(Icons.folder_open, size: 15),
                label: Text(falcoText('المجلدات','FOLDERS')),
                style: _goldButtonStyle(),
              )),
              const SizedBox(width: 6),
              Expanded(child: OutlinedButton.icon(
                onPressed: _showEqualizer,
                icon: const Icon(Icons.equalizer, size: 15),
                label: Text(falcoText('معادل الصوت','EQUALIZER')),
                style: _goldButtonStyle(),
              )),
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
  const _Header({required this.accent, required this.onThemes, required this.onSettings});
  final Color accent;
  final VoidCallback onThemes;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 62,
            height: 62,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFE8A6), Color(0xFFD7B15E), Color(0xFF684719), Color(0xFF17110A)],
                stops: [0, .28, .72, 1],
              ),
              boxShadow: [
                BoxShadow(color: accent.withValues(alpha: .42), blurRadius: 16, spreadRadius: 1),
                const BoxShadow(color: Colors.black, blurRadius: 7, offset: Offset(3, 5)),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: Alignment(-.55, -.72),
                  colors: [Color(0xFF5B4A2E), Color(0xFF090909)],
                ),
              ),
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset('assets/images/falco_logo.png', fit: BoxFit.cover),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.center,
                          colors: [Colors.white.withValues(alpha: .32), Colors.transparent],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
                const SizedBox(height: 4),
                const Text(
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
            tooltip: falcoText('الثيمات','Themes'),
            icon: Icon(Icons.palette_outlined, color: accent, size: 25),
          ),
          IconButton(
            onPressed: onSettings,
            tooltip: falcoText('الإعدادات والأذونات','Settings and permissions'),
            icon: Icon(Icons.settings_rounded, color: accent, size: 24),
          ),
        ],
      );
}

class _AudioFrame {
  const _AudioFrame({required this.bands, required this.bass, required this.mid, required this.treble});
  final List<double> bands;
  final double bass;
  final double mid;
  final double treble;
  factory _AudioFrame.silent() => _AudioFrame(bands: List<double>.filled(thirtyBars, 0), bass: 0, mid: 0, treble: 0);
}

class _Artwork extends StatefulWidget {
  const _Artwork({
    required this.accent,
    required this.playingStream,
    required this.style,
    required this.audioFrameStream,
    required this.onStyleChanged,
  });
  final Color accent;
  final Stream<bool> playingStream;
  final int style;
  final Stream<_AudioFrame> audioFrameStream;
  final ValueChanged<int> onStyleChanged;

  @override
  State<_Artwork> createState() => _ArtworkState();
}

class _ArtworkState extends State<_Artwork> with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  StreamSubscription<bool>? _playingSubscription;
  StreamSubscription<_AudioFrame>? _frameSubscription;
  bool _playing = false;
  _AudioFrame _frame = _AudioFrame.silent();

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(vsync: this, duration: const Duration(seconds: 8));
    _playingSubscription = widget.playingStream.listen((playing) {
      if (!mounted) return;
      setState(() => _playing = playing);
      if (playing) { _motion.repeat(); } else { _motion.stop(); }
    });
    _frameSubscription = widget.audioFrameStream.listen((frame) {
      if (mounted) setState(() => _frame = frame);
    });
  }

  @override
  void dispose() {
    _playingSubscription?.cancel();
    _frameSubscription?.cancel();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final side = math.min(constraints.maxWidth, constraints.maxHeight).toDouble();
      final discSize = side * .68;
      return AnimatedBuilder(
        animation: _motion,
        builder: (context, child) => Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              painter: _AudioVisualizerPainter(
                accent: widget.accent,
                phase: _motion.value * math.pi * 2,
                active: _playing,
                style: widget.style,
                frame: _frame,
              ),
              child: const SizedBox.expand(),
            ),
            Positioned(
              top: 0,
              right: 2,
              child: PopupMenuButton<int>(
                tooltip: 'اختيار التأثير',
                color: const Color(0xFF17130D),
                onSelected: widget.onStyleChanged,
                itemBuilder: (context) => [
                  PopupMenuItem(value: 0, child: Text(falcoText('أسطوانة دوارة','Spinning Vinyl / CD'))),
                  PopupMenuItem(value: 1, child: Text(falcoText('أشرطة صوتية / معادل','Audio Bars / Equalizer'))),
                  PopupMenuItem(value: 2, child: Text(falcoText('موجات صوتية','Audio Waveforms'))),
                  PopupMenuItem(value: 3, child: Text(falcoText('جسيمات متفاعلة','Reacting Particles'))),
                  PopupMenuItem(value: 4, child: Text(falcoText('طيف مربع – أشرطة كبيرة','SQUARE SPECTRUM – Large Bars'))),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF17130D),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: widget.accent.withValues(alpha: .65)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.graphic_eq, color: widget.accent, size: 16),
                    const SizedBox(width: 5),
                    Text(
                      const ['VINYL', 'BARS', 'WAVES', 'PARTICLES', 'SQUARE'][widget.style.clamp(0, 4).toInt()],
                      style: TextStyle(color: widget.accent, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1),
                    ),
                    const Icon(Icons.arrow_drop_down, color: Colors.white70, size: 17),
                  ]),
                ),
              ),
            ),
            Positioned(
              top: 2,
              child: Text('FALCO • ROYAL AUDIO',
                style: TextStyle(color: widget.accent.withValues(alpha: .85), fontSize: 9, letterSpacing: 3, fontWeight: FontWeight.w700)),
            ),
            if (widget.style != 4)
              Transform.rotate(
              angle: widget.style == 0 && _playing ? _motion.value * math.pi * 2 : 0,
              child: Container(
                width: discSize,
                height: discSize,
                padding: EdgeInsets.all(discSize * .075),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(colors: [Color(0xFF38332A), Color(0xFF111111), Color(0xFF030303)], stops: [0, .58, 1]),
                  border: Border.all(color: widget.accent.withValues(alpha: .9), width: 2),
                  boxShadow: [BoxShadow(color: widget.accent.withValues(alpha: .24), blurRadius: 28, spreadRadius: 3)],
                ),
                child: Stack(alignment: Alignment.center, children: [
                  for (var i = 0; i < 5; i++)
                    Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: .07 + i * .012), width: 1))),
                  ClipOval(child: Image.asset('assets/images/falco_artwork.png', width: discSize * .76, height: discSize * .76, fit: BoxFit.cover, alignment: Alignment.topCenter)),
                  Container(width: discSize * .76, height: discSize * .76, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: widget.accent, width: 2.2), boxShadow: [BoxShadow(color: widget.accent.withValues(alpha: .28), blurRadius: 18)])),
                  Container(width: 9, height: 9, decoration: BoxDecoration(shape: BoxShape.circle, color: widget.accent, border: Border.all(color: Colors.black, width: 2))),
                ]),
              ),
            ),
            Positioned(
              bottom: 8, left: 0, right: 0,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (widget.style == 1 || widget.style == 0)
                  _SpectrumBars(frame: _frame, accent: widget.accent, active: _playing),
                const SizedBox(height: 7),
                Text(
                  const ['SPINNING VINYL', 'AUDIO SPECTRUM', 'PULSE WAVEFORMS', 'PARTICLE FIELD', 'SQUARE SPECTRUM'][widget.style.clamp(0, 4).toInt()],
                  style: TextStyle(color: widget.accent, fontSize: 9, letterSpacing: 3.5, fontWeight: FontWeight.w700),
                ),
              ]),
            ),
          ],
        ),
      );
    },
  );
}

class _SpectrumBars extends StatelessWidget {
  const _SpectrumBars({required this.frame, required this.accent, required this.active});
  final _AudioFrame frame;
  final Color accent;
  final bool active;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 34,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(thirtyBars, (i) {
        final value = i < frame.bands.length ? frame.bands[i] : 0.0;
        final height = active ? 3 + value * 31 : 3.0;
        return Container(
          width: 3, height: height, margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: active ? HSVColor.fromAHSV(1, (28 + i * 9 + value * 55) % 360, .82, .72 + value * .28).toColor() : accent.withValues(alpha: .28),
            borderRadius: BorderRadius.circular(4),
            boxShadow: active && value > .15 ? [BoxShadow(color: HSVColor.fromAHSV(.72, (28 + i * 9 + value * 55) % 360, .9, 1).toColor(), blurRadius: 5 + value * 5)] : null,
          ),
        );
      }),
    ),
  );
}

const int thirtyBars = 30;

class _AudioVisualizerPainter extends CustomPainter {
  _AudioVisualizerPainter({required this.accent, required this.phase, required this.active, required this.style, required this.frame});
  final Color accent;
  final double phase;
  final bool active;
  final int style;
  final _AudioFrame frame;

  Color _liveColor(double energy, int index, {double alpha = 1}) {
    if (!active) return accent.withValues(alpha: alpha);
    final hue = (28 + index * 17 + energy * 115 + phase * 18) % 360;
    return HSVColor.fromAHSV(alpha, hue, .78 + energy * .2, .72 + energy * .28).toColor();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .48);
    if (style == 4 || style == 1) {
      // Both spectrum modes use extruded 3D bars; the classic equalizer is wider
      // and lower, while SQUARE keeps its taller floating stage.
      final isSquare = style == 4;
      final width = size.width * (isSquare ? .84 : .94);
      final floorY = center.dy + size.height * (isSquare ? .27 : .20);
      final gap = width * .012;
      final barWidth = (width - gap * (thirtyBars - 1)) / thirtyBars;
      final left = (size.width - width) / 2;

      final floorGlow = Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: active ? (.12 + frame.bass * .2) : .05),
            accent.withValues(alpha: .025),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCenter(
          center: Offset(center.dx, floorY + 9),
          width: width * 1.12,
          height: size.height * .24,
        ));
      canvas.drawOval(
        Rect.fromCenter(center: Offset(center.dx, floorY + 9), width: width * 1.12, height: size.height * .24),
        floorGlow,
      );

      for (var i = 0; i < thirtyBars; i++) {
        final rawBand = i < frame.bands.length ? frame.bands[i] : 0.0;
        final band = rawBand.clamp(0.0, 1.0).toDouble();
        final bassWeight = i < 8 ? (1 - i / 10) : 0.0;
        final midWeight = i >= 8 && i < 21 ? .18 : 0.0;
        final trebleWeight = i >= 21 ? .16 : 0.0;
        final bassBoost = frame.bass * bassWeight * .72;
        final midBoost = frame.mid * midWeight;
        final trebleBoost = frame.treble * trebleWeight;
        final energy = active
            ? (band * .76 + bassBoost + midBoost + trebleBoost).clamp(0.0, 1.0).toDouble()
            : 0.0;
        final height = size.height * (.025 + energy * (isSquare ? .43 : .31));
        final x = left + i * (barWidth + gap);
        final front = Rect.fromLTWH(x, floorY - height, barWidth, height);
        final depth = math.max(2.0, barWidth * .42);
        final lift = math.max(3.0, depth * .85);
        final hue = (30 + i * 8.5 + energy * 95 + phase * 9) % 360;
        final color = active
            ? HSVColor.fromAHSV(1, hue, .82, .72 + energy * .28).toColor()
            : accent.withValues(alpha: .32);
        final sideColor = Color.lerp(color, Colors.black, .48)!;
        final topColor = Color.lerp(color, Colors.white, .62)!;

        if (active && energy > .12) {
          final glow = Paint()
            ..color = color.withValues(alpha: .18 + energy * .24)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 + energy * 8);
          canvas.drawRRect(
            RRect.fromRectAndRadius(front.inflate(1.5), Radius.circular(barWidth * .28)),
            glow,
          );
        }

        // Right side face creates visible extrusion and depth.
        final side = Path()
          ..moveTo(front.right, front.top)
          ..lineTo(front.right + depth, front.top - lift)
          ..lineTo(front.right + depth, floorY - lift)
          ..lineTo(front.right, floorY)
          ..close();
        canvas.drawPath(side, Paint()..color = sideColor);

        // Top bevel catches the moving light.
        final top = Path()
          ..moveTo(front.left, front.top)
          ..lineTo(front.left + depth, front.top - lift)
          ..lineTo(front.right + depth, front.top - lift)
          ..lineTo(front.right, front.top)
          ..close();
        canvas.drawPath(top, Paint()..color = topColor.withValues(alpha: active ? .92 : .38));

        final frontPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              topColor.withValues(alpha: active ? 1 : .45),
              color,
              sideColor,
            ],
          ).createShader(front);
        canvas.drawRRect(
          RRect.fromRectAndRadius(front, Radius.circular(barWidth * .22)),
          frontPaint,
        );

        // Thin specular edge gives each bar a polished 3D metallic finish.
        final edge = Paint()
          ..color = Colors.white.withValues(alpha: active ? (.10 + energy * .34) : .08)
          ..strokeWidth = .7;
        canvas.drawLine(Offset(front.left + .5, front.top + 2), Offset(front.left + .5, floorY - 2), edge);
      }

      final baselinePaint = Paint()
        ..shader = LinearGradient(
          colors: [Colors.transparent, accent.withValues(alpha: .62), Colors.transparent],
        ).createShader(Rect.fromLTWH(left, floorY, width, 1))
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(left, floorY + 2), Offset(left + width, floorY + 2), baselinePaint);
      return;
    }
    final baseRadius = (math.min(size.width, size.height) * .36).toDouble();
    final bassPulse = active ? frame.bass * 24 : 0.0;
    if (style == 0 || style == 2) {
      for (var ring = 0; ring < (style == 2 ? 6 : 3); ring++) {
        final bandValue = frame.bands[(ring * 4).clamp(0, frame.bands.length - 1).toInt()];
        final wave = active ? bandValue * (style == 2 ? 18 : 12) + frame.bass * 8 : 0.0;
        final radius = baseRadius + ring * (style == 2 ? 9 : 12) + wave;
        final ringColor = _liveColor(bandValue, ring * 7, alpha: active ? (.34 - ring * (style == 2 ? .035 : .06)).clamp(.08, .4) : .12);
        // Layered lower shadow and upper specular edge give the rings visible depth.
        canvas.drawCircle(center.translate(0, 2.5), radius,
          Paint()..style = PaintingStyle.stroke..strokeWidth = ring == 0 ? 3.2 : 2.2
            ..color = Colors.black.withValues(alpha: .48));
        canvas.drawCircle(center, radius, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ring == 0 ? 2.2 : 1.35
          ..shader = LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Colors.white.withValues(alpha: active ? .72 : .18), ringColor, Color.lerp(ringColor, Colors.black, .55)!],
          ).createShader(Rect.fromCircle(center: center, radius: radius)));
        canvas.drawArc(Rect.fromCircle(center: center.translate(0, -1.2), radius: radius),
          math.pi * 1.08, math.pi * .72, false,
          Paint()..style = PaintingStyle.stroke..strokeWidth = .7
            ..color = Colors.white.withValues(alpha: active ? .42 : .1));
      }
    }

    if (style == 0 || style == 3) {
      for (var i = 0; i < (style == 3 ? 72 : 32); i++) {
        final angle = (math.pi * 2 * i / (style == 3 ? 72 : 32)) + (active ? phase * (style == 3 ? .32 : .18) : 0);
        final localBand = frame.bands[(i * frame.bands.length ~/ (style == 3 ? 72 : 32)).clamp(0, frame.bands.length - 1).toInt()];
        final energy = active ? (localBand * .7 + frame.bass * .3) : 0.0;
        final orbit = baseRadius + 18 + energy * (style == 3 ? 26 : 15);
        final point = Offset(center.dx + math.cos(angle) * orbit, center.dy + math.sin(angle) * orbit);
        final radius = style == 3 ? 1.8 + energy * 3.2 : 1.6 + energy * 2.0;
        final particleColor = _liveColor(energy, i, alpha: active ? (.48 + energy * .52) : .32);
        // Spherical 3D particles: soft cast shadow, radial highlight and depth.
        canvas.drawCircle(point.translate(1.4, 2.2), radius * 1.12,
          Paint()..color = Colors.black.withValues(alpha: .42));
        canvas.drawCircle(point, radius, Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.38, -.42),
            radius: 1,
            colors: [Colors.white.withValues(alpha: .95), particleColor, Color.lerp(particleColor, Colors.black, .72)!],
            stops: const [0, .28, 1],
          ).createShader(Rect.fromCircle(center: point, radius: radius)));
        canvas.drawCircle(point.translate(-radius * .28, -radius * .3), radius * .2,
          Paint()..color = Colors.white.withValues(alpha: active ? .78 : .18));
      }
    }

    if (style == 2) {
      final waveColor = _liveColor(frame.bass, 12, alpha: .9);
      final wavePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [Colors.white.withValues(alpha: .92), waveColor, Color.lerp(waveColor, Colors.black, .5)!],
        ).createShader(Rect.fromLTWH(0, center.dy - 42, size.width, 84));
      final path = Path();
      for (var i = 0; i < frame.bands.length; i++) {
        final x = size.width * i / (frame.bands.length - 1);
        final y = center.dy + (active ? (frame.bands[i] - .5) * 70 : 0);
        if (i == 0) { path.moveTo(x, y); } else { path.lineTo(x, y); }
      }
      final shadowPath = Path();
      for (var i = 0; i < frame.bands.length; i++) {
        final x = size.width * i / (frame.bands.length - 1);
        final y = center.dy + (active ? (frame.bands[i] - .5) * 70 : 0) + 3.5;
        if (i == 0) { shadowPath.moveTo(x, y); } else { shadowPath.lineTo(x, y); }
      }
      canvas.drawPath(shadowPath, Paint()
        ..style = PaintingStyle.stroke..strokeWidth = 6..strokeCap = StrokeCap.round
        ..color = Colors.black.withValues(alpha: .55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke..strokeWidth = 7..strokeCap = StrokeCap.round
        ..color = waveColor.withValues(alpha: .24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawPath(path, wavePaint);
      canvas.drawPath(path.shift(const Offset(0, -1.2)), Paint()
        ..style = PaintingStyle.stroke..strokeWidth = .8..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: active ? .72 : .16));
    }
    if (style == 0 && active && bassPulse > 0) {
      final glow = Paint()..color = _liveColor(frame.bass, 3, alpha: (frame.bass * .22).clamp(0, .22).toDouble())..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
      canvas.drawCircle(center, baseRadius * .88 + bassPulse, glow);
    }
  }

  @override
  bool shouldRepaint(covariant _AudioVisualizerPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.accent != accent || oldDelegate.active != active ||
      oldDelegate.style != style || oldDelegate.frame != frame;
}

class _FalcoPalette {
  const _FalcoPalette(this.name, this.accent, this.background);
  final String name;
  final Color accent;
  final Color background;

  static const royal = _FalcoPalette('Default', Color(0xFFD7B15E), Color(0xFF24190D));
}


class _RestoredShuffleOrder extends ShuffleOrder {
  _RestoredShuffleOrder(List<int> savedOrder) : _savedOrder = List<int>.of(savedOrder);

  final List<int> _savedOrder;
  final List<int> _indices = <int>[];

  @override
  List<int> get indices => _indices;

  @override
  void clear() => _indices.clear();

  @override
  void insert(int index, int count) {
    if (_indices.isEmpty && index == 0 && count == _savedOrder.length &&
        _savedOrder.toSet().length == count &&
        _savedOrder.every((value) => value >= 0 && value < count)) {
      _indices.addAll(_savedOrder);
      return;
    }
    for (var i = 0; i < _indices.length; i++) {
      if (_indices[i] >= index) _indices[i] += count;
    }
    final added = List<int>.generate(count, (i) => index + i);
    added.shuffle(math.Random());
    _indices.addAll(added);
  }

  @override
  void removeRange(int start, int end) {
    _indices.removeWhere((value) => value >= start && value < end);
    for (var i = 0; i < _indices.length; i++) {
      if (_indices[i] >= end) _indices[i] -= end - start;
    }
  }

  @override
  void shuffle({int? initialIndex}) {
    if (_indices.length <= 1) return;
    _indices.shuffle(math.Random());
    if (initialIndex != null && _indices.contains(initialIndex)) {
      final oldFirst = _indices.first;
      final position = _indices.indexOf(initialIndex);
      _indices[0] = initialIndex;
      _indices[position] = oldFirst;
    }
  }
}

class _FalcoTrack {
  const _FalcoTrack({
    required this.path,
    required this.title,
    required this.artist,
  });
  final String path;
  final String title;
  final String artist;
}
