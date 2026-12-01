import 'package:flutter/services.dart';

/// Memberi titik pemisah ribuan saat mengetik: 150000 menjadi 150.000.
/// Hanya angka yang diterima (maksimal 9 digit).
class ThousandsSeparatorFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 9) digits = digits.substring(0, 9);

    // Hilangkan angka 0 di depan
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');

    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    final text = buffer.toString();

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Mengubah teks "150.000" menjadi angka 150000 (null jika kosong/tidak valid).
int? parseRupiah(String text) {
  return int.tryParse(text.replaceAll('.', '').trim());
}