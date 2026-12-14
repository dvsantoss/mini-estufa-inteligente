import 'package:flutter/material.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Miniestufa Inteligente')),
      body: const Center(child: Text('Em breve: painel da estufa')),
    );
  }
}
