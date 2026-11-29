class AllowedCharacters {
  /// accepted punctuation within a phone number
  static const String punctuation = r' ()\[\]\-\.\/\\';
  static const String plus = r'\+＋';

  /// Westhen and easthern arabic numerals
  static const String digits = r'0-9０-９٠-٩۰-۹';
  static final _normalizedCharacters = <String, String>{
    '+': '+',
    '＋': '+',
    for (final alphabet in const [
      '0123456789',
      '０１２３４５６７８９',
      '٠١٢٣٤٥٦٧٨٩',
      '۰۱۲۳۴۵۶۷۸۹'
    ])
      for (var index = 0; index < alphabet.length; index++)
        alphabet[index]: index.toString(),
  };

  static bool isDialCharacter(String character) =>
      _normalizedCharacters.containsKey(character);

  static String normalize(String input) => input
      .split('')
      .map((character) => _normalizedCharacters[character] ?? '')
      .join();
}
