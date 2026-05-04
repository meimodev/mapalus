import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/widgets.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class OrderingFlowScreen extends StatefulWidget {
  const OrderingFlowScreen({super.key, this.initialType});

  final String? initialType;

  @override
  State<OrderingFlowScreen> createState() => _OrderingFlowScreenState();
}

class _OrderingFlowScreenState extends State<OrderingFlowScreen> {
  int _currentStep = 0;
  bool _showStepIndicator = false;
  late final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToStep(int step) {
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

  void _onBackPressed() {
    if (_currentStep > 0) {
      _goToStep(_currentStep - 1);
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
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
          child: Column(
            children: [
              // ── Step Indicator Header (hidden on step 1) ────────────────
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: _showStepIndicator
                    ? _StepIndicator(
                        currentStep: _currentStep,
                        onStepTapped: (step) {
                          if (step < _currentStep) {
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
                  children: [
                    StepProductSelection(
                      initialType: widget.initialType,
                      onNext: () => _goToStep(1),
                    ),
                    StepCartReview(
                      onNext: () => _goToStep(2),
                      onBack: () => _goToStep(0),
                    ),
                    StepOrderSummary(
                      onNext: () => _goToStep(3),
                      onBack: () => _goToStep(1),
                    ),
                    StepOrderProcessing(
                      onBackToHome: () => context.goNamed('home'),
                    ),
                  ],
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
    required this.currentStep,
    required this.onStepTapped,
  });

  final int currentStep;
  final void Function(int) onStepTapped;

  static const _labels = ['Produk', 'Keranjang', 'Ringkasan', 'Pesan'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        BaseSize.w20,
        BaseSize.h12,
        BaseSize.w20,
        BaseSize.h8,
      ),
      decoration: const BoxDecoration(
        color: BaseColor.background,
        border: Border(
          bottom: BorderSide(color: BaseColor.border, width: 1),
        ),
      ),
      child: Row(
        children: List.generate(4, (index) {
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
                      if (index < 3)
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
                  Text(
                    _labels[index],
                    style: BaseTypography.tab.copyWith(
                      color: active ? BaseColor.accent : BaseColor.muted,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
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
