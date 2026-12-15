// Frases de exemplo da tela de voz, agrupadas como na folha "frases aceitas"
const voiceTipGroups = <(String, List<String>)>[
  ('Bomba', ['liga a bomba', 'desliga a bomba', 'irrigar']),
  (
    'Ventilação',
    ['ativar ventilação', 'desliga o cooler', 'ventilação máxima'],
  ),
  ('Janela', ['abrir janela', 'fechar janela']),
  ('Modos', ['modo automático', 'modo manual', 'modo econômico']),
  ('Estufa', ['status', 'ligar segurança', 'desligar segurança']),
];

// Ordem do rodapé: alterna entre os grupos para variar a cada troca
final voiceTipRotation = [
  for (var i = 0; i < 3; i++)
    for (final (_, tips) in voiceTipGroups)
      if (i < tips.length) tips[i],
];
