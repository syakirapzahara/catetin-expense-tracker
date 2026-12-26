import "package:flutter/foundation.dart";
import "package:flutter/material.dart";

import "../theme/catetin_theme.dart";

/// Renders the app inside a realistic iPhone 15/16 Pro hardware chassis when
/// viewed on a wide desktop browser (>= 525px), scaling proportionally via
/// [FittedBox] so the true 9:19.5 iPhone aspect ratio (393 x 852) is preserved
/// on every laptop/monitor height.
///
/// On real phones (width <= 520px or native Android/iOS), the frame disappears
/// completely for a pure full-bleed native experience.
class MobileDemoFrame extends StatelessWidget {
  final Widget child;

  const MobileDemoFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 520) {
          return child;
        }

        final c = context.colors;
        final isDark = context.isDark;

        // Logical iPhone 15 Pro screen dimensions (true 9:19.5 portrait ratio)
        const double screenW = 393.0;
        const double screenH = 852.0;
        const double bezelPad = 11.0;
        const double rimWidth = 3.0;
        const double buttonProtrusion = 3.5;

        const double bodyW = screenW + (bezelPad + rimWidth) * 2;
        const double bodyH = screenH + (bezelPad + rimWidth) * 2;
        const double totalW = bodyW + buttonProtrusion * 2;
        const double totalH = bodyH;

        const double outerRadius = 56.0;
        const double screenRadius = 45.0;
        const double statusBarHeight = 50.0;

        return Material(
          color: Colors.transparent,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.0, -0.2),
                radius: 0.95,
                colors: isDark
                    ? const [Color(0xFF1F3025), Color(0xFF0E1611)]
                    : const [Color(0xFFF3F6EC), Color(0xFFDFE6D6)],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: totalW,
                    height: totalH,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // ── Left hardware buttons (Action + Vol Up + Vol Down)
                        const Positioned(
                          left: 0,
                          top: 142,
                          child: _SideButton(height: 30, isLeft: true),
                        ),
                        const Positioned(
                          left: 0,
                          top: 196,
                          child: _SideButton(height: 58, isLeft: true),
                        ),
                        const Positioned(
                          left: 0,
                          top: 268,
                          child: _SideButton(height: 58, isLeft: true),
                        ),

                        // ── Right hardware button (Power / Side button)
                        const Positioned(
                          right: 0,
                          top: 214,
                          child: _SideButton(height: 86, isLeft: false),
                        ),

                        // ── Titanium metallic outer frame + black glass bezel
                        Positioned(
                          left: buttonProtrusion,
                          top: 0,
                          width: bodyW,
                          height: bodyH,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(outerRadius),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF474C54),
                                  Color(0xFF282C32),
                                  Color(0xFF3C4148),
                                  Color(0xFF1E2126),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.65 : 0.28,
                                  ),
                                  blurRadius: 64,
                                  offset: const Offset(0, 28),
                                  spreadRadius: -8,
                                ),
                                BoxShadow(
                                  color: const Color(0xFF456954).withValues(
                                    alpha: isDark ? 0.22 : 0.14,
                                  ),
                                  blurRadius: 90,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(rimWidth),
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF07080A),
                                borderRadius: BorderRadius.circular(
                                  outerRadius - rimWidth,
                                ),
                              ),
                              padding: const EdgeInsets.all(bezelPad),
                              child: ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(screenRadius),
                                child: Container(
                                  width: screenW,
                                  height: screenH,
                                  color: c.canvas,
                                  child: MediaQuery(
                                    data: MediaQuery.of(context).copyWith(
                                      size: const Size(screenW, screenH),
                                      padding: const EdgeInsets.only(
                                        top: statusBarHeight,
                                        bottom: 20,
                                      ),
                                      viewPadding: const EdgeInsets.only(
                                        top: statusBarHeight,
                                        bottom: 20,
                                      ),
                                    ),
                                    child: Stack(
                                      children: [
                                        // Full Flutter app inside the iPhone screen
                                        Positioned.fill(
                                          child: ScaffoldMessenger(child: child),
                                        ),

                                        // Authentic iOS status bar + Dynamic Island
                                        Positioned(
                                          top: 0,
                                          left: 0,
                                          right: 0,
                                          height: statusBarHeight,
                                          child: IgnorePointer(
                                            child: _IosStatusBar(
                                              inkColor: c.ink,
                                            ),
                                          ),
                                        ),

                                        // Authentic iOS Home Indicator
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: 8,
                                          child: IgnorePointer(
                                            child: Center(
                                              child: Container(
                                                width: 134,
                                                height: 5,
                                                decoration: BoxDecoration(
                                                  color: c.ink.withValues(
                                                    alpha: 0.32,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(99),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _SideButton extends StatelessWidget {
  final double height;
  final bool isLeft;

  const _SideButton({required this.height, required this.isLeft});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      height: height,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF4B5058),
            Color(0xFF2B2F36),
            Color(0xFF3E434B),
          ],
        ),
        borderRadius: isLeft
            ? const BorderRadius.horizontal(left: Radius.circular(3))
            : const BorderRadius.horizontal(right: Radius.circular(3)),
      ),
    );
  }
}

class _IosStatusBar extends StatelessWidget {
  final Color inkColor;

  const _IosStatusBar({required this.inkColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 10, 24, 0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            children: [
              Text(
                "9:41",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: inkColor,
                  letterSpacing: -0.2,
                  decoration: TextDecoration.none,
                ),
              ),
              const Spacer(),
              _SignalBars(color: inkColor),
              const SizedBox(width: 6),
              Icon(Icons.wifi_rounded, size: 15, color: inkColor),
              const SizedBox(width: 6),
              _IosBattery(color: inkColor),
            ],
          ),
          // Dynamic Island with subtle camera lens reflection
          Container(
            width: 112,
            height: 31,
            decoration: BoxDecoration(
              color: const Color(0xFF060709),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
                width: 0.8,
              ),
            ),
            child: Align(
              alignment: const Alignment(0.64, 0),
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF131926),
                  border: Border.all(
                    color: const Color(0xFF23304A),
                    width: 1.2,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF314974),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SignalBars extends StatelessWidget {
  final Color color;

  const _SignalBars({required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final h in const [4.5, 6.5, 9.0, 11.5])
          Container(
            width: 2.6,
            height: h,
            margin: const EdgeInsets.only(right: 1.6),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(1.2),
            ),
          ),
      ],
    );
  }
}

class _IosBattery extends StatelessWidget {
  final Color color;

  const _IosBattery({required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 23,
          height: 11.5,
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3.5),
            border: Border.all(
              color: color.withValues(alpha: 0.6),
              width: 1.1,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(1.6),
            ),
          ),
        ),
        const SizedBox(width: 1.5),
        Container(
          width: 1.8,
          height: 4.5,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.6),
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(1.5),
            ),
          ),
        ),
      ],
    );
  }
}
