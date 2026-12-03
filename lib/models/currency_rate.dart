/// Модель курсу валют з відкритого REST API Національного банку України (НБУ).
class CurrencyRate {
  final int r030;
  final String cc;
  final String txt;
  final double rate;
  final String exchangeDate;

  const CurrencyRate({
    required this.r030,
    required this.cc,
    required this.txt,
    required this.rate,
    required this.exchangeDate,
  });

  factory CurrencyRate.fromNbuJson(Map<String, dynamic> json) {
    return CurrencyRate(
      r030: (json['r030'] as num?)?.toInt() ?? 0,
      cc: (json['cc'] as String?) ?? '',
      txt: (json['txt'] as String?) ?? '',
      rate: (json['rate'] as num?)?.toDouble() ?? 1.0,
      exchangeDate: (json['exchangedate'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'r030': r030,
        'cc': cc,
        'txt': txt,
        'rate': rate,
        'exchangedate': exchangeDate,
      };
}
