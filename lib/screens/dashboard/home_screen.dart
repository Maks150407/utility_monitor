import 'package:flutter/material.dart';
import '../../bloc/readings/readings_bloc.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_styles.dart';
import '../../core/widgets/consumption_dynamics_card.dart';
import '../../core/widgets/cost_summary_card.dart';
import '../../core/widgets/reading_list_item.dart';
import '../../core/widgets/utility_summary_card.dart';
import '../../models/utility_type.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback? onViewAllReadings;
  final VoidCallback? onRefreshRates;
  final ReadingsSuccess readingsState;

  const HomeScreen({
    super.key,
    required this.readingsState,
    this.onViewAllReadings,
    this.onRefreshRates,
  });

  String _formatMoney(double value) {
    final rounded = value.round();
    final str = rounded.toString();
    if (str.length > 3) {
      return '${str.substring(0, str.length - 3)} ${str.substring(str.length - 3)} ₴';
    }
    return '$str ₴';
  }

  String _formatConsumption(double value, UtilityType type) {
    final text = value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
    if (type == UtilityType.electricity) {
      return '$text\n${type.unit}';
    }
    return '$text ${type.unit}';
  }

  String? _buildCurrencyText(double totalUah) {
    final usd = readingsState.rateFor('USD');
    final eur = readingsState.rateFor('EUR');
    if (usd == null && eur == null) return null;

    final parts = <String>[];
    if (usd != null && usd.rate > 0) {
      parts.add('~${(totalUah / usd.rate).toStringAsFixed(2)} USD');
    }
    if (eur != null && eur.rate > 0) {
      parts.add('~${(totalUah / eur.rate).toStringAsFixed(2)} EUR');
    }
    final dateTag = usd?.exchangeDate ?? eur?.exchangeDate ?? '';
    return '${parts.join(' • ')} (НБУ $dateTag)';
  }

  @override
  Widget build(BuildContext context) {
    final waterCons = readingsState.consumptionFor(UtilityType.water);
    final elecCons = readingsState.consumptionFor(UtilityType.electricity);
    final gasCons = readingsState.consumptionFor(UtilityType.gas);

    final waterTariff = readingsState.tariffFor(UtilityType.water);
    final elecTariff = readingsState.tariffFor(UtilityType.electricity);
    final gasTariff = readingsState.tariffFor(UtilityType.gas);

    final waterCost = readingsState.costFor(UtilityType.water);
    final elecCost = readingsState.costFor(UtilityType.electricity);
    final gasCost = readingsState.costFor(UtilityType.gas);

    final totalCost = readingsState.totalMonthlyCost;
    final currencyText = _buildCurrencyText(totalCost);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 850;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Заголовок та статус синхронізації
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Розрахунковий період',
                    style: TextStyle(
                      fontSize: 18.0,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  _SyncBadge(isCloud: readingsState.isCloudSyncActive),
                ],
              ),
              const SizedBox(height: 16.0),

              // 3 картки споживання і вартості за тарифами з Firestore
              Row(
                children: [
                  UtilitySummaryCard(
                    type: UtilityType.water,
                    consumptionText: _formatConsumption(waterCons, UtilityType.water),
                    costText: '${waterCost.toStringAsFixed(2)} ₴',
                    tariffText: '${waterTariff.toStringAsFixed(2)} ₴/${UtilityType.water.unit}',
                  ),
                  const SizedBox(width: 14.0),
                  UtilitySummaryCard(
                    type: UtilityType.electricity,
                    consumptionText:
                        _formatConsumption(elecCons, UtilityType.electricity),
                    costText: '${elecCost.toStringAsFixed(2)} ₴',
                    tariffText:
                        '${elecTariff.toStringAsFixed(2)} ₴/${UtilityType.electricity.unit}',
                  ),
                  const SizedBox(width: 14.0),
                  UtilitySummaryCard(
                    type: UtilityType.gas,
                    consumptionText: _formatConsumption(gasCons, UtilityType.gas),
                    costText: '${gasCost.toStringAsFixed(2)} ₴',
                    tariffText: '${gasTariff.toStringAsFixed(2)} ₴/${UtilityType.gas.unit}',
                  ),
                ],
              ),
              const SizedBox(height: 28.0),

              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _buildRecentReadingsSection(context, maxItems: 6),
                    ),
                    const SizedBox(width: 24.0),
                    Expanded(
                      flex: 2,
                      child: Column(
                        children: [
                          CostSummaryCard(
                            amount: _formatMoney(totalCost),
                            currencyEquivalentText: currencyText,
                            trendText: readingsState.isCloudSyncActive
                                ? 'Синхронізовано з Cloud Firestore та тарифами'
                                : 'Розраховано локально за тарифами',
                            onRefreshRates: onRefreshRates,
                          ),
                          const SizedBox(height: 20.0),
                          _buildNbuRatesCard(context),
                          const SizedBox(height: 20.0),
                          const ConsumptionDynamicsCard(),
                        ],
                      ),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    _buildRecentReadingsSection(context, maxItems: 3),
                    const SizedBox(height: 20.0),
                    CostSummaryCard(
                      amount: _formatMoney(totalCost),
                      currencyEquivalentText: currencyText,
                      trendText: readingsState.isCloudSyncActive
                          ? 'Синхронізовано з Cloud Firestore та тарифами'
                          : 'Розраховано локально за тарифами',
                      onRefreshRates: onRefreshRates,
                    ),
                    const SizedBox(height: 20.0),
                    _buildNbuRatesCard(context),
                    const SizedBox(height: 20.0),
                    const ConsumptionDynamicsCard(),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNbuRatesCard(BuildContext context) {
    final usd = readingsState.rateFor('USD');
    final eur = readingsState.rateFor('EUR');
    if (usd == null && eur == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppStyles.radiusXl,
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: AppStyles.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.public, size: 18, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text(
                    'Курс валют (REST API НБУ)',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              if (onRefreshRates != null)
                InkWell(
                  onTap: onRefreshRates,
                  child: const Icon(Icons.refresh,
                      size: 18, color: AppColors.primary),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (usd != null)
                Expanded(
                  child: _RateTile(
                    code: 'USD',
                    rate: '${usd.rate.toStringAsFixed(2)} ₴',
                    date: usd.exchangeDate,
                  ),
                ),
              if (usd != null && eur != null) const SizedBox(width: 10),
              if (eur != null)
                Expanded(
                  child: _RateTile(
                    code: 'EUR',
                    rate: '${eur.rate.toStringAsFixed(2)} ₴',
                    date: eur.exchangeDate,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentReadingsSection(BuildContext context,
      {required int maxItems}) {
    final recentList = readingsState.allReadings.take(maxItems).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Останні показники',
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            InkWell(
              onTap: onViewAllReadings,
              child: const Row(
                children: [
                  Text(
                    'Усі',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 4.0),
                  Icon(
                    Icons.arrow_forward,
                    size: 16.0,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16.0),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppStyles.radiusXl,
            border: Border.all(color: AppColors.border, width: 1.2),
            boxShadow: AppStyles.softShadow,
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recentList.length,
            separatorBuilder: (context, index) => const Divider(
              height: 1,
              color: AppColors.divider,
            ),
            itemBuilder: (context, index) {
              final reading = recentList[index];
              return ReadingListItem(
                reading: reading,
                tariffPrice: readingsState.tariffFor(reading.type),
                showActions: false,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SyncBadge extends StatelessWidget {
  final bool isCloud;
  const _SyncBadge({required this.isCloud});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isCloud ? const Color(0xFFD8EFEA) : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isCloud ? Icons.cloud_done : Icons.storage_rounded,
            size: 14,
            color: isCloud ? AppColors.primary : const Color(0xFFB45309),
          ),
          const SizedBox(width: 5),
          Text(
            isCloud ? 'Firestore Live' : 'Локальний кеш',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: isCloud ? AppColors.primary : const Color(0xFFB45309),
            ),
          ),
        ],
      ),
    );
  }
}

class _RateTile extends StatelessWidget {
  final String code;
  final String rate;
  final String date;

  const _RateTile({
    required this.code,
    required this.rate,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '1 $code',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            rate,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            'від $date',
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }
}
