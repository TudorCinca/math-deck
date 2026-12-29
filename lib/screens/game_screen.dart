import 'dart:async';
import 'package:flutter/material.dart';
import '../data/levels.dart';
import '../models/game_models.dart';
import '../services/game_logic.dart';
import '../theme/app_theme.dart';
import '../widgets/playing_card_widget.dart';

class GameScreen extends StatefulWidget {
  final bool startArcade;
  final String playerName;
  final bool isPro;
  final void Function({required bool isArcade, required int levelId, required int xpEarned, required bool campaignSolved}) onSolved;
  final VoidCallback onExit;

  const GameScreen({
    super.key,
    required this.startArcade,
    required this.playerName,
    required this.isPro,
    required this.onSolved,
    required this.onExit,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _ExprToken {
  final CardItem? card;
  final String? op;
  const _ExprToken.card(this.card) : op = null;
  const _ExprToken.op(this.op) : card = null;
  bool get isCard => card != null;
}

class _GameScreenState extends State<GameScreen> {
  bool isArcade = false;
  Difficulty difficulty = Difficulty.easy;
  int campaignIndex = 0;
  int arcadeRound = 1;
  late GameLevel level;

  final List<_ExprToken> tokens = [];
  String? feedback;
  bool feedbackSuccess = false;
  bool feedbackInfo = false;
  bool solved = false;
  bool showSolution = false;
  String? revealedSolution;
  Timer? timer;
  int? timeLeft;

  int arcadeScore = 0;
  int arcadeStreak = 0;
  int freeHintsUsed = 0;
  static const int freeHintLimit = 3;
  static const int freeCampaignLimit = 6; // livelli 1-6 nel piano Free

  @override
  void initState() {
    super.initState();
    isArcade = widget.startArcade;
    level = isArcade ? generateSolvableLevel(1000, difficulty) : campaignLevels[campaignIndex];
    _resetLevelState();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _resetLevelState() {
    timer?.cancel();
    tokens.clear();
    feedback = null;
    feedbackSuccess = false;
    feedbackInfo = false;
    solved = false;
    showSolution = false;
    revealedSolution = null;
    timeLeft = level.constraint.maxTimeSeconds;
    if (timeLeft != null) {
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        if (solved) return;
        setState(() {
          if (timeLeft == null) return;
          if (timeLeft! <= 1) {
            timeLeft = 0;
            t.cancel();
            _onTimeout();
          } else {
            timeLeft = timeLeft! - 1;
          }
        });
      });
    }
    setState(() {});
  }

  void _onTimeout() {
    final sol = level.solution ?? solveExpression(level.cards.map((c) => c.value).toList(), level.target, level.constraint);
    if (sol != null) {
      revealedSolution = formatSolution(sol);
      showSolution = true;
      feedback = 'Tempo scaduto! Soluzione possibile: ${formatSolution(sol)}';
      feedbackInfo = true;
      feedbackSuccess = false;
    } else {
      feedback = 'Tempo scaduto! Puoi riprovare il livello.';
      feedbackInfo = false;
      feedbackSuccess = false;
    }
    if (isArcade) arcadeStreak = 0;
  }

  String get expression => tokens.map((t) => t.isCard ? '${t.card!.value}' : t.op!).join(' ');

  LivePreview get preview => getLivePreview(expression);

  Set<String> get usedIds => tokens.where((t) => t.isCard).map((t) => t.card!.id).toSet();

  void _addCard(CardItem card) {
    if (solved || timeLeft == 0) return;
    if (tokens.isNotEmpty && tokens.last.isCard) {
      setState(() {
        feedback = 'Inserisci un operatore (+, -, ×, ÷) prima di giocare un’altra carta.';
        feedbackSuccess = false;
        feedbackInfo = false;
      });
      return;
    }
    setState(() {
      feedback = null;
      tokens.add(_ExprToken.card(card));
    });
  }

  void _addOp(String op) {
    if (solved || timeLeft == 0) return;
    final last = tokens.isNotEmpty ? tokens.last : null;
    if (last != null && !last.isCard && RegExp(r'[+\-*/]').hasMatch(last.op!) && RegExp(r'[+\-*/]').hasMatch(op)) {
      setState(() {
        feedback = 'Non puoi inserire due operatori di fila.';
        feedbackSuccess = false;
        feedbackInfo = false;
      });
      return;
    }
    if (last == null && RegExp(r'[+\-*/]').hasMatch(op)) {
      setState(() {
        feedback = 'Prima seleziona una carta o una parentesi.';
        feedbackSuccess = false;
        feedbackInfo = false;
      });
      return;
    }
    setState(() {
      feedback = null;
      tokens.add(_ExprToken.op(op));
    });
  }

  void _undo() {
    if (tokens.isEmpty || solved) return;
    setState(() {
      tokens.removeLast();
      feedback = null;
    });
  }

  void _clear() {
    if (solved) return;
    setState(() {
      tokens.clear();
      feedback = null;
    });
  }

  void _verify() {
    if (timeLeft == 0) {
      setState(() {
        feedback = 'Tempo scaduto! Premi Riprova oppure vai alla prossima sfida.';
        feedbackSuccess = false;
        feedbackInfo = false;
      });
      return;
    }
    final res = evaluateExpression(expression, level.cards.map((c) => c.value).toList(), level.target, level.constraint);
    setState(() {
      if (res.isValid) {
        solved = true;
        feedback = 'Esatto! Hai raggiunto ${level.target}.';
        feedbackSuccess = true;
        feedbackInfo = false;
        timer?.cancel();
        final xp = 20 + (level.constraint.maxTimeSeconds != null ? 10 : 0) + (level.constraint.mustUseAllCards ? 10 : 0) + (isArcade ? 5 : 0);
        if (isArcade) {
          arcadeStreak += 1;
          arcadeScore += 10 + (level.constraint.maxTimeSeconds != null ? 5 : 0) + (level.constraint.mustUseAllCards ? 5 : 0) + (arcadeStreak.clamp(0, 10));
        }
        widget.onSolved(isArcade: isArcade, levelId: level.id, xpEarned: xp, campaignSolved: !isArcade);
      } else {
        feedback = res.error ?? 'Riprova!';
        feedbackSuccess = false;
        feedbackInfo = false;
      }
    });
  }

  void _showSolution() {
    if (solved) return;
    if (!widget.isPro && freeHintsUsed >= freeHintLimit) {
      setState(() {
        feedback = 'Hai usato i $freeHintLimit hint gratuiti di questa sessione. Passa a Pro per soluzioni illimitate.';
        feedbackInfo = false;
        feedbackSuccess = false;
      });
      return;
    }
    final sol = level.solution ?? solveExpression(level.cards.map((c) => c.value).toList(), level.target, level.constraint);
    setState(() {
      if (sol != null) {
        if (!widget.isPro) freeHintsUsed++;
        revealedSolution = formatSolution(sol);
        showSolution = true;
        final remaining = widget.isPro ? '' : ' (hint rimasti: ${freeHintLimit - freeHintsUsed})';
        feedback = 'Una soluzione possibile: ${formatSolution(sol)}$remaining';
        feedbackInfo = true;
        feedbackSuccess = false;
      } else {
        feedback = 'Nessuna soluzione trovata con questi vincoli.';
        feedbackInfo = false;
        feedbackSuccess = false;
      }
    });
  }

  void _nextCampaign() {
    if (campaignIndex < campaignLevels.length - 1) {
      final nextIndex = campaignIndex + 1;
      if (!widget.isPro && nextIndex >= freeCampaignLimit) {
        setState(() {
          feedback = 'I livelli 7-12 fanno parte di MathDeck Pro. Attiva Pro per sbloccare tutta la campagna.';
          feedbackSuccess = false;
          feedbackInfo = true;
        });
        return;
      }
      campaignIndex = nextIndex;
      level = campaignLevels[campaignIndex];
      _resetLevelState();
    }
  }

  void _newArcade() {
    arcadeRound++;
    level = generateSolvableLevel(1000 + arcadeRound, difficulty);
    _resetLevelState();
  }

  void _skipArcade() {
    arcadeStreak = 0;
    _newArcade();
  }

  void _changeDifficulty(Difficulty d) {
    if (!widget.isPro && d != Difficulty.easy) {
      setState(() {
        feedback = 'La difficoltà ${d == Difficulty.medium ? 'Media' : 'Difficile'} è disponibile con Pro. Nel piano Free puoi usare la modalità Facile.';
        feedbackSuccess = false;
        feedbackInfo = true;
      });
      return;
    }
    difficulty = d;
    if (isArcade) {
      arcadeRound++;
      level = generateSolvableLevel(1000 + arcadeRound, difficulty);
      _resetLevelState();
    } else {
      setState(() {});
    }
  }

  void _switchMode(bool arcade) {
    setState(() {
      isArcade = arcade;
      if (isArcade) {
        if (!widget.isPro) difficulty = Difficulty.easy;
        level = generateSolvableLevel(1000 + arcadeRound, difficulty);
      } else {
        level = campaignLevels[campaignIndex];
      }
      _resetLevelState();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = preview;
    final targetHit = p.value != null && (p.value! - level.target).abs() < 0.0001;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            // top bar
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primary.withOpacity(0.25),
                  child: Text(widget.playerName.isNotEmpty ? widget.playerName[0].toUpperCase() : 'G', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.playerName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const Text('Allenamento in corso', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: widget.onExit,
                  icon: const Icon(Icons.arrow_back, size: 16),
                  label: const Text('Menu'),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: AppColors.border)),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // mode + difficulty
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _chipButton('Campagna', !isArcade, () => _switchMode(false)),
                _chipButton('Arcade Infinita', isArcade, () => _switchMode(true)),
                if (isArcade) ...[
                  const SizedBox(width: 8),
                  const Text('Difficoltà:', style: TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w600)),
                  _smallChip('Facile', difficulty == Difficulty.easy, () => _changeDifficulty(Difficulty.easy)),
                  _smallChip('Media', difficulty == Difficulty.medium, () => _changeDifficulty(Difficulty.medium)),
                  _smallChip('Difficile', difficulty == Difficulty.hard, () => _changeDifficulty(Difficulty.hard)),
                ],
              ],
            ),
            const SizedBox(height: 12),

            if (isArcade)
              Row(
                children: [
                  _statBox('Punti', '$arcadeScore', AppColors.accent),
                  const SizedBox(width: 8),
                  _statBox('Serie', '$arcadeStreak', AppColors.amber),
                  const SizedBox(width: 8),
                  _statBox('Round', '$arcadeRound', AppColors.primary),
                ],
              ),
            if (isArcade) const SizedBox(height: 12),

            // main card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface.withOpacity(0.95),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(
                            isArcade ? 'ARCADE • ROUND $arcadeRound' : 'EPISODIO ${level.id} / ${campaignLevels.length}',
                            style: const TextStyle(color: Color(0xFF818CF8), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1),
                          ),
                          const SizedBox(height: 4),
                          Text(level.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                        ]),
                      ),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        const Text('TARGET', style: TextStyle(color: AppColors.muted, fontSize: 11, fontWeight: FontWeight.w700)),
                        Text('${level.target}', style: const TextStyle(color: AppColors.accent, fontSize: 42, fontWeight: FontWeight.w900, height: 1)),
                      ]),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _constraintBox(),
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Tocca le carte per metterle in campo:', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                      Text('Usate: ${usedIds.length}/${level.cards.length}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: level.cards.map((c) => Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: PlayingCardWidget(
                          card: c,
                          isUsed: usedIds.contains(c.id),
                          disabled: solved || timeLeft == 0,
                          onTap: () => _addCard(c),
                        ),
                      )).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // operators
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final op in ['+', '-', '*', '/', '(', ')'])
                        _opButton(op),
                      const SizedBox(width: 8),
                      OutlinedButton(onPressed: _undo, child: const Text('⌫ Indietro')),
                      OutlinedButton(onPressed: _clear, style: OutlinedButton.styleFrom(foregroundColor: AppColors.red), child: const Text('Svuota')),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // expression box
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B1222),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: tokens.isEmpty
                              ? [const Text('La tua espressione apparirà qui...', style: TextStyle(color: Color(0xFF64748B)))]
                              : tokens.map((t) {
                                  if (t.isCard) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: AppColors.primary.withOpacity(0.4)),
                                      ),
                                      child: Text('${t.card!.emoji} ${t.card!.value}', style: const TextStyle(color: Color(0xFFC7D2FE), fontWeight: FontWeight.w800)),
                                    );
                                  }
                                  final sym = t.op == '*' ? '×' : t.op == '/' ? '÷' : t.op!;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: Text(sym, style: const TextStyle(color: AppColors.amber, fontSize: 20, fontWeight: FontWeight.w900)),
                                  );
                                }).toList(),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                const Text('TOTALE ATTUALE', style: TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.w800)),
                                Text(
                                  p.value != null ? '= ${formatNum(p.value!)}' : '= ?',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: targetHit ? AppColors.accent : (p.value != null ? Colors.white : const Color(0xFF475569)),
                                  ),
                                ),
                              ]),
                            ),
                            if (timeLeft == 0)
                              ElevatedButton(onPressed: _resetLevelState, style: ElevatedButton.styleFrom(backgroundColor: AppColors.amber, foregroundColor: Colors.black), child: const Text('↻ Riprova'))
                            else
                              ElevatedButton(onPressed: (solved || tokens.isEmpty) ? null : _verify, child: const Text('Verifica')),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // actions
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    OutlinedButton.icon(onPressed: solved ? null : _showSolution, icon: const Icon(Icons.lightbulb_outline, size: 16), label: const Text('Mostra soluzione')),
                    if (isArcade) OutlinedButton.icon(onPressed: _newArcade, icon: const Icon(Icons.casino_outlined, size: 16), label: const Text('Nuova sfida')),
                    if (isArcade) TextButton(onPressed: _skipArcade, child: const Text('Salta (reset serie)')),
                  ]),

                  if (feedback != null) ...[
                    const SizedBox(height: 12),
                    _feedbackBox(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _constraintBox() {
    final timeout = timeLeft == 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: timeout ? const Color(0xFF3F1212) : const Color(0xFF3A2A0A).withOpacity(0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: timeout ? const Color(0xFFEF4444) : const Color(0xFFF59E0B).withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('⚠️ REGOLA DEL LIVELLO', style: TextStyle(color: Color(0xFFFBBF24), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.8)),
              const SizedBox(height: 4),
              Text(level.constraint.description, style: const TextStyle(color: Color(0xFFFEF3C7), fontSize: 14)),
            ]),
          ),
          if (timeLeft != null) ...[
            const SizedBox(width: 12),
            Column(children: [
              const Text('TEMPO', style: TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w700)),
              Text('${timeLeft}s', style: TextStyle(color: (timeLeft! <= 10) ? AppColors.red : AppColors.amber, fontSize: 28, fontWeight: FontWeight.w900)),
            ]),
          ]
        ],
      ),
    );
  }

  Widget _feedbackBox() {
    final Color bg;
    final Color border;
    final Color text;
    if (feedbackSuccess) {
      bg = const Color(0xFF052E1F);
      border = const Color(0xFF34D399);
      text = const Color(0xFFD1FAE5);
    } else if (feedbackInfo) {
      bg = const Color(0xFF082033);
      border = const Color(0xFF38BDF8);
      text = const Color(0xFFE0F2FE);
    } else {
      bg = const Color(0xFF3B1111);
      border = const Color(0xFFF87171);
      text = const Color(0xFFFEE2E2);
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), border: Border.all(color: border.withOpacity(0.4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(feedback!, style: TextStyle(color: text, fontWeight: FontWeight.w700)),
        if (showSolution && revealedSolution != null && !solved)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Puoi ricostruirla per capire il ragionamento.', style: TextStyle(color: text.withOpacity(0.85), fontSize: 13)),
          ),
        if (feedbackSuccess) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
            child: Text('🎁 SEGRETO SBLOCCATO • ${level.reward.category.toUpperCase()}', style: const TextStyle(color: AppColors.accent, fontSize: 10, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 8),
          Text(level.reward.title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(level.reward.content, style: TextStyle(color: text.withOpacity(0.95), height: 1.4)),
          const SizedBox(height: 12),
          if (!isArcade && campaignIndex < campaignLevels.length - 1)
            ElevatedButton(onPressed: _nextCampaign, style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.black), child: const Text('Prossimo episodio →'))
          else if (!isArcade)
            const Text('🏆 Hai completato la campagna! Prova la modalità Arcade Infinita.', style: TextStyle(color: AppColors.amber, fontWeight: FontWeight.w700))
          else
            ElevatedButton(onPressed: _newArcade, style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.black), child: const Text('Prossima sfida →')),
        ],
      ]),
    );
  }

  Widget _opButton(String op) {
    final isForbidden = level.constraint.forbidden.any((f) => f.math == op);
    final label = op == '*' ? '×' : op == '/' ? '÷' : op;
    return Opacity(
      opacity: isForbidden ? 0.35 : 1,
      child: InkWell(
        onTap: isForbidden ? null : () => _addOp(op),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(label, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, decoration: isForbidden ? TextDecoration.lineThrough : null)),
        ),
      ),
    );
  }

  Widget _chipButton(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? AppColors.primary : AppColors.border),
        ),
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.muted)),
      ),
    );
  }

  Widget _smallChip(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.amber.withOpacity(0.18) : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? AppColors.amber.withOpacity(0.5) : AppColors.border),
        ),
        child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? AppColors.amber : AppColors.muted)),
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
        child: Column(children: [
          Text(label.toUpperCase(), style: const TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w900)),
        ]),
      ),
    );
  }
}
