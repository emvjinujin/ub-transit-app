import 'package:flutter/material.dart';

import 'onboarding_page.dart';
import 'onboarding_store.dart';
import 'travel_store.dart';

class OnboardingGate extends StatelessWidget {
  const OnboardingGate({
    super.key,
    required this.store,
    required this.travelStore,
    required this.child,
  });

  final OnboardingStore store;
  final TravelStore travelStore;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => store.completed
        ? child
        : OnboardingPage(
            english: travelStore.english,
            onComplete: (english) async {
              if (!await travelStore.setEnglish(english)) return false;
              return store.complete();
            },
          ),
  );
}
