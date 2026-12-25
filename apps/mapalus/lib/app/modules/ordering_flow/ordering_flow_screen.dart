import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/widgets.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:uuid/uuid.dart';

/// Ordering flow. The step list and the progress indicator are **type-aware**
/// (see `docs/REVAMP_PLAN.md` Iter 3):
///   food    → [Warung, Menu, Keranjang, Ringkasan, Pesan]
///   grocery → [Produk, Keranjang, Ringkasan, Pesan]
///   laundry → [Tempat, Layanan, Ringkasan, Pesan]
class OrderingFlowScreen extends ConsumerStatefulWidget {
  const OrderingFlowScreen({super.key, this.initialType});

  final String? initialType;

  @override
  ConsumerState<OrderingFlowScreen> createState() => _OrderingFlowScreenState();
}

class _OrderingFlowScreenState extends ConsumerState<OrderingFlowScreen> {
  int _currentStep = 0;
  bool _showStepIndicator = false;
  Partner? _selectedMerchant;

  /// One order per visit: sending the same id again can never order twice.
  final _orderId = const Uuid().v4();
  late final PageController _pageController = PageController();

  bool get _isFood => widget.initialType == 'food';
  bool get _isLaundry => widget.initialType == 'laundry';

  List<String> get _labels {
    if (_isFood) {
      return const ['Warung', 'Menu', 'Keranjang', 'Ringkasan', 'Pesan'];
    }
    if (_isLaundry) {
      return const ['Tempat', 'Layanan', 'Ringkasan', 'Pesan'];
    }
    return const ['Produk', 'Keranjang', 'Ringkasan', 'Pesan'];
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToStep(int step) {
    // Otherwise the keyboard of a search stays open over the next step.
    FocusManager.instance.primaryFocus?.unfocus();
    if (step == 0) {
      setState(() {
        _currentStep = 0;
        _showStepIndicator = false;
      });
    } else {
      setState(() => _currentStep = step);
    }

    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );

    if (step > 0) {
      final targetStep = step;
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted && targetStep == _currentStep) {
          setState(() => _showStepIndicator = true);
        }
      });
    }
  }

  /// Checkout gate: advancing from the Keranjang into Ringkasan is the point
  /// a Tamu must sign in (assembling/viewing the cart is free). See ADR-0003.
  void _goToSummary(int step) async {
    if (ref.read(currentUserProvider) == null) {
      final ok = await requireLogin(
        context,
        ref,
        message: 'Masuk untuk melanjutkan ke pembayaran.',
      );
      if (!ok) return;
    }
    _goToStep(step);
  }

  /// Opens the food basket. Behind it comes the menu of the shop it is from, which may not
  /// be the one last looked at.
  void _openBasket() {
    final id = ref.read(cartProvider).productOrders.first.product.partnerId;
    final shops = ref.read(foodProvider).value?.partners ?? const <Partner>[];
    setState(
      () => _selectedMerchant = shops.firstWhere(
        (shop) => shop.id == id,
        orElse: () => Partner(id: id, name: ''),
      ),
    );
    _goToStep(2);
  }

  void _goHome() => context.goNamed('home');

  void _seeOrders() {
    ref.read(homeTabProvider.notifier).open(HomeTabNotifier.orders);
    _goHome();
  }

  /// The order may already be sent there, so only its own buttons lead back.
  bool get _isSending => _currentStep == _labels.length - 1;

  void _onBackPressed() {
    if (_isSending) {
      _goHome();
    } else if (_currentStep > 0) {
      _goToStep(_currentStep - 1);
    } else {
      context.pop();
    }
  }

  /// Builds the step pages for the active service type. The shared tail
  /// (cart → summary → processing) varies only by whether a cart step exists.
  List<Widget> _buildSteps() {
    if (_isFood) {
      return [
        _merchantList(ProductType.food, 'Makanan'),
        StepProductSelection(
          initialType: 'food',
          partnerId: _selectedMerchant?.id,
          onNext: _openBasket,
        ),
        StepCartReview(
          onNext: () => _goToSummary(3),
          onBack: () => _goToStep(1),
        ),
        StepOrderSummary(
          onNext: () => _goToStep(4),
          onBack: () => _goToStep(2),
        ),
        _processing(3),
      ];
    }

    if (_isLaundry) {
      return [
        _merchantList(ProductType.laundry, 'Laundry'),
        StepLaundryService(
          key: ValueKey(_selectedMerchant?.id),
          partner: _selectedMerchant,
          onNext: () => _goToSummary(2),
        ),
        StepOrderSummary(
          onNext: () => _goToStep(3),
          onBack: () => _goToStep(1),
        ),
        _processing(2),
      ];
    }

    // grocery / default
    return [
      StepProductSelection(
        initialType: widget.initialType,
        onNext: () => _goToStep(1),
      ),
      StepCartReview(onNext: () => _goToSummary(2), onBack: () => _goToStep(0)),
      StepOrderSummary(onNext: () => _goToStep(3), onBack: () => _goToStep(1)),
      _processing(2),
    ];
  }

  Widget _merchantList(ProductType type, String title) => StepMerchantList(
    type: type,
    title: title,
    onOpenBasket: _isFood ? _openBasket : null,
    onSelect: (merchant) {
      setState(() => _selectedMerchant = merchant);
      _goToStep(1);
    },
  );

  Widget _processing(int summaryStep) => StepOrderProcessing(
    orderId: _orderId,
    onSeeOrders: _seeOrders,
    onBackToSummary: () => _goToStep(summaryStep),
  );

  @override
  Widget build(BuildContext context) {
    // Keeps the basket loaded between steps; the summary reads it once.
    ref.listen(cartProvider, (_, _) {});
    return PopScope(
      canPop: _currentStep == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _onBackPressed();
        }
      },
      child: Scaffold(
        backgroundColor: BaseColor.background,
        body: SafeArea(
          // The shop list scrolls on to the edge of the screen.
          bottom: _currentStep > 0 || !(_isFood || _isLaundry),
          child: Column(
            children: [
              // ── Step Indicator Header (hidden on step 0) ────────────────
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: _showStepIndicator
                    ? _StepIndicator(
                        labels: _labels,
                        currentStep: _currentStep,
                        onStepTapped: (step) {
                          if (step < _currentStep && !_isSending) {
                            _goToStep(step);
                          }
                        },
                      )
                    : const SizedBox.shrink(),
              ),

              // ── PageView ────────────────────────────────────────────────
              Expanded(
                child: PageView(
                  physics: const NeverScrollableScrollPhysics(),
                  controller: _pageController,
                  children: _buildSteps(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({
    required this.labels,
    required this.currentStep,
    required this.onStepTapped,
  });

  final List<String> labels;
  final int currentStep;
  final void Function(int) onStepTapped;

  @override
  Widget build(BuildContext context) {
    final count = labels.length;
    return Container(
      padding: EdgeInsets.fromLTRB(
        BaseSize.w20,
        BaseSize.h12,
        BaseSize.w20,
        BaseSize.h8,
      ),
      decoration: const BoxDecoration(
        color: BaseColor.background,
        border: Border(bottom: BorderSide(color: BaseColor.border, width: 1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(count, (index) {
          final completed = index < currentStep;
          final active = index == currentStep;

          return Expanded(
            child: GestureDetector(
              onTap: () => onStepTapped(index),
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (index > 0)
                        Expanded(
                          child: Container(
                            height: 2,
                            color: index <= currentStep
                                ? BaseColor.accent
                                : BaseColor.border,
                          ),
                        ),
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: completed || active
                              ? BaseColor.accent
                              : BaseColor.transparent,
                          border: Border.all(
                            color: completed || active
                                ? BaseColor.accent
                                : BaseColor.border,
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: completed
                              ? const Icon(
                                  Icons.check,
                                  size: 12,
                                  color: BaseColor.background,
                                )
                              : Text(
                                  '${index + 1}',
                                  style: BaseTypography.tab.copyWith(
                                    color: active
                                        ? BaseColor.background
                                        : BaseColor.muted,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                        ),
                      ),
                      if (index < count - 1)
                        Expanded(
                          child: Container(
                            height: 2,
                            color: index < currentStep
                                ? BaseColor.accent
                                : BaseColor.border,
                          ),
                        ),
                    ],
                  ),
                  Gap.h4,
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 3.w),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        labels[index],
                        style: BaseTypography.tab.copyWith(
                          color: active ? BaseColor.accent : BaseColor.muted,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
