import 'package:flutter/material.dart';
import 'dart:math' as math;

void main() {
  runApp(const ScientificCalculatorApp());
}

class ScientificCalculatorApp extends StatelessWidget {
  const ScientificCalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Scientific Calculator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
      ),
      home: const CalculatorScreen(),
    );
  }
}

// ─── Expression Evaluator ────────────────────────────────────────────────────

class ExpressionEvaluator {
  String _expression = '';
  int _pos = 0;
  bool _isDegree = true;

  double evaluate(String expression, {bool isDegree = true}) {
    _isDegree = isDegree;
    // Preprocess: replace display symbols
    _expression = expression
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('π', '${math.pi}')
        .replaceAll('e', '${math.e}')
        .replaceAll('%', '/100')
        .replaceAll('^', '**');

    // Handle implicit multiplication: 2(3) → 2*(3), )(3) → )*(3)
    _expression = _addImplicitMultiplication(_expression);
    _pos = 0;
    final result = _parseExpression();
    if (_pos != _expression.length) {
      throw Exception('Unexpected character at position $_pos');
    }
    return result;
  }

  String _addImplicitMultiplication(String expr) {
    final result = StringBuffer();
    for (int i = 0; i < expr.length; i++) {
      result.write(expr[i]);
      if (i + 1 < expr.length) {
        final curr = expr[i];
        final next = expr[i + 1];
        final currIsNumOrCloseParen =
            (curr.codeUnitAt(0) >= '0'.codeUnitAt(0) && curr.codeUnitAt(0) <= '9'.codeUnitAt(0));
        final nextIsOpenParenOrLetter =
            next == '(' || ((next.codeUnitAt(0) >= 'a'.codeUnitAt(0) && next.codeUnitAt(0) <= 'z'.codeUnitAt(0)));
        if (currIsNumOrCloseParen && nextIsOpenParenOrLetter) {
          result.write('*');
        }
      }
    }
    return result.toString();
  }

  double _parseExpression() {
    return _parseAddSub();
  }

  double _parseAddSub() {
    double left = _parseMulDiv();
    while (_pos < _expression.length) {
      final op = _expression[_pos];
      if (op == '+' || op == '-') {
        _pos++;
        final right = _parseMulDiv();
        left = op == '+' ? left + right : left - right;
      } else {
        break;
      }
    }
    return left;
  }

  double _parseMulDiv() {
    double left = _parsePower();
    while (_pos < _expression.length) {
      final op = _expression[_pos];
      if (op == '*' && _pos + 1 < _expression.length && _expression[_pos + 1] == '*') {
        _pos += 2;
        final right = _parsePower();
        left = math.pow(left, right).toDouble();
      } else if (op == '*') {
        _pos++;
        left *= _parsePower();
      } else if (op == '/') {
        _pos++;
        final divisor = _parsePower();
        if (divisor == 0) throw Exception('Division by zero');
        left /= divisor;
      } else {
        break;
      }
    }
    return left;
  }

  double _parsePower() {
    double base = _parseUnary();
    if (_pos < _expression.length && _expression[_pos] == '^') {
      _pos++;
      final exp = _parseUnary();
      return math.pow(base, exp).toDouble();
    }
    return base;
  }

  double _parseUnary() {
    if (_pos < _expression.length && _expression[_pos] == '-') {
      _pos++;
      return -_parsePrimary();
    }
    if (_pos < _expression.length && _expression[_pos] == '+') {
      _pos++;
    }
    return _parsePrimary();
  }

  double _parsePrimary() {
    // Number
    if (_pos < _expression.length &&
        (_expression[_pos].contains(RegExp(r'[0-9.]')))) {
      return _parseNumber();
    }

    // Parentheses
    if (_pos < _expression.length && _expression[_pos] == '(') {
      _pos++;
      final val = _parseExpression();
      if (_pos < _expression.length && _expression[_pos] == ')') _pos++;
      return val;
    }

    // Functions
    final funcs = [
      'sinh', 'cosh', 'tanh',
      'asin', 'acos', 'atan',
      'sin', 'cos', 'tan',
      'sqrt', 'cbrt', 'log', 'ln', 'abs', 'ceil', 'floor', 'exp',
    ];

    for (final fn in funcs) {
      if (_expression.startsWith(fn, _pos)) {
        _pos += fn.length;
        if (_pos < _expression.length && _expression[_pos] == '(') {
          _pos++;
          final arg = _parseExpression();
          if (_pos < _expression.length && _expression[_pos] == ')') _pos++;
          return _applyFunction(fn, arg);
        }
      }
    }

    throw Exception('Unexpected token at position $_pos');
  }

  double _parseNumber() {
    final start = _pos;
    while (_pos < _expression.length &&
        (_expression[_pos].contains(RegExp(r'[0-9.]')))) {
      _pos++;
    }
    return double.parse(_expression.substring(start, _pos));
  }

  double _applyFunction(String fn, double arg) {
    final rad = _isDegree ? arg * math.pi / 180 : arg;
    switch (fn) {
      case 'sin':  return math.sin(rad);
      case 'cos':  return math.cos(rad);
      case 'tan':
        if (_isDegree && (arg % 180 == 90)) throw Exception('Undefined');
        return math.tan(rad);
      case 'asin': return _isDegree ? math.asin(arg) * 180 / math.pi : math.asin(arg);
      case 'acos': return _isDegree ? math.acos(arg) * 180 / math.pi : math.acos(arg);
      case 'atan': return _isDegree ? math.atan(arg) * 180 / math.pi : math.atan(arg);
      case 'sinh': return (math.exp(arg) - math.exp(-arg)) / 2;
      case 'cosh': return (math.exp(arg) + math.exp(-arg)) / 2;
      case 'tanh':
        final e2 = math.exp(2 * arg);
        return (e2 - 1) / (e2 + 1);
      case 'sqrt': if (arg < 0) throw Exception('√ of negative'); return math.sqrt(arg);
      case 'cbrt': return arg < 0 ? -math.pow(-arg, 1/3).toDouble() : math.pow(arg, 1/3).toDouble();
      case 'log':  if (arg <= 0) throw Exception('log of non-positive'); return math.log(arg) / math.ln10;
      case 'ln':   if (arg <= 0) throw Exception('ln of non-positive'); return math.log(arg);
      case 'exp':  return math.exp(arg);
      case 'abs':  return arg.abs();
      case 'ceil': return arg.ceilToDouble();
      case 'floor':return arg.floorToDouble();
      default: throw Exception('Unknown function: $fn');
    }
  }
}

// ─── Calculator Screen ────────────────────────────────────────────────────────

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  // Display
  String _input = '';         // raw expression the user builds
  String _display = '';       // formatted for display (with = result appended)
  String _history = '';       // e.g. "34+33=67"
  bool _justEvaluated = false;
  bool _isDegree = true;
  bool _isShift = false;      // for 2nd functions
  bool _showSci = true;       // toggle sci panel

  final ExpressionEvaluator _evaluator = ExpressionEvaluator();

  // ── Input handling ──────────────────────────────────────────────────────────

  void _onButton(String label) {
    setState(() {
      if (_justEvaluated) {
        // After '=' only operators continue the chain, otherwise reset
        final isOp = '+-×÷^'.contains(label) || label == '%';
        if (!isOp) {
          _input = '';
          _history = '';
        }
        _justEvaluated = false;
      }

      switch (label) {
        case 'C':
          _input = '';
          _display = '';
          _history = '';
          break;
        case '⌫':
          if (_input.isNotEmpty) _input = _input.substring(0, _input.length - 1);
          break;
        case '=':
          _calculate();
          return;
        case 'π':
          _input += 'π';
          break;
        case 'e':
          _input += 'e';
          break;
        case '( )':
          _input += _smartParen();
          break;
        case 'x²':
          _input += '^2';
          break;
        case 'x³':
          _input += '^3';
          break;
        case 'xʸ':
          _input += '^';
          break;
        case '√':
          _input += 'sqrt(';
          break;
        case '∛':
          _input += 'cbrt(';
          break;
        case '1/x':
          _input = '1/($_input)';
          break;
        case 'n!':
          _applyFactorial();
          return;
        case 'log':
          _input += 'log(';
          break;
        case 'ln':
          _input += 'ln(';
          break;
        case 'exp':
          _input += 'exp(';
          break;
        case 'sin':
          _input += _isShift ? 'asin(' : 'sin(';
          break;
        case 'cos':
          _input += _isShift ? 'acos(' : 'cos(';
          break;
        case 'tan':
          _input += _isShift ? 'atan(' : 'tan(';
          break;
        case 'sinh':
          _input += 'sinh(';
          break;
        case 'cosh':
          _input += 'cosh(';
          break;
        case 'tanh':
          _input += 'tanh(';
          break;
        case 'abs':
          _input += 'abs(';
          break;
        case '%':
          _input += '%';
          break;
        case '+/-':
          _toggleSign();
          return;
        case 'DEG':
        case 'RAD':
          _isDegree = !_isDegree;
          break;
        case '2nd':
          _isShift = !_isShift;
          return;
        case 'SCI':
          _showSci = !_showSci;
          return;
        default:
          _input += label;
      }
      _display = _input;
    });
  }

  String _smartParen() {
    int open = '('.allMatches(_input).length;
    int close = ')'.allMatches(_input).length;
    if (_input.isEmpty || '+-×÷^('.contains(_input[_input.length - 1])) {
      return '(';
    }
    return open > close ? ')' : '(';
  }

  void _toggleSign() {
    if (_input.isEmpty) return;
    if (_input.startsWith('-')) {
      _input = _input.substring(1);
    } else {
      _input = '-$_input';
    }
    _display = _input;
  }

  void _applyFactorial() {
    try {
      final val = _evaluator.evaluate(_input, isDegree: _isDegree);
      final n = val.toInt();
      if (n < 0 || n != val) throw Exception('Invalid input for factorial');
      if (n > 20) throw Exception('Too large');
      int result = 1;
      for (int i = 2; i <= n; i++) {
        result *= i;
      }
      _history = '$_input! = $result';
      _input = result.toString();
      _display = _history;
      _justEvaluated = true;
    } catch (e) {
      _display = 'Error';
      _input = '';
    }
  }

  void _calculate() {
    if (_input.isEmpty) return;
    try {
      final result = _evaluator.evaluate(_input, isDegree: _isDegree);

      // Format result
      String resultStr;
      if (result.isInfinite) {
        resultStr = result > 0 ? '∞' : '-∞';
      } else if (result.isNaN) {
        resultStr = 'Undefined';
      } else if (result == result.truncateToDouble() && result.abs() < 1e15) {
        resultStr = result.toInt().toString();
      } else {
        // Up to 10 significant digits, strip trailing zeros
        resultStr = result.toStringAsPrecision(10);
        if (resultStr.contains('.')) {
          resultStr = resultStr.replaceAll(RegExp(r'0+$'), '');
          resultStr = resultStr.replaceAll(RegExp(r'\.$'), '');
        }
      }

      _history = '$_input=$resultStr';
      _display = _history;
      _input = resultStr;
      _justEvaluated = true;
    } catch (e) {
      _display = 'Error: ${e.toString().replaceAll('Exception: ', '')}';
      _input = '';
      _justEvaluated = false;
    }
  }

  // ── UI ──────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      body: SafeArea(
        child: Column(
          children: [
            _buildDisplay(),
            if (_showSci) _buildSciPanel(),
            _buildMainButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildDisplay() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: Color(0xFF16213E),
        border: Border(bottom: BorderSide(color: Color(0xFF0F3460), width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Mode row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _modeChip(_isDegree ? 'DEG' : 'RAD'),
              _modeChip(_isShift ? '2nd ON' : '2nd'),
            ],
          ),
          const SizedBox(height: 8),
          // Main display
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Text(
              _display.isEmpty ? '0' : _display,
              style: TextStyle(
                color: _display.startsWith('Error') ? Colors.redAccent : Colors.white,
                fontSize: _display.length > 20 ? 22 : 34,
                fontWeight: FontWeight.w300,
                letterSpacing: 1,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF0F3460),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label,
          style: const TextStyle(color: Color(0xFF4FC3F7), fontSize: 11)),
    );
  }

  // ── Scientific Panel ─────────────────────────────────────────────────────────

  Widget _buildSciPanel() {
    final sciRows = [
      [
        _sciBtn(_isShift ? 'asin' : 'sin', 'sin'),
        _sciBtn(_isShift ? 'acos' : 'cos', 'cos'),
        _sciBtn(_isShift ? 'atan' : 'tan', 'tan'),
        _sciBtn('π', 'π'),
        _sciBtn('e', 'e'),
      ],
      [
        _sciBtn('x²', 'x²'),
        _sciBtn('x³', 'x³'),
        _sciBtn('xʸ', 'xʸ'),
        _sciBtn('√', '√'),
        _sciBtn('∛', '∛'),
      ],
      [
        _sciBtn('log', 'log'),
        _sciBtn('ln', 'ln'),
        _sciBtn('exp', 'exp'),
        _sciBtn('n!', 'n!'),
        _sciBtn('abs', 'abs'),
      ],
      [
        _sciBtn('sinh', 'sinh'),
        _sciBtn('cosh', 'cosh'),
        _sciBtn('tanh', 'tanh'),
        _sciBtn('1/x', '1/x'),
        _sciBtn('( )', '( )'),
      ],
    ];

    return Container(
      color: const Color(0xFF0F3460).withOpacity(0.5),
      child: Column(
        children: sciRows.map((row) {
          return Row(
            children: row.map((btn) => Expanded(child: btn)).toList(),
          );
        }).toList(),
      ),
    );
  }

  Widget _sciBtn(String display, String value) {
    return GestureDetector(
      onTap: () => _onButton(value),
      child: Container(
        height: 44,
        margin: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A3E),
          borderRadius: BorderRadius.circular(6),
        ),
        alignment: Alignment.center,
        child: Text(
          display,
          style: const TextStyle(
            color: Color(0xFF4FC3F7),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // ── Main Button Grid ─────────────────────────────────────────────────────────

  Widget _buildMainButtons() {
    final rows = [
      [
        _btn('SCI', color: const Color(0xFF533483)),
        _btn('2nd', color: _isShift ? Colors.orange : const Color(0xFF533483)),
        _btn(_isDegree ? 'DEG' : 'RAD', color: const Color(0xFF533483)),
        _btn('%', color: const Color(0xFF533483)),
        _btn('⌫', color: const Color(0xFF533483)),
      ],
      [
        _btn('7'),
        _btn('8'),
        _btn('9'),
        _btn('÷', color: const Color(0xFF1985A1)),
        _btn('C', color: const Color(0xFFE94560)),
      ],
      [
        _btn('4'),
        _btn('5'),
        _btn('6'),
        _btn('×', color: const Color(0xFF1985A1)),
        _btn('+/-', color: const Color(0xFF533483)),
      ],
      [
        _btn('1'),
        _btn('2'),
        _btn('3'),
        _btn('-', color: const Color(0xFF1985A1)),
        _btn('( )', color: const Color(0xFF533483)),
      ],
      [
        _btn('0', flex: 2),
        _btn('.'),
        _btn('+', color: const Color(0xFF1985A1)),
        _btn('=', color: const Color(0xFFE94560)),
      ],
    ];

    return Expanded(
      child: Column(
        
        children: rows.map((row) {
          return Expanded(
            child: Row(
              children: row.map((btn) {
                final flex = (btn).flex;
                return Expanded(
                  flex: flex,
                  child: _buildButtonWidget(btn),
                );
              }).toList(),
            ),
          );
        }).toList(),
      ),
    );
  }

  _BtnConfig _btn(String label,
      {Color? color, int flex = 1}) {
    return _BtnConfig(label: label, color: color, flex: flex);
  }

  Widget _buildButtonWidget(_BtnConfig cfg) {
    final bgColor = cfg.color ?? const Color(0xFF222244);
    return GestureDetector(
      onTap: () => _onButton(cfg.label),
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: bgColor.withOpacity(0.4),
              blurRadius: 6,
              offset: const Offset(0, 3),
            )
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          cfg.label,
          style: TextStyle(
            color: Colors.white,
            fontSize: cfg.label.length > 3 ? 14 : 22,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ── Helper ──────────────────────────────────────────────────────────────────

class _BtnConfig {
  final String label;
  final Color? color;
  final int flex;
  const _BtnConfig({required this.label, this.color, this.flex = 1});
}
