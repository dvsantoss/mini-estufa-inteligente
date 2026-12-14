# Miniestufa Inteligente IoT

Miniestufa com ESP32 e app Flutter, integrados via Supabase para monitoramento e controle em tempo real.

## Criando o banco no Supabase

O schema do banco (tabelas `leituras` e `comandos`, permissões, RLS e Realtime) está em [`supabase/schema.sql`](supabase/schema.sql). Para recriar o banco num projeto novo, abra o **SQL Editor** do Supabase, cole o conteúdo do arquivo e clique em **Run**. O script pode ser rodado de novo sem problemas: ele não duplica nada.

Toda mudança no banco (coluna ou tabela nova, policy, etc.) deve ser feita **também** nesse arquivo, no mesmo PR.

## Rodando o app

O app Flutter fica em `app/` e lê as credenciais do Supabase de um `env.json`, que **não vai para o GitHub** (já está no `.gitignore`).

1. Copie o modelo e preencha com os mesmos `SUPABASE_URL` e `SUPABASE_KEY` do ESP32 (**peça ao dvsantos**):

   ```bash
   cd app
   cp env.example.json env.json
   ```

2. Rode o app de dentro da pasta `app/`:

   ```bash
   flutter pub get
   flutter run --dart-define-from-file=env.json
   ```

Sem o `--dart-define-from-file`, o app fica sem URL/chave e não consegue falar com o banco.

## Configurando o `secrets.h`

O ESP32 precisa de credenciais que **não vão para o GitHub**. Elas ficam em `firmware/mini-estufa-esp32/secrets.h` (já está no `.gitignore`).

1. Copie o modelo:

   ```bash
   cp firmware/mini-estufa-esp32/secrets.example.h firmware/mini-estufa-esp32/secrets.h
   ```

2. Preencha os 4 valores:

   ```cpp
   #define WIFI_SSID     "NOME_DA_REDE"
   #define WIFI_SENHA    "SENHA_DA_REDE"
   #define SUPABASE_URL  "https://SEU_PROJETO.supabase.co"
   #define SUPABASE_KEY  "SUA_CHAVE_ANON"
   ```

### Wi-Fi (`WIFI_SSID` e `WIFI_SENHA`)

São o **nome** e a **senha** da rede em que o ESP32 vai se conectar. Sem internet ele não consegue enviar as leituras nem receber os comandos do app (a estufa continua funcionando sozinha, só sem o app).

- Use o **roteador do celular** (hotspot): é a opção mais simples e funciona em qualquer lugar.
- A rede precisa ser **2.4 GHz** (o ESP32 não conecta em 5 GHz).
- Redes com página de login ou com usuário + senha (rede da UFRN, eduroam) **não funcionam**.

### Supabase (`SUPABASE_URL` e `SUPABASE_KEY`)

São o endereço do projeto e a chave de acesso ao banco onde ficam as leituras e os comandos. **Peça os dois valores ao dvsantos.**

### Usando sem o `secrets.h` (modo offline)

Para testar só a estufa (sensores, LCD, automação e comandos pelo Monitor Serial), desligue o Wi-Fi no início do `mini-estufa-esp32.ino`:

```cpp
#define USA_WIFI 0
```

Assim o `secrets.h` não é necessário e o código compila sem ele. Só não esqueça de voltar para `1` antes de commitar.
