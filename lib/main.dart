import 'package:flutter/material.dart';

void main() {
  runApp(const FalcoPlayerApp());
}

class FalcoPlayerApp extends StatelessWidget {
  const FalcoPlayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FALCO PLAYER',
      debugShowCheckedModeBanner: false,
      theme: FalcoTheme.dark,
      home: const PlayerHomePage(),
    );
  }
}

class FalcoTheme {
  static const gold = Color(0xFFD6AD55);
  static const deepGold = Color(0xFF8E6A2B);
  static const background = Color(0xFF080808);
  static const panel = Color(0xFF121212);
  static const muted = Color(0xFF85817A);

  static ThemeData get dark => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: const ColorScheme.dark(
          primary: gold,
          secondary: deepGold,
          surface: panel,
        ),
        fontFamily: 'Roboto',
        useMaterial3: true,
      );
}

class PlayerHomePage extends StatelessWidget {
  const PlayerHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 760;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 36 : 20,
                    vertical: wide ? 28 : 18,
                  ),
                  child: Column(
                    children: [
                      const _TopBar(),
                      const SizedBox(height: 28),
                      Expanded(
                        child: wide
                            ? const Row(
                                children: [
                                  Expanded(flex: 5, child: _ArtworkStage()),
                                  SizedBox(width: 32),
                                  Expanded(flex: 4, child: _PlayerPanel()),
                                ],
                              )
                            : const Column(
                                children: [
                                  Expanded(flex: 6, child: _ArtworkStage()),
                                  SizedBox(height: 20),
                                  Expanded(flex: 5, child: _PlayerPanel()),
                                ],
                              ),
                      ),
                      const SizedBox(height: 18),
                      const _Footer(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            border: Border.all(color: FalcoTheme.gold, width: 1.2),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.graphic_eq, color: FalcoTheme.gold, size: 22),
        ),
        const SizedBox(width: 13),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'FALCO PLAYER',
              style: TextStyle(
                color: FalcoTheme.gold,
                fontSize: 17,
                letterSpacing: 2.4,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'YOUR MUSIC. YOUR CONTROL.',
              style: TextStyle(
                color: FalcoTheme.muted,
                fontSize: 9,
                letterSpacing: 2.0,
              ),
            ),
          ],
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Settings',
          onPressed: () {},
          icon: const Icon(Icons.settings_outlined, color: FalcoTheme.gold),
        ),
      ],
    );
  }
}

class _ArtworkStage extends StatelessWidget {
  const _ArtworkStage();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0D0C0A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: FalcoTheme.deepGold.withValues(alpha: .55)),
        gradient: const RadialGradient(
          center: Alignment(0, -.25),
          radius: 1.05,
          colors: [Color(0xFF292014), Color(0xFF100E0B), Color(0xFF080808)],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 18,
            child: Text(
              'THE ROYAL SOUND',
              style: TextStyle(
                color: FalcoTheme.gold.withValues(alpha: .72),
                letterSpacing: 4,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 142,
                height: 142,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: FalcoTheme.gold.withValues(alpha: .65),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: FalcoTheme.gold.withValues(alpha: .10),
                      blurRadius: 38,
                      spreadRadius: 8,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.workspace_premium_outlined,
                  color: FalcoTheme.gold,
                  size: 76,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'FALCO',
                style: TextStyle(
                  color: Color(0xFFE7C77F),
                  fontSize: 30,
                  letterSpacing: 9,
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'PLAYER',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  letterSpacing: 7,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Original artwork will be placed here',
                style: TextStyle(color: FalcoTheme.muted, fontSize: 10),
              ),
            ],
          ),
          Positioned(
            bottom: 18,
            child: Row(
              children: [
                _ornament(),
                const SizedBox(width: 12),
                const Text('EST. 2026',
                    style: TextStyle(
                        color: FalcoTheme.muted,
                        fontSize: 9,
                        letterSpacing: 2)),
                const SizedBox(width: 12),
                _ornament(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ornament() => Container(
        width: 32,
        height: 1,
        color: FalcoTheme.deepGold.withValues(alpha: .8),
      );
}

class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'NOW PLAYING',
          style: TextStyle(
            color: FalcoTheme.gold,
            fontSize: 10,
            letterSpacing: 3,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 15),
        const Text(
          'Select your music',
          style: TextStyle(
              color: Colors.white, fontSize: 25, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'Your personal library, ready when you are.',
          style: TextStyle(color: FalcoTheme.muted, fontSize: 12),
        ),
        const SizedBox(height: 28),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: const LinearProgressIndicator(
            value: 0,
            minHeight: 3,
            backgroundColor: Color(0xFF34302A),
            valueColor: AlwaysStoppedAnimation(FalcoTheme.gold),
          ),
        ),
        const SizedBox(height: 10),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('0:00',
                style: TextStyle(color: FalcoTheme.muted, fontSize: 10)),
            Text('0:00',
                style: TextStyle(color: FalcoTheme.muted, fontSize: 10)),
          ],
        ),
        const SizedBox(height: 24),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shuffle, color: FalcoTheme.muted, size: 20),
            SizedBox(width: 25),
            Icon(Icons.skip_previous_rounded,
                color: Colors.white, size: 34),
            SizedBox(width: 22),
            _PlayButton(),
            SizedBox(width: 22),
            Icon(Icons.skip_next_rounded, color: Colors.white, size: 34),
            SizedBox(width: 25),
            Icon(Icons.repeat, color: FalcoTheme.muted, size: 20),
          ],
        ),
        const SizedBox(height: 28),
        OutlinedButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.library_music_outlined, size: 18),
          label: const Text('CHOOSE MUSIC'),
          style: OutlinedButton.styleFrom(
            foregroundColor: FalcoTheme.gold,
            side: const BorderSide(color: FalcoTheme.deepGold),
            padding: const EdgeInsets.symmetric(vertical: 16),
            textStyle: const TextStyle(
                fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w700),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 22),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.volume_down_rounded,
                color: FalcoTheme.muted, size: 19),
            SizedBox(width: 10),
            Expanded(
              child: Slider(
                value: .65,
                onChanged: null,
                activeColor: FalcoTheme.gold,
                inactiveColor: Color(0xFF39342B),
              ),
            ),
            SizedBox(width: 10),
            Icon(Icons.volume_up_rounded, color: FalcoTheme.muted, size: 19),
          ],
        ),
      ],
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 62,
      height: 62,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFFE5C477), Color(0xFF9C742E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Icon(Icons.play_arrow_rounded,
          color: Color(0xFF100D08), size: 38),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'FALCO PLAYER  •  IMPLEMENTED BY FALCO-CENTER',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Color(0xFF69645B),
        fontSize: 9,
        letterSpacing: 1.6,
      ),
    );
  }
}
