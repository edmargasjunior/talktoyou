/**
 * @file splash_screen.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description splash de abertura alinhada ao PWA
 * @motivation Cobrir o carregamento do banco local com a mesma identidade visual do `index.html`.
 */

import 'package:flutter/material.dart';

import '../../../design_system/talk_to_you_colors.dart';

/// Splash exibida enquanto o bootstrap nativo prepara SQLite e seed.
class SplashScreen extends StatefulWidget {
  /// Cria a splash de abertura.
  const SplashScreen({
    required this.bootstrapComplete,
    required this.onFinished,
    super.key,
  });

  /// Indica que o banco local e o seed já foram preparados.
  final bool bootstrapComplete;

  /// Chamado após o fade-out, equivalente a `hideSplashScreen()` do PWA.
  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const _postBootstrapDelay = Duration(milliseconds: 1000);
  static const _fadeOutDuration = Duration(milliseconds: 500);

  late final AnimationController _backgroundController;
  late final AnimationController _fadeOutController;
  late final Animation<Color?> _backgroundColor;
  late final List<Animation<double>> _iconAnimations;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _authorOpacity;

  bool _dismissScheduled = false;

  @override
  void initState() {
    super.initState();

    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..forward();

    _fadeOutController = AnimationController(
      vsync: this,
      duration: _fadeOutDuration,
    );

    _backgroundColor = ColorTween(
      begin: TalkToYouColors.splashStart,
      end: TalkToYouColors.background,
    ).animate(
      CurvedAnimation(parent: _backgroundController, curve: Curves.easeOut),
    );

    _iconAnimations = List.generate(3, (index) {
      final start = 0.5 + (index * 0.3);
      final end = (start + 0.45).clamp(0.0, 1.0);
      return CurvedAnimation(
        parent: _backgroundController,
        curve: Interval(start, end, curve: Curves.easeOut),
      );
    });

    _logoOpacity = CurvedAnimation(
      parent: _backgroundController,
      curve: const Interval(0.5, 1.0, curve: Curves.easeIn),
    );

    _authorOpacity = CurvedAnimation(
      parent: _backgroundController,
      curve: const Interval(0.66, 1.0, curve: Curves.easeIn),
    );
  }

  @override
  void didUpdateWidget(covariant SplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bootstrapComplete && !_dismissScheduled) {
      _scheduleDismiss();
    }
  }

  Future<void> _scheduleDismiss() async {
    _dismissScheduled = true;
    await Future<void>.delayed(_postBootstrapDelay);
    if (!mounted) {
      return;
    }
    await _fadeOutController.forward();
    if (!mounted) {
      return;
    }
    widget.onFinished();
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _fadeOutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _backgroundController,
        _fadeOutController,
      ]),
      builder: (context, child) {
        final fadeOut = 1 - _fadeOutController.value;

        return Scaffold(
          backgroundColor: _backgroundColor.value,
          body: SafeArea(
            child: Opacity(
              opacity: fadeOut,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/brand/icon-192.png',
                        width: 96,
                        height: 96,
                        semanticLabel: 'TalkToYou',
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.record_voice_over_rounded,
                          size: 72,
                          color: TalkToYouColors.primary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _AnimatedEmoji(
                            emoji: '🍎',
                            animation: _iconAnimations[0],
                          ),
                          _AnimatedEmoji(
                            emoji: '🙋‍♂️',
                            animation: _iconAnimations[1],
                          ),
                          _AnimatedEmoji(
                            emoji: '😊',
                            animation: _iconAnimations[2],
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      FadeTransition(
                        opacity: _logoOpacity,
                        child: Text(
                          'TalkToYou',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineLarge
                              ?.copyWith(
                                color: TalkToYouColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FadeTransition(
                        opacity: _authorOpacity,
                        child: Text(
                          'por Edmar Junior',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: const Color(0xFF888888)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AnimatedEmoji extends StatelessWidget {
  const _AnimatedEmoji({required this.emoji, required this.animation});

  final String emoji;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Opacity(
          opacity: animation.value,
          child: Transform.translate(
            offset: Offset(0, 50 * (1 - animation.value)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(emoji, style: const TextStyle(fontSize: 48)),
            ),
          ),
        );
      },
    );
  }
}
