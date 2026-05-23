import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_theme.dart';

class OnboardingCarouselScreen extends StatefulWidget {
  const OnboardingCarouselScreen({super.key});
  @override
  State<OnboardingCarouselScreen> createState() => _State();
}

class _State extends State<OnboardingCarouselScreen> {
  final _ctrl = PageController();
  int _page = 0;

  static const _slides = [
    _Slide(
      icon: Icons.store_mall_directory_rounded,
      gradient: [Color(0xFF005FCC), Color(0xFF003D8A)],
      title: 'Find any shop near you',
      subtitle: 'Discover verified local shops within walking distance. Every shop, every category.',
    ),
    _Slide(
      icon: Icons.manage_search_rounded,
      gradient: [Color(0xFF0077ED), Color(0xFF005FCC)],
      title: 'Search anything, instantly',
      subtitle: 'Just type what you need. Our broadcast sends your query to all nearby shops simultaneously.',
    ),
    _Slide(
      icon: Icons.local_offer_rounded,
      gradient: [Color(0xFF00B4D8), Color(0xFF0077ED)],
      title: 'Get offers made for you',
      subtitle: 'Merchants target offers based on your devices, preferences, and location. Always relevant.',
    ),
  ];

  void _next() {
    if (_page < _slides.length - 1) {
      _ctrl.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    } else {
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          PageView.builder(
            controller: _ctrl,
            onPageChanged: (i) => setState(() => _page = i),
            itemCount: _slides.length,
            itemBuilder: (_, i) => _SlideWidget(slide: _slides[i]),
          ),
          // Skip button
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 20,
            child: TextButton(
              onPressed: () => context.go('/login'),
              child: Text('Skip', style: AppTextStyles.button(color: Colors.white70)),
            ),
          ),
          // Bottom controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
              child: Column(
                children: [
                  // Dot indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _page == i ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _page == i ? Colors.white : Colors.white38,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    )),
                  ),
                  const SizedBox(height: 32),
                  // Next / Get Started button
                  ElevatedButton(
                    onPressed: _next,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      _page == _slides.length - 1 ? 'Get Started' : 'Next',
                      style: AppTextStyles.button(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Slide {
  final IconData icon;
  final List<Color> gradient;
  final String title;
  final String subtitle;
  const _Slide({required this.icon, required this.gradient, required this.title, required this.subtitle});
}

class _SlideWidget extends StatelessWidget {
  final _Slide slide;
  const _SlideWidget({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: slide.gradient, begin: Alignment.topCenter, end: Alignment.bottomCenter),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(slide.icon, size: 80, color: Colors.white),
              ),
              const SizedBox(height: 48),
              Text(slide.title, style: AppTextStyles.h1(color: Colors.white), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Text(slide.subtitle, style: AppTextStyles.body(color: Colors.white70), textAlign: TextAlign.center),
              const SizedBox(height: 140),
            ],
          ),
        ),
      ),
    );
  }
}
