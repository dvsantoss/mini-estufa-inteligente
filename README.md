# Miniestufa Inteligente IoT

Miniestufa com ESP32 e app Flutter, integrados via Supabase para monitoramento e controle em tempo real.

## Criando o banco no Supabase

O schema do banco (tabelas `leituras`, `comandos` e `config`, permissões, RLS e Realtime) está em [`supabase/schema.sql`](supabase/schema.sql). Para recriar o banco num projeto novo, abra o **SQL Editor** do Supabase, cole o conteúdo do arquivo e clique em **Run**. O script pode ser rodado de novo sem problemas: ele não duplica nada.

Toda mudança no banco (coluna ou tabela nova, policy, etc.) deve ser feita **também** nesse arquivo, no mesmo PR.

Antes de instalar este firmware, execute novamente o schema no SQL Editor para adicionar as colunas de estado da janela, irrigação rápida, ventilação máxima e modo econômico. O script mantém os dados existentes.

## Limites da automação (tabela `config`)

A tabela `config` tem **uma linha só** (`id = 1`), que o app edita e o ESP32 lê:

| Coluna                 | Faixa aceita | Padrão          | Uso                                                 |
| ---------------------- | ------------ | --------------- | --------------------------------------------------- |
| `limiteUmidadeSoloMin` | 10 a 70 %    | 35              | Abaixo disso a bomba liga                           |
| `limiteTemperaturaMax` | 15 a 40 °C   | 28              | A partir disso o cooler liga e a janela abre        |
| `perfil`               | texto livre  | `Personalizado` | Nome do perfil escolhido no app (só informativo)    |

As faixas são validadas no banco (`check`) e de novo no ESP32: um valor fora delas é ignorado e a estufa segue com os limites anteriores.

### Falhas dos sensores

O ESP32 sinaliza falha do DHT quando a leitura de temperatura ou umidade do ar é `NaN`. Para o sensor de solo, considera inválida uma leitura bruta do ADC de até `100` ou a partir de `4000` (escala 0–4095). Esses limites detectam leituras próximas dos extremos elétricos; confira os valores reais com `CALIBRAR` antes de ajustar `SOLO_ADC_MIN_VALIDO` e `SOLO_ADC_MAX_VALIDO` no firmware.

As falhas aparecem no LCD e no campo `alerta` de `leituras` (`falha_dht`, `falha_solo` ou `falha_dht_solo`). Os valores dos sensores com falha são enviados como `null`. Em modo automático, a bomba desliga se o sensor de solo falhar e só volta a poder ligar quando houver uma leitura válida. Para aplicar a coluna no Supabase existente, execute a versão atualizada de [`supabase/schema.sql`](supabase/schema.sql) no SQL Editor antes de enviar o novo firmware.

**Como o ESP32 usa:**

- Lê a `config` a cada **15 s** e também **na hora em que recebe `AUTO`**. Assim o app pode salvar os limites e mandar `AUTO` para aplicar em ~2 s, sem esperar o ciclo.
- Guarda os últimos limites na memória flash (NVS, via `Preferences`). Sem internet, ou depois de reiniciar, ele continua no automático com os últimos limites recebidos. A flash só é regravada quando algum valor muda.
- Até a primeira leitura (ESP novo, sem nada salvo) valem os padrões 35 % e 28 °C.

### Histerese

Histerese é usar **um valor para ligar e outro para desligar**. Com um valor só, uma leitura oscilando em volta dele (ex.: 34 %, 35 %, 34 %) faria o relé ligar e desligar várias vezes por minuto (*chattering*), o que gasta o relé e a bomba. O app só define o limite de acionamento; a margem de volta é fixa no firmware:

| Atuador        | Liga quando                     | Desliga quando                          | Margem   |
| -------------- | ------------------------------- | --------------------------------------- | -------- |
| Bomba (SEC ON) | solo < `limiteUmidadeSoloMin`   | solo ≥ `limiteUmidadeSoloMin` + 25 %    | 25 pontos |
| Cooler + janela | temperatura ≥ `limiteTemperaturaMax` | temperatura ≤ `limiteTemperaturaMax` − 2 °C | 2 °C |

- **Solo, 25 pontos:** a água demora a se espalhar até o sensor, e o sensor capacitivo varia alguns pontos entre leituras. Uma margem larga garante que cada acionamento faça uma rega de verdade, em vez de vários pulsos curtos. Com o limite máximo de 70 %, o desligamento fica em 95 %, ainda alcançável (o tempo máximo de 15 s do SEC ON protege se não chegar). Mantém o comportamento que já existia (35 % → 60 %).
- **Temperatura, 2 °C:** o DHT11 tem resolução de 1 °C e precisão de ±2 °C, então uma margem menor que isso seria engolida pelo ruído do sensor. 2 °C é o suficiente para a ventilação de fato baixar a temperatura antes de fechar a janela. Mantém o que já existia (28 °C → 26 °C).
- **SEC OFF:** fora do ECO, a bomba desliga assim que o solo volta ao limite mínimo, sem margem. Em ECO, usa o limite crítico fixo de 20 %.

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

## Simulando a placa (sem o ESP32)

`tools/simulador_esp32.dart` faz o papel do ESP32 no Supabase: grava em `leituras` a cada 10 s (30 s em ECO), executa os comandos de `comandos` a cada 2 s e lê a `config` a cada 15 s, com a mesma lógica do firmware. Usa o `app/env.json`. Rode da raiz do repositório:

```bash
dart run tools/simulador_esp32.dart                    # cenário normal
dart run tools/simulador_esp32.dart --cenario quente   # passa de 28 °C e liga a ventilação
dart run tools/simulador_esp32.dart --cenario seco     # solo seca rápido e liga a bomba
dart run tools/simulador_esp32.dart --sem-envio        # só no terminal, sem tocar no banco
```

No terminal dá para digitar os mesmos comandos do Monitor Serial (`MANUAL`, `BOMBA ON`...) e os de simulação:

| Comando | Efeito |
| --- | --- |
| `SIM QUENTE` / `SIM SECO` / `SIM NORMAL` | troca o cenário sem reiniciar |
| `SIM FALHA DHT` / `SIM FALHA SOLO` | envia o alerta de falha do sensor |
| `SIM SENSORES OK` | volta os sensores ao normal |
| `SIM PAUSA` / `SIM VOLTA` | corta e devolve o "Wi-Fi" (o app mostra SEM SINAL) |

Não rode o simulador com a placa ligada no mesmo banco: os dois gravariam leituras e disputariam os comandos.

## Comandos do firmware

Envie os comandos pelo Monitor Serial (com terminação de linha) ou pela coluna `comando` da tabela `comandos`. O ESP32 lê a mesma sintaxe nos dois lugares.

| Comando | Efeito |
| --- | --- |
| `STATUS` | Mostra sensores e estados dos atuadores. |
| `CALIBRAR` | Mostra mínimo, média e máximo do ADC bruto do solo e do LDR (32 amostras). |
| `AUTO` / `MANUAL` | Alterna entre controle automático e manual. |
| `SEC ON` / `SEC OFF` | Ativa ou desativa o limite de 15 s e o descanso de 60 s da bomba automática. |
| `BOMBA ON` / `BOMBA OFF` | Liga ou desliga a bomba em modo manual. `BOMBA OFF` também interrompe `IRRIGAR`. |
| `VENT ON` / `VENT OFF` | Liga cooler e abre a janela a 90°, ou desliga e fecha, em modo manual. |
| `JANELA <0-180>` | Posiciona a janela sem alterar o cooler, em modo manual. |
| `IRRIGAR` | Liga a bomba por até 3 s; respeita o descanso de 60 s e funciona nos dois modos. |
| `VENTMAX ON` / `VENTMAX OFF` | Liga cooler e abre a janela a 180°, ou desliga e fecha, nos dois modos. Em AUTO, a ventilação normal retoma após `VENTMAX OFF`. |
| `ECO ON` / `ECO OFF` | Reduz envios de 10 s para 30 s, fecha a janela e suspende irrigação enquanto a umidade do solo for 20% ou mais. |
| `AJUDA` | Lista os comandos no Monitor Serial. |

Em `ECO ON`, comandos que abririam a janela são recusados. A irrigação continua permitida quando o solo está abaixo de 20%. Cada leitura enviada inclui `anguloJanela`, `irrigacaoRapida`, `ventilacaoMaxima` e `modoEconomico`.

## Comandos por voz

No app, o botão de microfone da aba **Controles** abre a tela de voz. A frase reconhecida (em pt-BR) vira um dos comandos acima e é gravada na tabela `comandos`. Maiúsculas, acentos e pontuação não importam, e o verbo pode vir em qualquer forma da lista (`liga`, `ligar`, `ligue`…).

| Frase (exemplos) | Comando enviado |
| --- | --- |
| "liga a bomba", "ativar bomba" | `BOMBA ON` |
| "desliga a bomba", "para a bomba" | `BOMBA OFF` |
| "ativar ventilação", "liga o cooler" | `VENT ON` |
| "desativar ventilação", "desliga o cooler" | `VENT OFF` |
| "ventilação máxima", "liga a ventilação no máximo" | `VENTMAX ON` |
| "desliga a ventilação máxima" | `VENTMAX OFF` |
| "abrir janela", "abre a janela" | `JANELA 90` |
| "fechar janela", "fecha a janela" | `JANELA 0` |
| "irrigar", "irriga" | `IRRIGAR` |
| "modo automático", "desativar modo manual" | `AUTO` |
| "modo manual", "desativar modo automático" | `MANUAL` |
| "modo econômico", "ativar economia" | `ECO ON` |
| "desativar modo econômico" | `ECO OFF` |
| "ligar segurança" / "desligar segurança" | `SEC ON` / `SEC OFF` |
| "status", "estado da estufa" | `STATUS` |

Palavras reconhecidas:

- **Ligar:** liga, ligar, ligue, ativa, ativar, ative, abre, abrir, abra, aciona, acionar, acione.
- **Desligar:** desliga, desligar, desligue, desativa, desativar, desative, fecha, fechar, feche, parar, pare e "para" no início da frase.
- **Alvos:** bomba; ventilação, ventilador, ventoinha, cooler (+ máxima, máximo, total); janela; irrigar, irriga, irrigue, irrigação; automático, automática, auto; manual; eco, econômico, economia; segurança; status, estado.

Bomba, ventilação, janela e segurança precisam de um verbo. Frases com dois alvos ("liga a bomba e a ventilação") ou com "liga" e "desliga" juntos não são reconhecidas, para não enviar o comando errado. Se a estufa estiver em AUTO e o comando só funcionar em MANUAL (bomba, ventilação e janela), o app envia `MANUAL` antes e avisa na tela.

## Calibração dos sensores

O ADC do ESP32 tem 12 bits (0 a 4095), então os valores herdados do Arduino UNO (0 a 1023) não servem. O firmware converte a leitura bruta em porcentagem com `map()` entre dois pontos de referência, definidos no início do `mini-estufa-esp32.ino`:

```
ADC  SOLO_SECO ───────────────── SOLO_UMIDO
 %       0 %                       100 %
```

Com a estufa montada e o Monitor Serial aberto (115200 baud), envie `CALIBRAR` em cada situação abaixo e anote a **média**:

1. **Solo seco**: sensor no ar, limpo e seco → `SOLO_SECO`.
2. **Solo úmido**: sensor no copo d'água até a linha de imersão (ou na terra recém-regada) → `SOLO_UMIDO`.
3. **LDR no escuro**: LDR tapado com o dedo ou fita → `LDR_ESCURO`.
4. **LDR na luz**: lanterna do celular perto do LDR (ou a luz que a estufa recebe de dia) → `LDR_CLARO`.

Copie os valores para os `#define` e grave o firmware de novo. A ordem não importa: se o seu circuito der ADC maior no escuro, `LDR_ESCURO` fica maior que `LDR_CLARO` e o `map()` inverte sozinho. Confira com `STATUS` que o solo seco marca perto de 0 % e o úmido perto de 100 %.

Se o mínimo e o máximo de uma mesma medição ficarem muito distantes (centenas de unidades), o fio está com mau contato ou ruído: revise a fiação antes de anotar.

### Valores medidos

| Constante | Situação | ADC (média) | Data |
| --- | --- | --- | --- |
| `SOLO_SECO` | sensor no ar | _a medir_ | |
| `SOLO_UMIDO` | sensor na água | _a medir_ | |
| `LDR_ESCURO` | LDR tapado | _a medir_ | |
| `LDR_CLARO` | LDR com lanterna | _a medir_ | |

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
