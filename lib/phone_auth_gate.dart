import 'package:flutter/material.dart';

import 'phone_auth.dart';
import 'phone_auth_page.dart';
import 'travel_store.dart';

/// Authentication is available at launch while route browsing remains usable
/// as a guest. Firebase manages persisted sessions in the connected mode.
class PhoneAuthGate extends StatefulWidget {
  const PhoneAuthGate({
    super.key,
    required this.controller,
    required this.travelStore,
    required this.child,
  });

  final PhoneAuthController controller;
  final TravelStore travelStore;
  final Widget child;

  @override
  State<PhoneAuthGate> createState() => _PhoneAuthGateState();
}

class _PhoneAuthGateState extends State<PhoneAuthGate> {
  bool _guest = false;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([widget.controller, widget.travelStore]),
    builder: (context, _) {
      if (_guest ||
          (widget.controller.user != null && !widget.controller.isBusy)) {
        return widget.child;
      }
      return PhoneAuthPage(
        controller: widget.controller,
        english: widget.travelStore.english,
        onGuest: () => setState(() => _guest = true),
      );
    },
  );
}
