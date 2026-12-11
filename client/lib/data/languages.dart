class Language {
  const Language(this.code, this.name);

  final String code;
  final String name;
}

const List<Language> kLanguages = [
  Language('afr', 'Afrikaans'),
  Language('eng', 'English'),
  Language('nbl', 'isiNdebele'),
  Language('nso', 'Sepedi'),
  Language('sot', 'Sesotho'),
  Language('ssw', 'siSwati'),
  Language('tsn', 'Setswana'),
  Language('tso', 'Xitsonga'),
  Language('ven', 'Tshivenda'),
  Language('xho', 'isiXhosa'),
  Language('zul', 'isiZulu'),
];

String languageName(String code) {
  for (final language in kLanguages) {
    if (language.code == code) return language.name;
  }
  return code;
}
