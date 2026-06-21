// ignore_for_file: use_build_context_synchronously

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../data/reward_catalog.dart';
import '../models/reward_item.dart';
import '../providers/app_provider.dart';
import '../widgets/reward_card.dart';

class MobileTopupDetails {
  final String phoneNumber;
  final String countryLabel;
  final String countryCode;
  final String operatorName;
  final int amount;

  MobileTopupDetails({
    required this.phoneNumber,
    required this.countryLabel,
    required this.countryCode,
    required this.operatorName,
    required this.amount,
  });
}

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  String _selectedCategory = 'All';
  final Map<String, MobileTopupDetails> _topupPhoneNumbers = {};

  List<String> _categoriesForCatalog(List<RewardItem> catalog) {
    final categories = <String>['All'];
    for (final reward in catalog) {
      if (!categories.contains(reward.category)) {
        categories.add(reward.category);
      }
    }
    return categories;
  }

  List<RewardItem> _filteredCatalog(
      List<RewardItem> catalog, String selectedCategory) {
    if (selectedCategory == 'All') {
      return catalog;
    }
    return catalog
        .where((reward) => reward.category == selectedCategory)
        .toList();
  }

  List<RewardItem> _prioritizedRewards(List<RewardItem> rewards) {
    final topUpIndex = rewards.indexWhere((reward) => reward.id == 'mobile_topup');
    if (topUpIndex <= 0) {
      return rewards;
    }

    final reordered = <RewardItem>[rewards[topUpIndex]];
    reordered.addAll(rewards.where((reward) => reward.id != 'mobile_topup'));
    return reordered;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final catalog = app.rewards.isNotEmpty ? app.rewards : rewardCatalog;
    final categories = _categoriesForCatalog(catalog);
    final selectedCategory =
        categories.contains(_selectedCategory) ? _selectedCategory : 'All';
    final filteredRewards = _prioritizedRewards(_filteredCatalog(catalog, selectedCategory));

    // Build displayedRewards: start with filtered/prioritized list, then
    // fill from the full catalog (also prioritized) until we have 6 real items.
    final displayedRewards = <RewardItem>[];
    final includedIds = <String>{};

    for (final r in filteredRewards) {
      if (displayedRewards.length >= 6) break;
      displayedRewards.add(r);
      includedIds.add(r.id);
    }

    if (displayedRewards.length < 6) {
      // Use the full static catalog when filling so missing items from the
      // provider won't cause placeholders to remain locked.
      final fromCatalog = _prioritizedRewards(rewardCatalog);
      for (final r in fromCatalog) {
        if (displayedRewards.length >= 6) break;
        if (includedIds.contains(r.id)) continue;
        displayedRewards.add(r);
        includedIds.add(r.id);
      }
    }

    final rewardSlots = [
      ...displayedRewards,
      ...List<RewardItem?>.filled(6 - displayedRewards.length, null),
    ];

    if (!app.isAuthenticated) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            AppStrings.rewardsSignInPrompt,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, app.user?.balance ?? 0),
          const SizedBox(height: 18),
          _buildRewardSummary(context, app.user?.balance ?? 0, rewardSlots.length),
          const SizedBox(height: 18),
          _buildCategoryChips(context, categories, selectedCategory),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final crossAxisCount = width >= 1200
                  ? 4
                  : width >= 900
                      ? 3
                      : width >= 620
                          ? 2
                          : 1;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 8),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: width >= 900 ? 0.86 : 0.78,
                ),
                itemCount: rewardSlots.length,
                itemBuilder: (context, index) {
                  final reward = rewardSlots[index];
                  if (reward == null) {
                    return _buildLockedRewardPlaceholder(context);
                  }

                  final isTopup = reward.id == 'mobile_topup';
                  final canAfford = app.isAdmin ||
                      (app.user?.balance != null && app.user!.balance >= reward.cost);

                  Future<void> rewardAction() async {
                    final messenger = ScaffoldMessenger.of(context);
                    final dialogContext = context;

                    if (isTopup) {
                      final topupDetails = await _showMobileTopupDialog(context, reward);
                      if (topupDetails == null) {
                        return;
                      }
                      _topupPhoneNumbers[reward.id] = topupDetails;
                      setState(() {});
                      try {
                        await app.convertPointsToMobileCredit(
                          amount: topupDetails.amount,
                          phoneNumber: topupDetails.phoneNumber,
                          country: topupDetails.countryCode,
                          operator: topupDetails.operatorName,
                        );
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(AppStrings.rewardTopupSuccess
                                .replaceFirst('%d', topupDetails.amount.toString())
                                .replaceFirst('%s', topupDetails.phoneNumber)),
                          ),
                        );
                      } catch (error) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(error.toString()),
                          ),
                        );
                      }
                    } else {
                      if (!dialogContext.mounted) return;

                      final confirmed = await showDialog<bool>(
                        context: dialogContext,
                        builder: (ctx) => AlertDialog(
                          title: const Text(AppStrings.rewardConfirmRedeemTitle),
                          content: const Text(AppStrings.rewardConfirmRedeemBody),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.of(ctx).pop(false),
                                child: const Text(AppStrings.rewardCancel)),
                            FilledButton(
                                onPressed: () => Navigator.of(ctx).pop(true),
                                child: const Text('Confirm')),
                          ],
                        ),
                      );

                      if (confirmed != true) return;

                      try {
                        await app.redeemReward(reward.id);
                        final updatedBalance = app.user?.balance ?? 0;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                                'Reward "${reward.title}" redeemed for ${reward.cost} points. New balance: $updatedBalance.'),
                          ),
                        );
                      } catch (error) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(error.toString()),
                          ),
                        );
                      }
                    }
                  }

                  final card = RewardCard(
                    reward: reward,
                    isAffordable: canAfford,
                    isFeatured: isTopup,
                    redemptionNote:
                        isTopup ? _topupPhoneNumbers[reward.id]?.phoneNumber : null,
                    onRedeem: reward.redeemed || !canAfford
                        ? null
                        : rewardAction,
                  );

                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutQuart,
                    builder: (context, progress, child) {
                      return Opacity(
                        opacity: progress,
                        child: Transform.translate(
                          offset: Offset(0, 24 * (1 - progress)),
                          child: child,
                        ),
                      );
                    },
                    child: card,
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRewardSummary(BuildContext context, int balance, int rewardCount) {
    final progress = (balance / 1200).clamp(0.0, 1.0);
    final pointsToNext = max(0, 1200 - balance);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 20,
            offset: Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.rewardsTitle,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(AppStrings.rewardsSubtitle,
                        style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$rewardCount items',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text('$pointsToNext pts to next tier',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.neutral)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(AppStrings.rewardsBalanceTitle,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: AppColors.surfaceVariant,
                  color: AppColors.secondary,
                  minHeight: 10,
                ),
              ),
              const SizedBox(width: 14),
              Text('${(progress * 100).round()}%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          Text(AppStrings.rewardsProgressInfo,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.neutral, height: 1.45)),
        ],
      ),
    );
  }

  Widget _buildCategoryChips(
      BuildContext context, List<String> categories, String selectedCategory) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primaryContainer),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: categories.map((category) {
            final selected = category == selectedCategory;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                label: Text(category),
                selected: selected,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppColors.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                onSelected: (_) =>
                    setState(() => _selectedCategory = category),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildLockedRewardPlaceholder(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.primaryContainer,
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.lock_outline, size: 30, color: AppColors.neutral),
          const SizedBox(height: 16),
          Text(
            'More rewards are coming soon',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text(
            'Complete more tasks to unlock the full catalogue.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.neutral),
          ),
        ],
      ),
    );
  }

  Future<MobileTopupDetails?> _showMobileTopupDialog(
      BuildContext context, RewardItem reward) async {
    final phoneController = TextEditingController();
    final amountController = TextEditingController();
    final phoneFormKey = GlobalKey<FormState>();
    final amountFormKey = GlobalKey<FormState>();
    const List<Map<String, String>> countryOptions = [
      {
        'label': 'Iran (+98)',
        'code': '+98',
        'hint': '9123456789',
        'country': 'IR'
      },
      {
        'label': 'Pakistan (+92)',
        'code': '+92',
        'hint': '3012345678',
        'country': 'PK'
      },
      {
        'label': 'Afghanistan (+93)',
        'code': '+93',
        'hint': '701234567',
        'country': 'AF'
      },
      {
        'label': 'United Arab Emirates (+971)',
        'code': '+971',
        'hint': '501234567',
        'country': 'AE'
      },
      {
        'label': 'Saudi Arabia (+966)',
        'code': '+966',
        'hint': '501234567',
        'country': 'SA'
      },
      {
        'label': 'Turkey (+90)',
        'code': '+90',
        'hint': '5012345678',
        'country': 'TR'
      },
      {
        'label': 'United States (+1)',
        'code': '+1',
        'hint': '2025550123',
        'country': 'US'
      },
    ];
    const Map<String, List<String>> operatorsByCode = {
      '+98': ['همراه اول', 'ایرانسل', 'رایتل'],
      '+92': ['Jazz', 'Telenor', 'Zong', 'Ufone'],
      '+93': ['Etisalat', 'Roshan', 'Atoma', 'Salaam', 'Afghan Wireless'],
      '+971': ['Etisalat', 'du'],
      '+966': ['STC', 'Mobily', 'Zain'],
      '+90': ['Turkcell', 'Vodafone TR', 'Turk Telekom'],
      '+1': ['AT&T', 'Verizon', 'T-Mobile'],
    };

    var selectedCountry = countryOptions[0];
    List<String> operatorOptions =
        operatorsByCode[selectedCountry['code']] ?? ['Other'];
    var selectedOperator = operatorOptions[0];
    var currentStep = 0;

    return showDialog<MobileTopupDetails>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            final parentDialogContext = context;
            final phoneNumber =
                '${selectedCountry['code'] ?? ''}${phoneController.text.trim()}';
            final selectedAmount = int.tryParse(amountController.text) ?? 0;
            final maxBalance =
                context.read<AppProvider>().user?.balance ?? 0;
            final amountHint =
                'Enter amount in points (min 100, max $maxBalance)';

            Widget content;
            List<Widget> actions;

            if (currentStep == 0) {
              content = Form(
                key: phoneFormKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.rewardTopupInstructions,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () async {
                        final chosen = await showDialog<Map<String, String>>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text(AppStrings.rewardSelectCountry),
                            content: SizedBox(
                              width: double.maxFinite,
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: countryOptions.length,
                                itemBuilder: (context, index) {
                                  final country = countryOptions[index];
                                  return ListTile(
                                    title: Text(country['label']!),
                                    onTap: () {
                                      Navigator.pop(context, country);
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                        if (chosen != null) {
                          dialogSetState(() {
                            selectedCountry = chosen;
                            operatorOptions = operatorsByCode[selectedCountry['code']] ?? ['Other'];
                            selectedOperator = operatorOptions.isNotEmpty ? operatorOptions[0] : 'Other';
                          });
                        }
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: AppStrings.rewardSelectCountry,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(selectedCountry['label']!),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () async {
                        final chosen = await showDialog<String>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text(AppStrings.rewardSelectNetwork),
                            content: SizedBox(
                              width: double.maxFinite,
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: operatorOptions.length,
                                itemBuilder: (context, index) {
                                  final operator = operatorOptions[index];
                                  return ListTile(
                                    title: Text(operator),
                                    onTap: () {
                                      Navigator.pop(context, operator);
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                        if (chosen != null) {
                          dialogSetState(() {
                            selectedOperator = chosen;
                          });
                        }
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: AppStrings.rewardSelectNetwork,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(selectedOperator),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: AppStrings.rewardPhoneNumberLabel,
                        hintText: selectedCountry['hint'],
                        prefixText: '${selectedCountry['code']} ',
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) {
                          return 'Enter a phone number.';
                        }
                        if (trimmed.length < 6) {
                          return 'Enter a valid phone number.';
                        }
                        if (!RegExp(r'^[0-9]+$').hasMatch(trimmed)) {
                          return 'Only digits are allowed.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              );
              actions = [
                TextButton(
                  onPressed: () => Navigator.pop(context, null),
                  child: const Text(AppStrings.rewardCancel),
                ),
                FilledButton(
                  onPressed: () {
                    if (phoneFormKey.currentState?.validate() ?? false) {
                      dialogSetState(() {
                        currentStep = 1;
                      });
                    }
                  },
                  child: const Text(AppStrings.rewardConfirmNumber),
                ),
              ];
            } else if (currentStep == 1) {
              content = Form(
                key: amountFormKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Convert points to mobile credit for $phoneNumber on $selectedOperator.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Points to convert',
                        hintText: amountHint,
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        final amount = int.tryParse(trimmed);
                        if (amount == null || amount <= 0) {
                          return 'Enter a valid points amount.';
                        }
                        if (amount < 100) {
                          return 'Minimum conversion is 100 points.';
                        }
                        if (amount > maxBalance) {
                          return 'You only have $maxBalance points.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [100, 250, 500, 1000]
                          .where((value) => value <= maxBalance)
                          .map(
                            (value) => ActionChip(
                              label: Text('$value pts'),
                              onPressed: () {
                                dialogSetState(() {
                                  amountController.text = value.toString();
                                });
                              },
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              );
              actions = [
                TextButton(
                  onPressed: () {
                    dialogSetState(() {
                      currentStep = 0;
                    });
                  },
                  child: const Text(AppStrings.rewardBack),
                ),
                FilledButton(
                  onPressed: () {
                    if (amountFormKey.currentState?.validate() ?? false) {
                      dialogSetState(() {
                        currentStep = 2;
                      });
                    }
                  },
                  child: const Text(AppStrings.rewardReviewTransaction),
                ),
              ];
            } else {
              content = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.rewardReviewDescription,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  _buildSummaryRow(
                      AppStrings.rewardSummaryLabelPhoneNumber, phoneNumber),
                  const SizedBox(height: 8),
                  _buildSummaryRow(AppStrings.rewardSummaryLabelNetwork,
                      selectedOperator),
                  const SizedBox(height: 8),
                  _buildSummaryRow(AppStrings.rewardSummaryLabelCountry,
                      selectedCountry['label']!),
                  const SizedBox(height: 8),
                  _buildSummaryRow(
                      AppStrings.rewardSummaryLabelPointsToConvert,
                      '${amountController.text.trim()} pts'),
                  const SizedBox(height: 8),
                  _buildSummaryRow(AppStrings.rewardSummaryLabelNewBalance,
                      '${maxBalance - selectedAmount} pts'),
                ],
              );
              actions = [
                TextButton(
                  onPressed: () {
                    dialogSetState(() {
                      currentStep = 1;
                    });
                  },
                  child: const Text(AppStrings.rewardBack),
                ),
                FilledButton(
                  onPressed: selectedAmount > 0 && selectedAmount <= maxBalance
                      ? () async {
                          final details = MobileTopupDetails(
                            phoneNumber: phoneNumber,
                            countryLabel: selectedCountry['label']!,
                            countryCode: selectedCountry['country']!,
                            operatorName: selectedOperator,
                            amount: selectedAmount,
                          );

                          if (!parentDialogContext.mounted) return;

                          final confirmed = await showDialog<bool>(
                            context: parentDialogContext,
                            builder: (ctx) => AlertDialog(
                              title: const Text(AppStrings.rewardConfirmTopupTitle),
                              content: Text(AppStrings.rewardConfirmTopupBody
                                  .replaceFirst('%d', selectedAmount.toString())
                                  .replaceFirst('%s', phoneNumber)
                                  .replaceFirst('%s', selectedOperator)),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.of(ctx).pop(false),
                                    child: const Text(AppStrings.rewardCancel)),
                                FilledButton(
                                    onPressed: () => Navigator.of(ctx).pop(true),
                                    child: const Text('Confirm')),
                              ],
                            ),
                          );

                          if (confirmed == true) Navigator.pop(parentDialogContext, details);
                        }
                      : null,
                  child: const Text(AppStrings.rewardConfirmConversion),
                ),
              ];
            }

            return AlertDialog(
              title: Text(currentStep == 0
                  ? AppStrings.rewardEnterMobileNumber
                  : currentStep == 1
                      ? AppStrings.rewardChooseAmountTitle
                      : AppStrings.rewardConfirmTransactionTitle),
              content: content,
              actions: actions,
            );
          },
        );
      },
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(label,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(value, textAlign: TextAlign.right),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, int balance) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Rewards',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        )),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha((0.18 * 255).round()),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.stars, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '$balance',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Points',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.rewardBalanceDescription,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }

}



