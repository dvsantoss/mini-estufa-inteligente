# App da Miniestufa Inteligente

O app mostra a leitura mais recente enviada pelo ESP32 à tabela `leituras` do Supabase. As atualizações chegam pelo Realtime. Para preparar o banco, aplique [`../supabase/schema.sql`](../supabase/schema.sql) como descrito no README principal. Campos de sensor sem valor aparecem como `—`.

## Executar

Use a URL e a chave pública (anon) do projeto Supabase:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://SEU_PROJETO.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=SUA_CHAVE_ANON
```

## Organização

O fluxo de dados é `View → ViewModel → Repository → Service → Supabase`. `main.dart` inicializa o Supabase, `app.dart` configura o MaterialApp, `core/config/` define o tema e `core/di/app_dependencies.dart` injeta as dependências com `MultiProvider`.

- `domain/models/`: modelos e conversão de dados.
- `data/services/`: acesso ao Supabase e constantes de tabelas/colunas em `*_contract.dart`.
- `data/repositories/`: conversão entre mapas e modelos; estado compartilhado fica aqui quando necessário.
- `ui/<tela>/`: View e ViewModel da tela.

Código em inglês; textos da interface, comentários e nomes do banco em português. A View acessa somente seu ViewModel. Lógica fora da tela deve ter testes em `test/`.
