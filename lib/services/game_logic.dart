import 'dart:math';
import '../models/game_models.dart';
import '../data/levels.dart';

class EvalResult {
  final bool isValid;
  final double? result;
  final String? error;
  const EvalResult({required this.isValid, this.result, this.error});
}

class LivePreview {
  final double? value;
  final bool isComplete;
  const LivePreview({this.value, required this.isComplete});
}

double? _safeEval(String expr) {
  try {
    final parser = _Parser(expr.replaceAll('×', '*').replaceAll('÷', '/'));
    final v = parser.parse();
    if (v == null || v.isInfinite || v.isNaN) return null;
    return v;
  } catch (_) {
    return null;
  }
}

class _Parser {
  final String s;
  int i = 0;
  _Parser(this.s);

  double? parse() {
    final v = _expr();
    _ws();
    if (i != s.length) return null;
    return v;
  }

  void _ws() {
    while (i < s.length && s[i] == ' ') i++;
  }

  double? _expr() {
    var left = _term();
    if (left == null) return null;
    while (true) {
      _ws();
      if (i >= s.length) break;
      final c = s[i];
      if (c == '+' || c == '-') {
        i++;
        final right = _term();
        if (right == null) return null;
        left = c == '+' ? left! + right : left! - right;
      } else {
        break;
      }
    }
    return left;
  }

  double? _term() {
    var left = _factor();
    if (left == null) return null;
    while (true) {
      _ws();
      if (i >= s.length) break;
      final c = s[i];
      if (c == '*' || c == '/') {
        i++;
        final right = _factor();
        if (right == null) return null;
        if (c == '/') {
          if (right == 0) return null;
          left = left! / right;
        } else {
          left = left! * right;
        }
      } else {
        break;
      }
    }
    return left;
  }

  double? _factor() {
    _ws();
    if (i >= s.length) return null;
    if (s[i] == '(') {
      i++;
      final v = _expr();
      _ws();
      if (i >= s.length || s[i] != ')') return null;
      i++;
      return v;
    }
    // unary minus
    if (s[i] == '-') {
      i++;
      final v = _factor();
      if (v == null) return null;
      return -v;
    }
    // number
    final start = i;
    while (i < s.length && (RegExp(r'[0-9.]').hasMatch(s[i]))) {
      i++;
    }
    if (start == i) return null;
    return double.tryParse(s.substring(start, i));
  }
}

String formatNum(double n) {
  final r = (n * 1000000).round() / 1000000;
  if (r == r.roundToDouble()) return r.toInt().toString();
  return r
      .toStringAsFixed(2)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}

LivePreview getLivePreview(String expression) {
  final cleaned = expression.replaceAll('×', '*').replaceAll('÷', '/').trim();
  if (cleaned.isEmpty) return const LivePreview(isComplete: false);
  if (!RegExp(r'^[0-9+\-*/().\s]+$').hasMatch(cleaned))
    return const LivePreview(isComplete: false);

  int balance = 0;
  for (int k = 0; k < cleaned.length; k++) {
    final ch = cleaned[k];
    if (ch == '(') balance++;
    if (ch == ')') balance--;
    if (balance < 0) return const LivePreview(isComplete: false);
  }
  if (balance != 0) return const LivePreview(isComplete: false);
  if (RegExp(r'[+\-*/(]$').hasMatch(cleaned))
    return const LivePreview(isComplete: false);

  final v = _safeEval(cleaned);
  if (v == null) return const LivePreview(isComplete: false);
  return LivePreview(value: (v * 1000000).round() / 1000000, isComplete: true);
}

EvalResult evaluateExpression(
  String expression,
  List<int> availableCards,
  int target,
  LevelConstraint constraint,
) {
  final cleaned = expression.replaceAll('×', '*').replaceAll('÷', '/').trim();
  if (cleaned.isEmpty || !RegExp(r'^[0-9+\-*/().\s]+$').hasMatch(cleaned)) {
    return const EvalResult(
        isValid: false, error: 'Costruisci prima una formula con le carte.');
  }

  for (final op in constraint.forbidden) {
    if (cleaned.contains(op.math)) {
      return EvalResult(
          isValid: false,
          error:
              'L\'operatore "${op.symbol}" è bloccato dal limite di questo livello.');
    }
  }

  final nums = RegExp(r'\d+(?:\.\d+)?')
      .allMatches(cleaned)
      .map((m) => double.parse(m.group(0)!))
      .toList();
  if (nums.isEmpty) {
    return const EvalResult(
        isValid: false, error: 'Devi usare almeno una carta.');
  }

  final avail = List<double>.from(availableCards.map((e) => e.toDouble()));
  for (final n in nums) {
    final idx = avail.indexWhere((x) => (x - n).abs() < 0.0001);
    if (idx == -1) {
      return EvalResult(
          isValid: false,
          error:
              'Il numero ${formatNum(n)} non è disponibile (o lo hai già usato).');
    }
    avail.removeAt(idx);
  }

  if (constraint.mustUseAllCards && avail.isNotEmpty) {
    final missing = avail.map(formatNum).join(', ');
    return EvalResult(
        isValid: false, error: 'Devi usare TUTTE le carte. Mancano: $missing.');
  }

  final value = _safeEval(cleaned);
  if (value == null || value.isNaN || value.isInfinite) {
    return const EvalResult(
        isValid: false,
        error:
            'Operazione non valida (controlla parentesi o divisioni per zero).');
  }
  final rounded = (value * 1000000).round() / 1000000;
  if ((rounded - target).abs() < 0.0001) {
    return EvalResult(isValid: true, result: rounded);
  }
  final diff = ((target - rounded).abs() * 100).round() / 100;
  final dir = rounded < target ? 'troppo basso' : 'troppo alto';
  return EvalResult(
    isValid: false,
    result: rounded,
    error:
        'Risultato: ${formatNum(rounded)} ($dir). Distanza dal target: ${formatNum(diff)}.',
  );
}

String formatSolution(String sol) =>
    sol.replaceAll('*', '×').replaceAll('/', '÷');

// ---------------- Solver ----------------
class _Node {
  final double val;
  final String expr;
  const _Node(this.val, this.expr);
}

double? _apply(double a, double b, OperatorType op) {
  switch (op) {
    case OperatorType.add:
      return a + b;
    case OperatorType.sub:
      return a - b;
    case OperatorType.mul:
      return a * b;
    case OperatorType.div:
      if (b == 0) return null;
      final v = a / b;
      if ((v - v.roundToDouble()).abs() > 0.0001) return null;
      return v;
  }
}

String _cleanExpr(String expr) {
  var s = expr.trim();
  while (true) {
    if (!(s.startsWith('(') && s.endsWith(')'))) break;
    int depth = 0;
    bool wraps = true;
    for (int i = 0; i < s.length - 1; i++) {
      if (s[i] == '(') depth++;
      if (s[i] == ')') depth--;
      if (depth == 0) {
        wraps = false;
        break;
      }
    }
    if (!wraps) break;
    s = s.substring(1, s.length - 1).trim();
  }
  return s;
}

String? solveExpression(
    List<int> numbers, int target, LevelConstraint constraint) {
  final allowed = OperatorType.values
      .where((op) => !constraint.forbidden.contains(op))
      .toList();
  final mustUseAll = constraint.mustUseAllCards;

  String? dfs(List<_Node> nodes) {
    for (final n in nodes) {
      if ((n.val - target).abs() < 0.0001) {
        if (!mustUseAll) return _cleanExpr(n.expr);
      }
    }
    if (nodes.length == 1) {
      if ((nodes[0].val - target).abs() < 0.0001)
        return _cleanExpr(nodes[0].expr);
      return null;
    }
    final n = nodes.length;
    for (int i = 0; i < n; i++) {
      for (int j = 0; j < n; j++) {
        if (i == j) continue;
        final a = nodes[i];
        final b = nodes[j];
        final rest = <_Node>[];
        for (int k = 0; k < n; k++) {
          if (k != i && k != j) rest.add(nodes[k]);
        }
        for (final op in allowed) {
          if ((op == OperatorType.add || op == OperatorType.mul) && i > j)
            continue;
          if (op == OperatorType.mul &&
              ((a.val - 1).abs() < 0.0001 || (b.val - 1).abs() < 0.0001))
            continue;
          if (op == OperatorType.sub && (a.val - b.val).abs() < 0.0001)
            continue;
          if (op == OperatorType.div &&
              (b.val == 0 || (b.val - 1).abs() < 0.0001)) continue;
          final val = _apply(a.val, b.val, op);
          if (val == null || val.isNaN || val.isInfinite) continue;
          if (val < 0) continue;
          if (val.abs() > 5000) continue;
          final expr = '(${a.expr} ${op.math} ${b.expr})';
          final res = dfs([...rest, _Node(val, expr)]);
          if (res != null) return res;
        }
      }
    }
    return null;
  }

  if (mustUseAll) {
    return dfs(numbers.map((n) => _Node(n.toDouble(), '$n')).toList());
  }

  final total = 1 << numbers.length;
  for (int size = numbers.length; size >= 1; size--) {
    for (int mask = 0; mask < total; mask++) {
      int bits = 0;
      for (int t = mask; t > 0; t >>= 1) {
        bits += t & 1;
      }
      if (bits != size) continue;
      final subset = <_Node>[];
      for (int i = 0; i < numbers.length; i++) {
        if ((mask & (1 << i)) != 0)
          subset.add(_Node(numbers[i].toDouble(), '${numbers[i]}'));
      }
      if (subset.length == 1) {
        if ((subset[0].val - target).abs() < 0.0001) return subset[0].expr;
        continue;
      }
      final res = dfs(subset);
      if (res != null) return res;
    }
  }
  return null;
}

// ---------------- Generator ----------------
enum Difficulty { easy, medium, hard }

const _cardPool = <Map<String, dynamic>>[
  {
    'title': 'Fagiolo Magico',
    'seriesHint': 'Dragon Cube',
    'emoji': '🫘',
    'theme': CardThemeType.shonen
  },
  {
    'title': 'Nuvola Speedy',
    'seriesHint': 'Dragon Cube',
    'emoji': '☁️',
    'theme': CardThemeType.shonen
  },
  {
    'title': 'Radar Cercasfere',
    'seriesHint': 'Dragon Cube',
    'emoji': '📡',
    'theme': CardThemeType.cyber
  },
  {
    'title': 'Onda Energetica',
    'seriesHint': 'Dragon Cube',
    'emoji': '☄️',
    'theme': CardThemeType.shonen
  },
  {
    'title': 'Waffle Gelati',
    'seriesHint': 'Strange Things',
    'emoji': '🧇',
    'theme': CardThemeType.mystery
  },
  {
    'title': 'Walkie-Talkie',
    'seriesHint': 'Strange Things',
    'emoji': '📻',
    'theme': CardThemeType.cyber
  },
  {
    'title': 'Dado D20',
    'seriesHint': 'Strange Things',
    'emoji': '🎲',
    'theme': CardThemeType.fantasy
  },
  {
    'title': 'Demofiore',
    'seriesHint': 'Strange Things',
    'emoji': '🌺',
    'theme': CardThemeType.mystery
  },
  {
    'title': 'Kunai Ninja',
    'seriesHint': 'Ninja Leaf',
    'emoji': '🗡️',
    'theme': CardThemeType.shonen
  },
  {
    'title': 'Palla da Acchiappo',
    'seriesHint': 'Pocket Mons',
    'emoji': '🔮',
    'theme': CardThemeType.scifi
  },
  {
    'title': 'Pozione Rossa',
    'seriesHint': 'Pixel Quest',
    'emoji': '🧪',
    'theme': CardThemeType.fantasy
  },
  {
    'title': 'Microchip',
    'seriesHint': 'Cyber City',
    'emoji': '💾',
    'theme': CardThemeType.cyber
  },
  {
    'title': 'Scudo Eroe',
    'seriesHint': 'Pixel Quest',
    'emoji': '🛡️',
    'theme': CardThemeType.fantasy
  },
  {
    'title': 'Tuta Spaziale',
    'seriesHint': 'Space Bounty',
    'emoji': '🚀',
    'theme': CardThemeType.scifi
  },
];

final _rnd = Random();

T _pick<T>(List<T> list) => list[_rnd.nextInt(list.length)];

GameLevel generateSolvableLevel(int id, Difficulty difficulty) {
  final config = switch (difficulty) {
    Difficulty.easy => (count: 4, max: 10, useAll: false, time: null),
    Difficulty.medium => (count: 4, max: 10, useAll: true, time: 60),
    Difficulty.hard => (count: 5, max: 12, useAll: true, time: 45),
  };

  List<OperatorType> forbidden = [];
  final roll = _rnd.nextDouble();
  if (difficulty == Difficulty.medium && roll < 0.3) {
    forbidden = [
      _pick([OperatorType.mul, OperatorType.sub])
    ];
  } else if (difficulty == Difficulty.hard) {
    if (roll < 0.25) {
      forbidden = [
        _pick([OperatorType.mul, OperatorType.sub])
      ];
    } else if (roll < 0.35) {
      forbidden = [OperatorType.add];
    }
  }
  final allowed =
      OperatorType.values.where((op) => !forbidden.contains(op)).toList();

  for (int attempt = 0; attempt < 300; attempt++) {
    final values =
        List<int>.generate(config.count, (_) => _rnd.nextInt(config.max) + 1);
    final built = _buildSolvable(values, allowed, config.useAll);
    if (built == null) continue;

    final constraint = LevelConstraint(
      id: 'gen-$id-$attempt',
      description: _buildDescription(forbidden, config.useAll, config.time),
      forbidden: forbidden,
      mustUseAllCards: config.useAll,
      maxTimeSeconds: config.time,
    );

    final solverCheck = solveExpression(values, built.$1, constraint);
    final solution = solverCheck != null
        ? formatSolution(solverCheck)
        : formatSolution(built.$2);
    if (solverCheck == null && config.useAll) continue;

    final pool = List<Map<String, dynamic>>.from(_cardPool)..shuffle(_rnd);
    final cards = <CardItem>[];
    for (int i = 0; i < values.length; i++) {
      final p = pool[i % pool.length];
      cards.add(CardItem(
        id: 'g$id-$i-${_rnd.nextInt(99999)}',
        value: values[i],
        title: p['title'] as String,
        seriesHint: p['seriesHint'] as String,
        emoji: p['emoji'] as String,
        theme: p['theme'] as CardThemeType,
      ));
    }

    final titles = switch (difficulty) {
      Difficulty.easy => [
          'Allenamento Ninja',
          'Missione Rookie',
          'Sfida Relax',
          'Riscaldamento Hero',
          'Palestra Mentale'
        ],
      Difficulty.medium => [
          'Arena delle Carte',
          'Portale Temporale',
          'Duello Mentale',
          'Missione Segreta',
          'Torneo di Logica'
        ],
      Difficulty.hard => [
          'Boss Finale',
          'Sfida Leggendaria',
          'Modalità Berserk',
          'Labirinto Supremo',
          'Prova del Maestro'
        ],
    };

    return GameLevel(
      id: id,
      title: _pick(titles),
      cards: cards,
      target: built.$1,
      constraint: constraint,
      reward: factsPool[_rnd.nextInt(factsPool.length)],
      solution: solution,
    );
  }

  // fallback
  return GameLevel(
    id: id,
    title: 'Missione di Riserva',
    cards: const [
      CardItem(
          id: 'fb1',
          value: 2,
          title: 'Fagiolo Magico',
          seriesHint: 'Dragon Cube',
          emoji: '🫘',
          theme: CardThemeType.shonen),
      CardItem(
          id: 'fb2',
          value: 3,
          title: 'Nuvola Speedy',
          seriesHint: 'Dragon Cube',
          emoji: '☁️',
          theme: CardThemeType.shonen),
      CardItem(
          id: 'fb3',
          value: 4,
          title: 'Radar Cercasfere',
          seriesHint: 'Dragon Cube',
          emoji: '📡',
          theme: CardThemeType.cyber),
      CardItem(
          id: 'fb4',
          value: 5,
          title: 'Onda Energetica',
          seriesHint: 'Dragon Cube',
          emoji: '☄️',
          theme: CardThemeType.shonen),
    ],
    target: 14,
    constraint: const LevelConstraint(
        id: 'fb',
        description: 'Usa le carte che vuoi. Nessun limite di tempo.',
        mustUseAllCards: false),
    reward: factsPool[0],
    solution: '2 + 3 + 4 + 5',
  );
}

(int, String)? _buildSolvable(
    List<int> values, List<OperatorType> allowed, bool mustUseAll) {
  var nodes = values.map((v) => _Node(v.toDouble(), '$v')).toList();
  if (!mustUseAll && nodes.length > 3 && _rnd.nextDouble() < 0.35) {
    nodes.shuffle(_rnd);
    nodes = nodes.sublist(0, 3);
  }
  final working = List<_Node>.from(nodes);

  for (int guard = 0; guard < 50 && working.length > 1; guard++) {
    final i = _rnd.nextInt(working.length);
    var j = _rnd.nextInt(working.length);
    if (j == i) j = (j + 1) % working.length;
    final a = working[i];
    final b = working[j];
    final candidates = List<OperatorType>.from(allowed)..shuffle(_rnd);
    bool placed = false;
    for (final op in candidates) {
      final val = _apply(a.val, b.val, op);
      if (val == null) continue;
      if ((val - val.roundToDouble()).abs() > 0.0001) continue;
      final intVal = val.round();
      if (intVal < 0 || intVal > 180) continue;
      if (op == OperatorType.mul &&
          ((a.val - 1).abs() < 0.0001 || (b.val - 1).abs() < 0.0001) &&
          _rnd.nextDouble() < 0.8) continue;
      if (op == OperatorType.sub && intVal == 0) continue;
      final expr = '(${a.expr} ${op.math} ${b.expr})';
      final rest = <_Node>[];
      for (int k = 0; k < working.length; k++) {
        if (k != i && k != j) rest.add(working[k]);
      }
      working
        ..clear()
        ..addAll(rest)
        ..add(_Node(intVal.toDouble(), expr));
      placed = true;
      break;
    }
    if (!placed) {
      final val = (a.val + b.val).round();
      if (val <= 180) {
        final expr = '(${a.expr} + ${b.expr})';
        final rest = <_Node>[];
        for (int k = 0; k < working.length; k++) {
          if (k != i && k != j) rest.add(working[k]);
        }
        working
          ..clear()
          ..addAll(rest)
          ..add(_Node(val.toDouble(), expr));
      } else {
        return null;
      }
    }
  }

  if (working.length != 1) return null;
  final target = working[0].val.round();
  if (target < 1 || target > 180) return null;
  if (mustUseAll && values.length > 1 && values.contains(target)) return null;

  var solution = _cleanExpr(working[0].expr);
  return (target, solution);
}

String _buildDescription(
    List<OperatorType> forbidden, bool mustUseAll, int? time) {
  final parts = <String>[];
  if (forbidden.isNotEmpty) {
    parts.add(
        'Operatore vietato: ${forbidden.map((o) => o.symbol).join(', ')}.');
  }
  parts.add(
      mustUseAll ? 'Usa TUTTE le carte.' : 'Puoi usare le carte che vuoi.');
  if (time != null) {
    parts.add('Tempo: $time secondi.');
  } else {
    parts.add('Nessun limite di tempo.');
  }
  return parts.join(' ');
}
