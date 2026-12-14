import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'readings_view_model.dart';

class ReadingsView extends StatelessWidget {
  const ReadingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReadingsViewModel>();
    final reading = viewModel.reading;

    return Scaffold(
      appBar: AppBar(title: const Text('Miniestufa Inteligente')),
      body: switch ((viewModel.isLoading, viewModel.error, reading)) {
        (true, _, _) => const Center(child: CircularProgressIndicator()),
        (_, String message, _) => Center(child: Text(message)),
        (_, _, null) => const Center(child: Text('Ainda não há leituras.')),
        (_, _, final value?) => ListView(
          children: [
            ListTile(
              title: const Text('Temperatura'),
              trailing: Text(
                value.temperature == null
                    ? '—'
                    : '${value.temperature!.toStringAsFixed(1)} °C',
              ),
            ),
            ListTile(
              title: const Text('Umidade do ar'),
              trailing: Text(
                value.airHumidity == null
                    ? '—'
                    : '${value.airHumidity!.toStringAsFixed(1)} %',
              ),
            ),
            ListTile(
              title: const Text('Umidade do solo'),
              trailing: Text(
                value.soilMoisture == null ? '—' : '${value.soilMoisture} %',
              ),
            ),
            ListTile(
              title: const Text('Luminosidade'),
              trailing: Text(
                value.luminosity == null ? '—' : '${value.luminosity} %',
              ),
            ),
          ],
        ),
      },
    );
  }
}
