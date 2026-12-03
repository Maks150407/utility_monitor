import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_styles.dart';

class CostSummaryCard extends StatelessWidget {
  final String amount;
  final String trendText;
  final String? currencyEquivalentText;
  final VoidCallback? onRefreshRates;

  const CostSummaryCard({
    super.key,
    this.amount = '1 284 ₴',
    this.trendText = 'Розраховано за тарифами з Firestore',
    this.currencyEquivalentText,
    this.onRefreshRates,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppStyles.radiusXl,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(80),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withAlpha(25),
                  width: 32,
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: -50,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(15),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Вартість за період',
                      style: TextStyle(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withAlpha(220),
                      ),
                    ),
                    if (onRefreshRates != null)
                      IconButton(
                        onPressed: onRefreshRates,
                        tooltip: 'Оновити курс НБУ (REST API)',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          Icons.currency_exchange,
                          color: Colors.white.withAlpha(220),
                          size: 18,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12.0),
                Text(
                  amount,
                  style: const TextStyle(
                    fontSize: 36.0,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -1.0,
                  ),
                ),
                if (currencyEquivalentText != null) ...[
                  const SizedBox(height: 6.0),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(32),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      currencyEquivalentText!,
                      style: const TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12.0),
                Row(
                  children: [
                    const Icon(
                      Icons.cloud_done_outlined,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        trendText,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withAlpha(230),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
