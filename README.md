<p align="center">
  <img src=".github/assets/logo/icon-sprout.png" width="120" alt="Ícone do app: vasinho rosa sorridente">
</p>

<h1 align="center">Miniestufa Inteligente IoT</h1>

<p align="center">
  Miniestufa com <b>ESP32</b> e app <b>Flutter</b>, integrados pelo <b>Supabase</b> para monitorar e controlar a estufa em tempo real.
</p>

## Telas

| Estufa | Controles | Histórico | Ajustes |
| :---: | :---: | :---: | :---: |
| <img src=".github/assets/screens/home.png" width="190"> | <img src=".github/assets/screens/controls.png" width="190"> | <img src=".github/assets/screens/history.png" width="190"> | <img src=".github/assets/screens/settings.png" width="190"> |

| Login | Voz | Sem sinal |
| :---: | :---: | :---: |
| <img src=".github/assets/screens/login.png" width="190"> | <img src=".github/assets/screens/voice.png" width="190"> | <img src=".github/assets/screens/offline.png" width="190"> |

<details>
<summary><b>Ícone do app</b></summary>

| Estufinha | Brotinho (usado no app) | Redondo (adaptativo) | Monocromático |
| :---: | :---: | :---: | :---: |
| <img src=".github/assets/logo/icon-greenhouse.png" width="110"> | <img src=".github/assets/logo/icon-sprout.png" width="110"> | <img src=".github/assets/logo/icon-round.png" width="110"> | <img src=".github/assets/logo/icon-monochrome.png" width="110"> |

<img src=".github/assets/logo/icon-sizes.png" width="208" alt="Ícones em 64, 48 e 32 px">

</details>

## Como funciona

```
ESP32 (sensores + atuadores) ──leituras──▶ Supabase ──Realtime──▶ App Flutter
          ▲                                   │                       │
          └──────────── comandos / config ────┴────────── grava ◀─────┘
```

- **ESP32** (`firmware/`): lê temperatura e umidade do ar (DHT11), umidade do solo e luminosidade (LDR); controla bomba, cooler e janela (servo). Envia uma leitura a cada 10 s.
- **Supabase** (`supabase/schema.sql`): tabelas `leituras`, `comandos` e `config`, com RLS e Realtime.
- **App** (`app/`): mostra a leitura atual e o histórico, envia comandos (inclusive por voz) e edita os limites da automação. Login com Google ou e-mail.
- **Simulador** (`tools/simulador_esp32.dart`): faz o papel da placa quando ela não está ligada.

## Como rodar

### 1. Banco (Supabase)

No **SQL Editor** do Supabase, cole o conteúdo de [`supabase/schema.sql`](supabase/schema.sql) e clique em **Run**. O script pode ser rodado de novo sem duplicar nada e mantém os dados existentes.

> Toda mudança no banco (coluna, tabela, policy...) deve entrar **também** nesse arquivo, no mesmo PR.

### 2. App

As credenciais ficam em `app/env.json`, que **não vai para o GitHub**. Peça a `SUPABASE_URL` e a `SUPABASE_KEY` ao dvsantos.

```bash
cd app
cp env.example.json env.json   # preencha os valores
flutter pub get
flutter run --dart-define-from-file=env.json
```

Sem o `--dart-define-from-file`, o app fica sem URL/chave e não fala com o banco. Detalhes da arquitetura em [`app/README.md`](app/README.md).

### 3. Placa (ESP32)

As credenciais ficam em `firmware/mini-estufa-esp32/secrets.h`, que também **não vai para o GitHub**:

```bash
cp firmware/mini-estufa-esp32/secrets.example.h firmware/mini-estufa-esp32/secrets.h
```

```cpp
#define WIFI_SSID     "NOME_DA_REDE"
#define WIFI_SENHA    "SENHA_DA_REDE"
#define SUPABASE_URL  "https://SEU_PROJETO.supabase.co"
#define SUPABASE_KEY  "SUA_CHAVE_ANON"
```

- A rede precisa ser **2.4 GHz** e sem página de login (rede da UFRN e eduroam não funcionam). O roteador do celular é a opção mais simples.
- Sem internet, a estufa continua no automático, só sem o app.
- Para testar só a placa (sensores, LCD e Monitor Serial), use `#define USA_WIFI 0` no início do `.ino`: o `secrets.h` deixa de ser necessário. Volte para `1` antes de commitar.

### Sem a placa: simulador

Grava leituras, executa comandos e lê a `config` como o ESP32, usando o `app/env.json`. Rode da raiz:

```bash
dart run tools/simulador_esp32.dart                    # cenário normal
dart run tools/simulador_esp32.dart --cenario quente   # passa de 28 °C e liga a ventilação
dart run tools/simulador_esp32.dart --cenario seco     # solo seca rápido e liga a bomba
dart run tools/simulador_esp32.dart --sem-envio        # só no terminal, sem tocar no banco
```

No terminal ele aceita os comandos do firmware e mais estes:

| Comando | Efeito |
| --- | --- |
| `SIM QUENTE` / `SIM SECO` / `SIM NORMAL` | Troca o cenário sem reiniciar |
| `SIM FALHA DHT` / `SIM FALHA SOLO` | Envia o alerta de falha do sensor |
| `SIM SENSORES OK` | Volta os sensores ao normal |
| `SIM PAUSA` / `SIM VOLTA` | Corta e devolve o "Wi-Fi" (o app mostra SEM SINAL) |

> Não rode o simulador com a placa ligada no mesmo banco: os dois gravariam leituras e disputariam os comandos.

## Referência

### Comandos do firmware

Valem no Monitor Serial (com terminação de linha) e na coluna `comando` da tabela `comandos`.

| Comando | Efeito |
| --- | --- |
| `STATUS` | Mostra sensores e estado dos atuadores |
| `CALIBRAR` | Mínimo, média e máximo do ADC bruto do solo e do LDR (32 amostras) |
| `AUTO` / `MANUAL` | Alterna entre controle automático e manual |
| `SEC ON` / `SEC OFF` | Liga/desliga o limite de 15 s e o descanso de 60 s da bomba automática |
| `BOMBA ON` / `BOMBA OFF` | Liga/desliga a bomba (manual). `BOMBA OFF` também interrompe `IRRIGAR` |
| `VENT ON` / `VENT OFF` | Cooler + janela a 90°, ou desliga e fecha (manual) |
| `JANELA <0-180>` | Posiciona a janela sem mexer no cooler (manual) |
| `IRRIGAR` | Bomba por até 3 s; respeita o descanso de 60 s; funciona nos dois modos |
| `VENTMAX ON` / `VENTMAX OFF` | Cooler + janela a 180°, nos dois modos. Em AUTO, a ventilação normal volta após `OFF` |
| `ECO ON` / `ECO OFF` | Envio a cada 30 s, janela fechada e irrigação só com solo abaixo de 20 % |
| `AJUDA` | Lista os comandos no Monitor Serial |

### Comandos por voz

O microfone da aba **Controles** reconhece a frase (pt-BR) e grava o comando na tabela `comandos`. Maiúsculas, acentos e pontuação não importam, e o verbo pode vir em várias formas (`liga`, `ligar`, `ligue`...).

| Frase (exemplos) | Comando |
| --- | --- |
| "liga a bomba" / "desliga a bomba" | `BOMBA ON` / `BOMBA OFF` |
| "ativar ventilação" / "desliga o cooler" | `VENT ON` / `VENT OFF` |
| "ventilação máxima" / "desliga a ventilação máxima" | `VENTMAX ON` / `VENTMAX OFF` |
| "abrir janela" / "fechar janela" | `JANELA 90` / `JANELA 0` |
| "irrigar" | `IRRIGAR` |
| "modo automático" / "modo manual" | `AUTO` / `MANUAL` |
| "modo econômico" / "desativar modo econômico" | `ECO ON` / `ECO OFF` |
| "ligar segurança" / "desligar segurança" | `SEC ON` / `SEC OFF` |
| "status", "estado da estufa" | `STATUS` |

Frases com dois alvos ("liga a bomba e a ventilação") ou com "liga" e "desliga" juntos são ignoradas. Se a estufa estiver em AUTO e o comando exigir MANUAL (bomba, ventilação e janela), o app envia `MANUAL` antes e avisa na tela.

### Limites da automação (tabela `config`)

Uma linha só (`id = 1`), editada pelo app e lida pelo ESP32 a cada 15 s e sempre que ele recebe `AUTO`. Os últimos valores ficam salvos na flash, então a estufa segue no automático mesmo sem internet.

| Coluna | Faixa | Padrão | Uso |
| --- | --- | --- | --- |
| `limiteUmidadeSoloMin` | 10 a 70 % | 35 | Abaixo disso a bomba liga |
| `limiteTemperaturaMax` | 15 a 40 °C | 28 | A partir disso o cooler liga e a janela abre |
| `perfil` | texto livre | `Personalizado` | Nome do perfil escolhido no app |

Para não ligar e desligar o relé toda hora (*histerese*), o desligamento usa uma margem fixa no firmware:

| Atuador | Liga quando | Desliga quando |
| --- | --- | --- |
| Bomba | solo < limite | solo ≥ limite + 25 pontos |
| Cooler + janela | temperatura ≥ limite | temperatura ≤ limite − 2 °C |

Com `SEC OFF`, a bomba desliga assim que o solo volta ao limite, sem margem.

### Falhas dos sensores

O DHT falha quando a leitura vem `NaN`; o solo, quando o ADC bruto fica em até `100` ou a partir de `4000`. A falha aparece no LCD e no campo `alerta` de `leituras` (`falha_dht`, `falha_solo` ou `falha_dht_solo`), com os valores enviados como `null`. Em AUTO, a bomba desliga se o sensor de solo falhar.

### Calibração dos sensores

O ADC do ESP32 vai de 0 a 4095. Com o Monitor Serial aberto (115200 baud), envie `CALIBRAR` em cada situação e anote a **média** no `#define` correspondente do `.ino`:

| Constante | Situação |
| --- | --- |
| `SOLO_SECO` | Sensor no ar, limpo e seco |
| `SOLO_UMIDO` | Sensor na água até a linha de imersão |
| `LDR_ESCURO` | LDR tapado |
| `LDR_CLARO` | Lanterna do celular perto do LDR |

A ordem dos valores não importa: o `map()` inverte sozinho. Confira com `STATUS` que o solo seco marca perto de 0 % e o úmido perto de 100 %. Se mínimo e máximo de uma mesma medição ficarem centenas de unidades distantes, revise a fiação.
