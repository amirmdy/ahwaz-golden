import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0xFF1A1000),
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const AhwazGoldApp());
}

// =================== تبدیل اعداد فارسی ===================
class PersianHelper {
  static const _persian = ['۰','۱','۲','۳','۴','۵','۶','۷','۸','۹'];

  // لاتین → فارسی
  static String toPersian(String s) =>
      s.replaceAllMapped(RegExp(r'\d'), (m) => _persian[int.parse(m.group(0)!)]);

  // فارسی/عربی → لاتین
  static String toLatinDigits(String s) => s
      .replaceAllMapped(RegExp(r'[\u06F0-\u06F9]'), (m) => (m.group(0)!.codeUnitAt(0) - 0x06F0).toString())
      .replaceAllMapped(RegExp(r'[\u0660-\u0669]'), (m) => (m.group(0)!.codeUnitAt(0) - 0x0660).toString());

  // فرمت خروجی با جداکننده هزارگان فارسی
  static String format(double num) {
    final rounded = num.round();
    final raw = rounded.toString();
    final buffer = StringBuffer();
    final len = raw.length;
    for (int i = 0; i < len; i++) {
      if (i > 0 && (len - i) % 3 == 0) buffer.write('،');
      buffer.write(raw[i]);
    }
    return toPersian(buffer.toString());
  }

  // فرمت قیمت در فیلد ورودی (فارسی + جداکننده هزارگان)
  static String formatInputPrice(String s) {
    final latinOnly = toLatinDigits(s).replaceAll(RegExp(r'[^0-9]'), '');
    if (latinOnly.isEmpty) return '';
    final num = int.tryParse(latinOnly) ?? 0;
    final raw = num.toString();
    final buffer = StringBuffer();
    final len = raw.length;
    for (int i = 0; i < len; i++) {
      if (i > 0 && (len - i) % 3 == 0) buffer.write('،');
      buffer.write(raw[i]);
    }
    return toPersian(buffer.toString());
  }

  // فرمت درصد/وزن در فیلد ورودی (فقط فارسی، بدون جداکننده)
  static String formatInputPercent(String s) {
    final latinOnly = toLatinDigits(s).replaceAll(RegExp(r'[^0-9.]'), '');
    return toPersian(latinOnly);
  }

  // پارس مقدار ورودی
  static double parse(String s) {
    if (s.trim().isEmpty) return 0;
    final cleaned = toLatinDigits(s).replaceAll('،', '').replaceAll(',', '');
    return double.tryParse(cleaned) ?? 0;
  }
}

// =================== TextInputFormatter فارسی ===================

/// فرمتر برای فیلد قیمت: فارسی + جداکننده هزارگان
class PersianPriceFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = PersianHelper.formatInputPrice(newValue.text);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// فرمتر برای فیلدهای درصد و وزن: فقط فارسی
class PersianPercentFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = PersianHelper.formatInputPercent(newValue.text);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

// =================== مدل نتیجه محاسبه ===================
class CalcResult {
  final double metalValue;
  final double makingFeeValue;
  final double subtotal1;
  final double profitValue;
  final double taxValue;
  final double totalPrice;
  final double breakEvenPerGram;

  const CalcResult({
    required this.metalValue,
    required this.makingFeeValue,
    required this.subtotal1,
    required this.profitValue,
    required this.taxValue,
    required this.totalPrice,
    required this.breakEvenPerGram,
  });
}

CalcResult calculate({
  required double pricePerGram,
  required double weight,
  required double makingFeePercent,
  required double sellerProfitPercent,
  required double taxPercent,
}) {
  final metalValue = pricePerGram * weight;
  final makingFeeValue = (pricePerGram * (makingFeePercent / 100)) * weight;
  final subtotal1 = metalValue + makingFeeValue;
  final profitValue = subtotal1 * (sellerProfitPercent / 100);
  final taxableAmount = makingFeeValue + profitValue;
  final taxValue = taxableAmount * (taxPercent / 100);
  final totalPrice = subtotal1 + profitValue + taxValue;
  final breakEvenPerGram = weight > 0 ? totalPrice / weight : 0;

  return CalcResult(
    metalValue: metalValue,
    makingFeeValue: makingFeeValue,
    subtotal1: subtotal1,
    profitValue: profitValue,
    taxValue: taxValue,
    totalPrice: totalPrice,
    breakEvenPerGram: breakEvenPerGram,
  );
}

// =================== اپ ===================
class AhwazGoldApp extends StatelessWidget {
  const AhwazGoldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ماشین حساب طلا',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Vazirmatn',
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFFD4A017),
          surface: const Color(0xFF120D00),
        ),
        scaffoldBackgroundColor: const Color(0xFF120D00),
      ),
      home: const GoldCalculatorScreen(),
    );
  }
}

// =================== صفحه اصلی ===================
class GoldCalculatorScreen extends StatefulWidget {
  const GoldCalculatorScreen({super.key});

  @override
  State<GoldCalculatorScreen> createState() => _GoldCalculatorScreenState();
}

class _GoldCalculatorScreenState extends State<GoldCalculatorScreen>
    with SingleTickerProviderStateMixin {

  final _priceCtrl      = TextEditingController();
  final _weightCtrl     = TextEditingController();
  final _makingFeeCtrl  = TextEditingController();
  final _profitCtrl     = TextEditingController();
  final _taxCtrl        = TextEditingController();

  final _priceFocus     = FocusNode();
  final _weightFocus    = FocusNode();

  CalcResult? _result;
  bool _calculating = false;
  bool _showResult = false;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  final Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _priceCtrl.dispose();
    _weightCtrl.dispose();
    _makingFeeCtrl.dispose();
    _profitCtrl.dispose();
    _taxCtrl.dispose();
    _priceFocus.dispose();
    _weightFocus.dispose();
    super.dispose();
  }

  bool _validate() {
    _errors.clear();
    final price  = PersianHelper.parse(_priceCtrl.text);
    final weight = PersianHelper.parse(_weightCtrl.text);
    final making = PersianHelper.parse(_makingFeeCtrl.text);
    final profit = PersianHelper.parse(_profitCtrl.text);
    final tax    = PersianHelper.parse(_taxCtrl.text);

    if (price <= 0) _errors['price'] = 'قیمت معتبر وارد کنید';
    if (price > 100000000) _errors['price'] = 'قیمت بسیار بالاست';
    if (weight <= 0) _errors['weight'] = 'وزن معتبر وارد کنید';
    if (weight > 10000) _errors['weight'] = 'وزن بسیار بالاست';
    if (making < 0 || making > 100) _errors['making'] = 'بین ۰ تا ۱۰۰ درصد';
    if (profit < 0 || profit > 100) _errors['profit'] = 'بین ۰ تا ۱۰۰ درصد';
    if (tax < 0 || tax > 100) _errors['tax'] = 'بین ۰ تا ۱۰۰ درصد';

    setState(() {});
    return _errors.isEmpty;
  }

  Future<void> _onCalculate() async {
    FocusScope.of(context).unfocus();
    if (!_validate()) return;

    setState(() { _calculating = true; _showResult = false; });
    await Future.delayed(const Duration(milliseconds: 400));

    final res = calculate(
      pricePerGram: PersianHelper.parse(_priceCtrl.text),
      weight: PersianHelper.parse(_weightCtrl.text),
      makingFeePercent: PersianHelper.parse(_makingFeeCtrl.text),
      sellerProfitPercent: PersianHelper.parse(_profitCtrl.text),
      taxPercent: PersianHelper.parse(_taxCtrl.text),
    );

    setState(() {
      _result = res;
      _calculating = false;
      _showResult = true;
    });
    _animCtrl.forward(from: 0);
  }

  void _onReset() {
    _priceCtrl.clear();
    _weightCtrl.clear();
    _makingFeeCtrl.clear();
    _profitCtrl.clear();
    _taxCtrl.clear();
    _errors.clear();
    setState(() { _showResult = false; _result = null; });
    _priceFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            _buildAppBar(),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    _buildCard(),
                    const SizedBox(height: 16),
                    if (_showResult && _result != null)
                      SlideTransition(
                        position: _slideAnim,
                        child: FadeTransition(
                          opacity: _fadeAnim,
                          child: _buildResultCard(_result!),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =================== AppBar ===================
  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      pinned: true,
      backgroundColor: const Color(0xFF1A1000),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2A1800), Color(0xFF1A1000)],
            ),
          ),
          child: Stack(
            children: [
              // نقوش تزئینی
              Positioned(
                top: -20, left: -20,
                child: _buildDecorCircle(120, 0.06),
              ),
              Positioned(
                bottom: 0, right: -10,
                child: _buildDecorCircle(80, 0.04),
              ),
              // محتوا
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD4A017).withOpacity(0.15),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFD4A017).withOpacity(0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.diamond_outlined,
                            color: Color(0xFFD4A017),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'ماشین حساب طلا',
                          style: TextStyle(
                            color: Color(0xFFD4A017),
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ahwaz Golden',
                      style: TextStyle(
                        color: const Color(0xFFD4A017).withOpacity(0.5),
                        fontSize: 12,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        title: const Text(
          'ماشین حساب طلا',
          style: TextStyle(color: Color(0xFFD4A017), fontSize: 16),
        ),
        titlePadding: const EdgeInsets.only(right: 16, bottom: 14),
        collapseMode: CollapseMode.fade,
      ),
    );
  }

  Widget _buildDecorCircle(double size, double opacity) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFFD4A017).withOpacity(opacity),
          width: 1,
        ),
      ),
    );
  }

  // =================== فرم ورودی ===================
  Widget _buildCard() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1400),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD4A017).withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD4A017).withOpacity(0.05),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionTitle('اطلاعات قیمت', Icons.attach_money_rounded),
            const SizedBox(height: 14),
            _buildInput(
              controller: _priceCtrl,
              focusNode: _priceFocus,
              label: 'قیمت هر گرم طلا',
              hint: 'مثلاً: ۳،۴۵۰،۰۰۰',
              suffix: 'تومان',
              error: _errors['price'],
              isPrice: true,
            ),
            const SizedBox(height: 14),
            _buildInput(
              controller: _weightCtrl,
              focusNode: _weightFocus,
              label: 'وزن طلا',
              hint: 'مثلاً: ۵.۲۵',
              suffix: 'گرم',
              error: _errors['weight'],
              isDecimal: true,
            ),
            const SizedBox(height: 20),
            _buildSectionTitle('درصدها', Icons.percent_rounded),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _buildInput(
                    controller: _makingFeeCtrl,
                    label: 'اجرت ساخت',
                    hint: '۰',
                    suffix: '%',
                    error: _errors['making'],
                    isDecimal: true,
                    compact: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildInput(
                    controller: _profitCtrl,
                    label: 'سود فروشنده',
                    hint: '۷',
                    suffix: '%',
                    error: _errors['profit'],
                    isDecimal: true,
                    compact: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildInput(
                    controller: _taxCtrl,
                    label: 'مالیات',
                    hint: '۹',
                    suffix: '%',
                    error: _errors['tax'],
                    isDecimal: true,
                    compact: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFFD4A017).withOpacity(0.7)),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            color: const Color(0xFFD4A017).withOpacity(0.7),
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 1,
            color: const Color(0xFFD4A017).withOpacity(0.1),
          ),
        ),
      ],
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    FocusNode? focusNode,
    required String label,
    required String hint,
    String? suffix,
    String? error,
    bool isPrice = false,
    bool isDecimal = false,
    bool compact = false,
  }) {
    final hasError = error != null && error.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: hasError
                ? const Color(0xFFFF6B6B)
                : const Color(0xFFD4A017).withOpacity(0.8),
            fontSize: compact ? 11 : 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          focusNode: focusNode,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
          keyboardType: isDecimal
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.number,
          inputFormatters: isPrice
              ? [PersianPriceFormatter()]
              : [PersianPercentFormatter()],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: Colors.white.withOpacity(0.2),
              fontSize: 13,
            ),
            suffixText: suffix,
            suffixStyle: TextStyle(
              color: const Color(0xFFD4A017).withOpacity(0.6),
              fontSize: 12,
            ),
            filled: true,
            fillColor: const Color(0xFF2A1E00),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: compact ? 10 : 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: const Color(0xFFD4A017).withOpacity(0.15),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError
                    ? const Color(0xFFFF6B6B).withOpacity(0.5)
                    : const Color(0xFFD4A017).withOpacity(0.15),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError
                    ? const Color(0xFFFF6B6B)
                    : const Color(0xFFD4A017).withOpacity(0.6),
                width: 1.5,
              ),
            ),
          ),
          onChanged: (_) {
            if (hasError) {
              setState(() => _errors.remove(
                label.contains('قیمت') ? 'price' :
                label.contains('وزن') ? 'weight' :
                label.contains('اجرت') ? 'making' :
                label.contains('سود') ? 'profit' : 'tax',
              ));
            }
          },
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            error,
            style: const TextStyle(
              color: Color(0xFFFF6B6B),
              fontSize: 11,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildButtons() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: _calculating
                  ? null
                  : const LinearGradient(
                      colors: [Color(0xFFD4A017), Color(0xFFF0C040)],
                    ),
              color: _calculating ? const Color(0xFF3A2800) : null,
              boxShadow: _calculating ? [] : [
                BoxShadow(
                  color: const Color(0xFFD4A017).withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _calculating ? null : _onCalculate,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  child: Center(
                    child: _calculating
                        ? const SizedBox(
                            width: 20, height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFD4A017),
                            ),
                          )
                        : const Text(
                            'محاسبه قیمت نهایی',
                            style: TextStyle(
                              color: Color(0xFF1A1000),
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFD4A017).withOpacity(0.3),
            ),
            color: const Color(0xFF2A1E00),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _onReset,
              borderRadius: BorderRadius.circular(14),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                child: Icon(
                  Icons.refresh_rounded,
                  color: Color(0xFFD4A017),
                  size: 20,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // =================== کارت نتایج ===================
  Widget _buildResultCard(CalcResult r) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF2A1E00), Color(0xFF1A1200)],
        ),
        border: Border.all(
          color: const Color(0xFFD4A017).withOpacity(0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD4A017).withOpacity(0.1),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          // قیمت نهایی
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFD4A017).withOpacity(0.15),
                  const Color(0xFFD4A017).withOpacity(0.05),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                Text(
                  'قیمت نهایی طلا',
                  style: TextStyle(
                    color: const Color(0xFFD4A017).withOpacity(0.7),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${PersianHelper.format(r.totalPrice)} تومان',
                  style: const TextStyle(
                    color: Color(0xFFFFD700),
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4A017).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFD4A017).withOpacity(0.2),
                    ),
                  ),
                  child: Text(
                    'نقطه سربه‌سر: ${PersianHelper.format(r.breakEvenPerGram)} تومان/گرم',
                    style: TextStyle(
                      color: const Color(0xFFD4A017).withOpacity(0.8),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // جزئیات
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildDetailRow('قیمت خام طلا', r.metalValue),
                _buildDivider(),
                _buildDetailRow('مبلغ اجرت ساخت', r.makingFeeValue),
                _buildDetailRow('جمع (خام + اجرت)', r.subtotal1, isSubtotal: true),
                _buildDivider(),
                _buildDetailRow('مبلغ سود فروشنده', r.profitValue),
                _buildDetailRow('جمع بعد از سود', r.subtotal1 + r.profitValue, isSubtotal: true),
                _buildDivider(),
                _buildDetailRow('مبلغ مالیات', r.taxValue),
                _buildDivider(),
                _buildDetailRow('قیمت نهایی', r.totalPrice, isFinal: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, double value, {
    bool isSubtotal = false,
    bool isFinal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isFinal
                  ? const Color(0xFFFFD700)
                  : isSubtotal
                      ? Colors.white.withOpacity(0.9)
                      : Colors.white.withOpacity(0.55),
              fontSize: isFinal ? 14 : isSubtotal ? 13 : 12,
              fontWeight: isFinal || isSubtotal
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
          Text(
            '${PersianHelper.format(value)} تومان',
            style: TextStyle(
              color: isFinal
                  ? const Color(0xFFFFD700)
                  : isSubtotal
                      ? const Color(0xFFD4A017)
                      : Colors.white.withOpacity(0.75),
              fontSize: isFinal ? 15 : isSubtotal ? 13 : 12,
              fontWeight: isFinal || isSubtotal
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      height: 1,
      color: const Color(0xFFD4A017).withOpacity(0.08),
    );
  }
}
