String formatNumberFrench(double number) {
  // Format with 0 decimal places (no decimals)
  String formattedNumber = number.toStringAsFixed(0);

  // Add thousand separators to integer part
  final result = StringBuffer();
  for (int i = 0; i < formattedNumber.length; i++) {
    // Add space every 3 digits from the right
    if (i > 0 && (formattedNumber.length - i) % 3 == 0) {
      result.write(' ');
    }
    result.write(formattedNumber[i]);
  }

  return result.toString();
}
