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
            if (value.alertMessage case final message?)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          message,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
