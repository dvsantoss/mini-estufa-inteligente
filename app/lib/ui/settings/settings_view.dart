import 'package:flutter/material.dart';

import '../core/widgets/page_header.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: const [
          PageHeader(title: 'Ajustes', subtitle: 'Ficha da estufa'),
        ],
      ),
    );
  }
}
