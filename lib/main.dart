import 'package:flutter/material.dart';

void main() => runApp(const FalcoPlayerApp());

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

class PlayerHomePage extends StatelessWidget {
  const PlayerHomePage({super.key});

  static const gold = Color(0xFFD7B15E);
  static const muted = Color(0xFF9B9589);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0xFF050505),
              gradient: RadialGradient(
                center: Alignment(0, -0.82),
                radius: 1.15,
                colors: [
                  Color(0xFF24190D),
                  Color(0xFF0D0B09),
                  Color(0xFF050505),
                ],
                stops: [0, .48, 1],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x18000000),
                  Color(0x44000000),
                  Color(0x99000000),
                ],
                stops: [0, .5, 1],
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
                          const _Header(),
                          SizedBox(height: compact ? 12 : 22),
                          Expanded(
                            child: Column(
                              children: [
                                Expanded(
                                  flex: compact ? 4 : 5,
                                  child: const _Artwork(),
                                ),
                                SizedBox(height: compact ? 12 : 20),
                                const _PlayerControls(),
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
}

class _Header extends StatelessWidget {
  const _Header();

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
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FALCO PLAYER',
                  style: TextStyle(
                    color: PlayerHomePage.gold,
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
            onPressed: () {},
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined, color: PlayerHomePage.gold),
          ),
        ],
      );
}

class _Artwork extends StatelessWidget {
  const _Artwork();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: PlayerHomePage.gold.withValues(alpha: .5)),
          boxShadow: [
            BoxShadow(
              color: PlayerHomePage.gold.withValues(alpha: .12),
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
            const Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: 18),
                child: Text(
                  'THE ROYAL SOUND',
                  style: TextStyle(
                    color: PlayerHomePage.gold,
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

class _PlayerControls extends StatelessWidget {
  const _PlayerControls();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'NOW PLAYING',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: PlayerHomePage.gold,
              fontSize: 10,
              letterSpacing: 3,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Select your music',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Your personal library, ready when you are.',
            textAlign: TextAlign.center,
            style: TextStyle(color: PlayerHomePage.muted, fontSize: 11),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: const LinearProgressIndicator(
              value: 0,
              minHeight: 3,
              backgroundColor: Color(0xFF39342B),
              valueColor: AlwaysStoppedAnimation(PlayerHomePage.gold),
            ),
          ),
          const SizedBox(height: 7),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('0:00', style: TextStyle(color: PlayerHomePage.muted, fontSize: 10)),
              Text('0:00', style: TextStyle(color: PlayerHomePage.muted, fontSize: 10)),
            ],
          ),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shuffle_rounded, color: PlayerHomePage.muted, size: 19),
              SizedBox(width: 24),
              Icon(Icons.skip_previous_rounded, color: Colors.white, size: 31),
              SizedBox(width: 20),
              _PlayButton(),
              SizedBox(width: 20),
              Icon(Icons.skip_next_rounded, color: Colors.white, size: 31),
              SizedBox(width: 24),
              Icon(Icons.repeat_rounded, color: PlayerHomePage.muted, size: 19),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.library_music_outlined, size: 18),
            label: const Text('CHOOSE MUSIC'),
            style: OutlinedButton.styleFrom(
              foregroundColor: PlayerHomePage.gold,
              side: const BorderSide(color: Color(0xFF9B7535)),
              padding: const EdgeInsets.symmetric(vertical: 13),
              textStyle: const TextStyle(
                fontSize: 10,
                letterSpacing: 2,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      );
}

class _PlayButton extends StatelessWidget {
  const _PlayButton();

  @override
  Widget build(BuildContext context) => Container(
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
        child: const Icon(
          Icons.play_arrow_rounded,
          color: Color(0xFF100D08),
          size: 36,
        ),
      );
}
