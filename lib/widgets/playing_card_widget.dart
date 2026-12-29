import 'package:flutter/material.dart';
import '../models/game_models.dart';

class PlayingCardWidget extends StatelessWidget {
  final CardItem card;
  final bool isUsed;
  final bool disabled;
  final VoidCallback onTap;

  const PlayingCardWidget({
    super.key,
    required this.card,
    required this.isUsed,
    required this.disabled,
    required this.onTap,
  });

  (Color, Color, Color) get _colors {
    switch (card.theme) {
      case CardThemeType.shonen:
        return (const Color(0xFFF59E0B), const Color(0xFF7C2D12), const Color(0xFFFDE68A));
      case CardThemeType.scifi:
        return (const Color(0xFF22D3EE), const Color(0xFF164E63), const Color(0xFFA5F3FC));
      case CardThemeType.fantasy:
        return (const Color(0xFFA78BFA), const Color(0xFF4C1D95), const Color(0xFFDDD6FE));
      case CardThemeType.cyber:
        return (const Color(0xFF34D399), const Color(0xFF064E3B), const Color(0xFFA7F3D0));
      case CardThemeType.mystery:
        return (const Color(0xFFFB7185), const Color(0xFF881337), const Color(0xFFFECDD3));
    }
  }

  @override
  Widget build(BuildContext context) {
    final (border, bg, accent) = _colors;
    final effective = isUsed ? 0.35 : 1.0;

    return Opacity(
      opacity: effective,
      child: GestureDetector(
        onTap: (isUsed || disabled) ? null : onTap,
        child: Container(
          width: 100,
          height: 150,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: isUsed ? const Color(0xFF475569) : border, width: 1.8),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isUsed
                  ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                  : [bg.withOpacity(0.9), const Color(0xFF0F172A), bg.withOpacity(0.7)],
            ),
            boxShadow: isUsed
                ? []
                : [BoxShadow(color: border.withOpacity(0.2), blurRadius: 12, offset: const Offset(0, 6))],
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${card.value}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: accent.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: accent.withOpacity(0.3)),
                          ),
                          child: Text(
                            card.seriesHint,
                            style: TextStyle(color: accent, fontSize: 7, fontWeight: FontWeight.w800),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Center(
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.06),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      alignment: Alignment.center,
                      child: Text(card.emoji, style: const TextStyle(fontSize: 30)),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: Text(
                      card.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (isUsed)
                Center(
                  child: Transform.rotate(
                    angle: -0.2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xE6111827),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF64748B)),
                      ),
                      child: const Text('IN CAMPO', style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 9, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
