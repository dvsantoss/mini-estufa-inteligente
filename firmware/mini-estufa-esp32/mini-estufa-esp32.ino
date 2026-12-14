/* ============================================================
   PROJETO: MINIESTUFA INTELIGENTE  -  ESP32 (3a Unidade)
   Microcontroladores
   ------------------------------------------------------------
   Sensores : DHT11/DHT22 (temperatura + umidade do ar),
              sensor capacitivo de umidade do solo, LDR
   Atuadores: rele da bomba, rele do cooler, servo (janela)
   Display  : LCD 16x2 I2C
   Modos    : AUTO / MANUAL  e  SEC ON / SEC OFF (bomba)
   ------------------------------------------------------------
   BIBLIOTECAS NECESSARIAS (Gerenciador de Bibliotecas):
     - LiquidCrystal I2C
     - DHT sensor library (Adafruit) + Adafruit Unified Sensor
     - ESP32Servo
   PLACA: "ESP32 Dev Module" (instalar o pacote esp32 da Espressif)
   ============================================================ */

/* ------------------------------------------------------------
   WI-FI: 0 = desligado (estufa funciona sozinha, como na 2a un.)
          1 = liga o Wi-Fi e as funcoes de IoT
   ------------------------------------------------------------ */
#define USA_WIFI 1

#define INTERVALO_ENVIO 10000      // envia os dados a cada 10 s
#define INTERVALO_CONFIG 15000     // le a tabela config a cada 15 s
#define INTERVALO_ENVIO_ECO 30000  // envia os dados a cada 30 s em ECO

#include <Wire.h>
#include <Preferences.h>           // NVS: ja vem no pacote esp32
#include <LiquidCrystal_I2C.h>
#include <DHT.h>
#include <ESP32Servo.h>
#if USA_WIFI
  #include <WiFi.h>
  #include <HTTPClient.h>
  #include <WiFiClientSecure.h>
  #include "secrets.h"  // credenciais locais; copie de secrets.example.h
#endif

#define TIPO_DHT  DHT11            // troque para DHT22 se for o caso

/* ----------------------- PINOS -----------------------
   ATENCAO: solo e LDR precisam ficar no ADC1 (GPIO 32..39),
   porque o ADC2 do ESP32 nao funciona com o Wi-Fi ligado.
   GPIO 34..39 sao SOMENTE ENTRADA (nunca use para rele).   */
#define PIN_DHT    4      // GPIO 4
#define VENTOINHA 26      // GPIO 26 - rele do cooler
#define BOMBA     27      // GPIO 27 - rele da bomba
#define SERVO     25      // GPIO 25 - servo da janela
#define SOLO      34      // GPIO 34 - ADC1 (somente entrada)
#define LDR       35      // GPIO 35 - ADC1 (somente entrada)
#define PIN_SDA   21      // LCD I2C
#define PIN_SCL   22      // LCD I2C

/* ------------------ LOGICA DO RELE -------------------
   A maioria dos modulos rele liga em nivel BAIXO.
   Se o seu liga com HIGH, inverta os dois valores.      */
#define RELE_ON       LOW
#define RELE_OFF      HIGH

/* ------------------ ADC DO ESP32 ---------------------
   12 bits: 0 a 4095 (no UNO era 0 a 1023).              */
#define ADC_MAX     4095

/* ------------ CALIBRACAO DOS SENSORES ---------------
   RECALIBRE NO ESP32! Os valores do UNO nao servem.
   Use o comando CALIBRAR em cada situacao e copie a
   media do ADC (passo a passo no README).               */
#define SOLO_SECO     3200    // ADC do solo seco   ->   0 %
#define SOLO_UMIDO    1400    // ADC do solo umido  -> 100 %
// ADC perto dos trilhos indica curto, fio solto ou leitura inutilizavel.
// Ajuste apos medir o sensor real com CALIBRAR.
#define SOLO_ADC_MIN_VALIDO 100
#define SOLO_ADC_MAX_VALIDO 4000
#define LDR_ESCURO       0    // ADC do LDR tapado  ->   0 %
#define LDR_CLARO     4095    // ADC do LDR na luz  -> 100 %
#define AMOSTRAS_CALIBRACAO 32

/* ---------------- LIMIARES DA AUTOMACAO --------------
   Os limites vem da tabela "config" (app) e ficam salvos
   na NVS. Os padroes so valem ate a primeira leitura.    */
#define PADRAO_SOLO_MIN     35    // % abaixo disso: liga a bomba
#define PADRAO_TEMP_MAX   28.0    // C acima disso: ventila
#define PADRAO_PERFIL  "Personalizado"
#define HISTERESE_SOLO      25    // desliga a bomba com solo >= min + 25 %
#define HISTERESE_TEMP     2.0    // fecha com temperatura <= max - 2 C

// faixas aceitas (iguais aos checks do supabase/schema.sql)
#define SOLO_MIN_ACEITO     10
#define SOLO_MAX_ACEITO     70
#define TEMP_MIN_ACEITO   15.0
#define TEMP_MAX_ACEITO   40.0
#define LIMITE_CRITICO  20    // % abaixo disso: irrigacao mantida em ECO

/* ------------- SEGURANCA DA BOMBA (SEC ON) ----------- */
#define TEMPO_MAX_BOMBA  15000   // 15 s ligada no maximo
#define TEMPO_DESCANSO   60000   // 60 s antes de religar
#define TEMPO_IRRIGACAO_RAPIDA 3000  // pulso de 3 s

/* ------------------- TEMPORIZACAO -------------------- */
#define INTERVALO_SENSORES 2000
#define INTERVALO_LCD      3000

/* --------------- POSICOES DA JANELA ------------------ */
#define JANELA_FECHADA   0
#define JANELA_ABERTA   90
#define JANELA_MAXIMA  180

/* -------------------- OBJETOS ------------------------ */
LiquidCrystal_I2C lcd(0x27, 16, 2);
DHT dht(PIN_DHT, TIPO_DHT);
Servo s;
Preferences prefs;

/* ------------------- VARIAVEIS ----------------------- */
float temperatura = 0.0;      // C
float umidadeAr   = 0.0;      // %
int   umidadeSolo = 0;        // %
int   leituraSolo = 0;        // ADC do solo
int   luminosidade = 0;       // %
int   leituraLdr  = 0;        // ADC do LDR

boolean modoAuto     = true;  // comandos AUTO / MANUAL
boolean segurancaOn  = true;  // comandos SEC ON / SEC OFF
boolean bombaLigada  = false;
boolean ventilando   = false;
boolean sensorTempOk = true;
boolean sensorSoloOk = false;
boolean irrigacaoRapida = false;
boolean descansoPulsoRapido = false;
boolean ventilacaoMaxima = false;
boolean modoEconomico = false;
int anguloJanela = JANELA_FECHADA;

int     limiteSoloMin    = PADRAO_SOLO_MIN;   // %
float   limiteTempMax    = PADRAO_TEMP_MAX;   // C
String  perfil           = PADRAO_PERFIL;
boolean recarregarConfig = true;  // le a config assim que tiver Wi-Fi

unsigned long tempoLigouBomba    = 0;
unsigned long tempoDesligouBomba = 0;
unsigned long tempoLeitura       = 0;
unsigned long tempoLcd           = 0;
unsigned long tempoEnvio         = 0;

int tela = 0;                 // tela atual do LCD
String comando = "";          // linha recebida pelo serial

/* ============================================================
                             SETUP
   ============================================================ */
void setup() {
  Serial.begin(115200);       // padrao do ESP32

  pinMode(BOMBA, OUTPUT);
  pinMode(VENTOINHA, OUTPUT);

  digitalWrite(BOMBA, RELE_OFF);
  digitalWrite(VENTOINHA, RELE_OFF);

  // ADC do ESP32 em 12 bits e faixa completa (0 a ~3,3 V)
  analogReadResolution(12);
  analogSetAttenuation(ADC_11db);

  // servo no ESP32 precisa da frequencia e dos limites de pulso
  s.setPeriodHertz(50);
  s.attach(SERVO, 500, 2400);
  s.write(anguloJanela);

  dht.begin();

  Wire.begin(PIN_SDA, PIN_SCL);
  lcd.init();
  lcd.backlight();
  lcd.clear();
  lcd.print("Miniestufa");
  lcd.setCursor(0, 1);
  lcd.print("Inteligente");

  mostrarAjuda();
  carregarLimites();          // ultimos limites salvos, mesmo sem Wi-Fi

#if USA_WIFI
  conectarWifi();
#endif

  delay(1500);        // unico delay: tela de abertura
  lerSensores();
}

/* ============================================================
                              LOOP
   ============================================================ */
void loop() {
  processarSerial();                 // comandos do usuario

  if (millis() - tempoLeitura >= INTERVALO_SENSORES) {
    tempoLeitura = millis();
    lerSensores();                   // leituras periodicas
  }

  if (modoAuto) {
    controlarIrrigacao();            // decide a bomba
    controlarVentilacao();           // decide cooler + janela
  }

  if (modoEconomico && bombaLigada && umidadeSolo >= LIMITE_CRITICO) {
    desligarBomba();
  }
  protecaoBomba();                   // vale nos dois modos

  if (millis() - tempoLcd >= INTERVALO_LCD) {
    tempoLcd = millis();
    atualizarLcd();                  // telas alternadas
  }

#if USA_WIFI
  manterWifi();
  processarComandosRemotos();
  lerConfig();
  if (millis() - tempoEnvio >=
      (modoEconomico ? INTERVALO_ENVIO_ECO : INTERVALO_ENVIO)) {
    tempoEnvio = millis();
    enviarDados();
  }
#endif
}

/* ============================================================
                      LEITURA DOS SENSORES
   ============================================================ */
void lerSensores() {

  float t = dht.readTemperature();
  float h = dht.readHumidity();
  if (isnan(t) || isnan(h)) {
    sensorTempOk = false;            // guarda o ultimo valor bom
  } else {
    sensorTempOk = true;
    temperatura = t;
    umidadeAr = h;
  }

  // umidade do solo: ADC -> porcentagem
  leituraSolo = analogRead(SOLO);
  sensorSoloOk = leituraSolo > SOLO_ADC_MIN_VALIDO &&
                 leituraSolo < SOLO_ADC_MAX_VALIDO;
  if (sensorSoloOk) {
    umidadeSolo = map(leituraSolo, SOLO_SECO, SOLO_UMIDO, 0, 100);
    umidadeSolo = constrain(umidadeSolo, 0, 100);
  } else if (modoAuto && bombaLigada) {
    Serial.println("[ALERTA] Falha no sensor de solo -> bomba desligada");
    desligarBomba();
  }

  // luminosidade: ADC -> porcentagem
  leituraLdr = analogRead(LDR);
  luminosidade = map(leituraLdr, LDR_ESCURO, LDR_CLARO, 0, 100);
  luminosidade = constrain(luminosidade, 0, 100);
}

/* ============================================================
                    IRRIGACAO AUTOMATICA
   ------------------------------------------------------------
   SEC ON  : liga com o solo seco, desliga com o solo umido,
             tem tempo maximo ligada e tempo de descanso.
   SEC OFF : fica ligada ate o solo ficar umido, sem tempo
             maximo; assim que secar, religa na hora.
   ============================================================ */
void controlarIrrigacao() {
  if (!sensorSoloOk) {
    if (bombaLigada) {
      Serial.println("[ALERTA] Falha no sensor de solo -> bomba desligada");
      desligarBomba();
    }
    return;
  }
  if (emDescansoPulsoRapido()) return;
  if (modoEconomico && umidadeSolo >= LIMITE_CRITICO) return;
  if (irrigacaoRapida) return;
  int limiteAtivacao = modoEconomico ? LIMITE_CRITICO : limiteSoloMin;

  if (segurancaOn) {

    if (!bombaLigada && umidadeSolo < limiteAtivacao) {
      if (tempoDesligouBomba == 0 ||
          millis() - tempoDesligouBomba >= TEMPO_DESCANSO) {
        Serial.println("[AUTO] Solo seco -> bomba ligada");
        ligarBomba();
      }
    }
    else if (bombaLigada && umidadeSolo >= limiteSoloMin + HISTERESE_SOLO) {
      Serial.println("[AUTO] Solo umido -> bomba desligada");
      desligarBomba();
    }

  } else {

    if (!bombaLigada && umidadeSolo < limiteAtivacao) {
      Serial.println("[AUTO/SEC OFF] Solo seco -> bomba ligada");
      ligarBomba();                  // religa na hora, sem descanso
    }
    else if (bombaLigada && umidadeSolo >= limiteAtivacao) {
      Serial.println("[AUTO/SEC OFF] Solo umido -> bomba desligada");
      desligarBomba();               // para assim que ficar umido
    }
  }
}

/* Pulso rapido sempre termina; limite geral depende de SEC ON */
void protecaoBomba() {
  if (irrigacaoRapida && bombaLigada &&
      millis() - tempoLigouBomba >= TEMPO_IRRIGACAO_RAPIDA) {
    Serial.println("[IRRIGAR] Pulso concluido -> bomba desligada");
    desligarBomba();
  }
  if (segurancaOn && bombaLigada &&
      millis() - tempoLigouBomba >= TEMPO_MAX_BOMBA) {
    Serial.println("[SEGURANCA] Tempo maximo atingido -> bomba desligada");
    desligarBomba();
  }
}

/* ============================================================
                 TEMPERATURA / VENTILACAO
   ============================================================ */
void controlarVentilacao() {
  if (modoEconomico || ventilacaoMaxima) return;
  if (!ventilando && temperatura >= limiteTempMax) {
    Serial.println("[AUTO] Temperatura alta -> cooler ON + janela aberta");
    ligarVentilacao();
  }
  else if (ventilando && temperatura <= limiteTempMax - HISTERESE_TEMP) {
    Serial.println("[AUTO] Temperatura normal -> cooler OFF + janela fechada");
    desligarVentilacao();
  }
}

/* ============================================================
      ATUADORES - mudam de estado somente quando necessario
   ============================================================ */
void ligarBomba() {
  if (bombaLigada) return;
  digitalWrite(BOMBA, RELE_ON);
  bombaLigada = true;
  tempoLigouBomba = millis();
}

void desligarBomba() {
  if (!bombaLigada) return;
  digitalWrite(BOMBA, RELE_OFF);
  bombaLigada = false;
  if (irrigacaoRapida) descansoPulsoRapido = true;
  irrigacaoRapida = false;
  tempoDesligouBomba = millis();
}

bool emDescansoPulsoRapido() {
  if (!descansoPulsoRapido) return false;
  if (millis() - tempoDesligouBomba >= TEMPO_DESCANSO) {
    descansoPulsoRapido = false;
    return false;
  }
  return true;
}

void posicionarJanela(int angulo) {
  if (anguloJanela == angulo) return;
  s.write(angulo);
  anguloJanela = angulo;
}

void ligarVentilacao() {
  if (!ventilando) digitalWrite(VENTOINHA, RELE_ON);
  posicionarJanela(JANELA_ABERTA);
  ventilando = true;
  ventilacaoMaxima = false;
}

void desligarVentilacao() {
  if (ventilando) digitalWrite(VENTOINHA, RELE_OFF);
  posicionarJanela(JANELA_FECHADA);
  ventilando = false;
  ventilacaoMaxima = false;
}

/* ============================================================
         LIMITES DA AUTOMACAO - salvos na NVS (Preferences)
   ------------------------------------------------------------
   A NVS e uma area da flash que nao apaga ao reiniciar: a
   estufa volta com os ultimos limites mesmo sem internet.
   ============================================================ */
boolean limitesValidos(int soloMin, float tempMax) {
  return soloMin >= SOLO_MIN_ACEITO && soloMin <= SOLO_MAX_ACEITO &&
         tempMax >= TEMP_MIN_ACEITO && tempMax <= TEMP_MAX_ACEITO;
}

void carregarLimites() {
  prefs.begin("estufa", false);
  int   soloMin = prefs.getInt("soloMin", PADRAO_SOLO_MIN);
  float tempMax = prefs.getFloat("tempMax", PADRAO_TEMP_MAX);
  String p      = prefs.getString("perfil", PADRAO_PERFIL);
  prefs.end();

  if (limitesValidos(soloMin, tempMax)) {
    limiteSoloMin = soloMin;
    limiteTempMax = tempMax;
    perfil = p;
  }
  Serial.print("[CONFIG] Limites carregados: solo ");
  Serial.print(limiteSoloMin);
  Serial.print(" %, temperatura ");
  Serial.print(limiteTempMax, 1);
  Serial.print(" C, perfil ");
  Serial.println(perfil);
}

/* Troca os limites em uso e grava na NVS so quando mudam
   (a flash tem numero limitado de gravacoes) */
void aplicarLimites(int soloMin, float tempMax, String novoPerfil) {
  if (!limitesValidos(soloMin, tempMax)) {
    Serial.println("[CONFIG] Limites fora da faixa aceita - ignorados");
    return;
  }
  if (soloMin == limiteSoloMin && tempMax == limiteTempMax &&
      novoPerfil == perfil) return;

  limiteSoloMin = soloMin;
  limiteTempMax = tempMax;
  perfil = novoPerfil;

  prefs.begin("estufa", false);
  prefs.putInt("soloMin", soloMin);
  prefs.putFloat("tempMax", tempMax);
  prefs.putString("perfil", novoPerfil);
  prefs.end();

  Serial.print("[CONFIG] Novos limites: solo ");
  Serial.print(limiteSoloMin);
  Serial.print(" %, temperatura ");
  Serial.print(limiteTempMax, 1);
  Serial.print(" C, perfil ");
  Serial.println(perfil);
}

/* ============================================================
                    MONITOR SERIAL
   ============================================================ */
void processarSerial() {
  while (Serial.available() > 0) {
    char c = Serial.read();
    if (c == '\n' || c == '\r') {
      if (comando.length() > 0) {
        comando.trim();
        comando.toUpperCase();
        interpretarComando(comando);
        comando = "";
      }
    } else {
      comando += c;
      if (comando.length() > 18) comando = "";
    }
  }
}

/* Usada tanto pelo Monitor Serial quanto pelo aplicativo */
void interpretarComando(String cmd) {

  if (cmd == "STATUS") {
    imprimirStatus();
  }
  else if (cmd == "CALIBRAR") {
    imprimirCalibracao();
  }
  else if (cmd == "AUTO") {
    modoAuto = true;
    recarregarConfig = true;         // o app salva a config e manda AUTO
    ventilacaoMaxima = false;
    if (ventilando) posicionarJanela(JANELA_ABERTA);
    else posicionarJanela(JANELA_FECHADA);
    Serial.println(">> Modo AUTOMATICO ativado");
  }
  else if (cmd == "MANUAL") {
    modoAuto = false;
    Serial.println(">> Modo MANUAL ativado");
  }
  else if (cmd == "SEC ON") {
    segurancaOn = true;
    Serial.println(">> Seguranca da bomba LIGADA");
    Serial.println("   Tempo maximo 15 s, descanso 60 s, desliga com solo umido");
  }
  else if (cmd == "SEC OFF") {
    segurancaOn = false;
    Serial.println(">> Seguranca da bomba DESLIGADA");
    Serial.println("   Fica ligada ate o solo ficar umido e religa ao secar");
  }
  else if (cmd == "BOMBA ON") {
    if (modoAuto) { avisoModo(); return; }
    if (emDescansoPulsoRapido()) {
      Serial.println("!! Ignorado: bomba em descanso apos IRRIGAR.");
      return;
    }
    if (modoEconomico && umidadeSolo >= LIMITE_CRITICO) {
      Serial.println("!! Ignorado: irrigacao nao critica suspensa em ECO.");
      return;
    }
    if (irrigacaoRapida) {
      Serial.println("!! Aguarde o fim da irrigacao rapida.");
      return;
    }
    ligarBomba();
    Serial.println(">> Bomba LIGADA (manual)");
  }
  else if (cmd == "BOMBA OFF") {
    if (modoAuto && !irrigacaoRapida) { avisoModo(); return; }
    desligarBomba();
    Serial.println(">> Bomba DESLIGADA");
  }
  else if (cmd == "IRRIGAR") {
    if (modoAuto && !sensorSoloOk) {
      Serial.println("!! Ignorado: falha no sensor de solo.");
      return;
    }
    if (modoEconomico && umidadeSolo >= LIMITE_CRITICO) {
      Serial.println("!! Ignorado: irrigacao nao critica suspensa em ECO.");
      return;
    }
    if (bombaLigada) {
      Serial.println("!! Ignorado: bomba ja esta ligada.");
      return;
    }
    if (emDescansoPulsoRapido() ||
        (tempoDesligouBomba != 0 &&
         millis() - tempoDesligouBomba < TEMPO_DESCANSO)) {
      Serial.println("!! Ignorado: bomba em descanso.");
      return;
    }
    ligarBomba();
    irrigacaoRapida = true;
    Serial.println(">> Irrigacao rapida iniciada (3 s)");
  }
  else if (cmd == "VENT ON") {
    if (modoAuto) { avisoModo(); return; }
    if (modoEconomico) {
      Serial.println("!! Ignorado: desative ECO para abrir a janela.");
      return;
    }
    ligarVentilacao();
    Serial.println(">> Cooler LIGADO e janela ABERTA (manual)");
  }
  else if (cmd == "VENT OFF") {
    if (modoAuto) { avisoModo(); return; }
    desligarVentilacao();
    Serial.println(">> Cooler DESLIGADO e janela FECHADA (manual)");
  }
  else if (cmd.startsWith("JANELA ")) {
    if (modoAuto) { avisoModo(); return; }
    if (modoEconomico) {
      Serial.println("!! Ignorado: desative ECO para abrir a janela.");
      return;
    }
    String valor = cmd.substring(7);
    if (valor.length() == 0 || valor.length() > 3) {
      Serial.println("!! Use JANELA com angulo de 0 a 180.");
      return;
    }
    for (unsigned int i = 0; i < valor.length(); i++) {
      if (valor[i] < '0' || valor[i] > '9') {
        Serial.println("!! Use JANELA com angulo de 0 a 180.");
        return;
      }
    }
    int angulo = valor.toInt();
    if (angulo > JANELA_MAXIMA) {
      Serial.println("!! Use JANELA com angulo de 0 a 180.");
      return;
    }
    ventilacaoMaxima = false;
    posicionarJanela(angulo);
    Serial.print(">> Janela em ");
    Serial.print(anguloJanela);
    Serial.println(" graus");
  }
  else if (cmd == "VENTMAX ON") {
    if (modoEconomico) {
      Serial.println("!! Ignorado: desative ECO para ventilacao maxima.");
      return;
    }
    ligarVentilacao();
    posicionarJanela(JANELA_MAXIMA);
    ventilacaoMaxima = true;
    Serial.println(">> Ventilacao maxima LIGADA");
  }
  else if (cmd == "VENTMAX OFF") {
    desligarVentilacao();
    Serial.println(">> Ventilacao maxima DESLIGADA");
  }
  else if (cmd == "ECO ON") {
    modoEconomico = true;
    desligarVentilacao();
    if (bombaLigada && umidadeSolo >= LIMITE_CRITICO) desligarBomba();
    Serial.println(">> Modo economico LIGADO");
  }
  else if (cmd == "ECO OFF") {
    modoEconomico = false;
    Serial.println(">> Modo economico DESLIGADO");
  }
  else if (cmd == "AJUDA" || cmd == "HELP" || cmd == "?") {
    mostrarAjuda();
  }
  else {
    Serial.print("Comando invalido: ");
    Serial.println(cmd);
    Serial.println("Digite AJUDA para ver os comandos.");
  }
}

void avisoModo() {
  Serial.println("!! Ignorado: a estufa esta em modo AUTOMATICO.");
  Serial.println("   Envie MANUAL antes de controlar os atuadores.");
}

/* ============================================================
                    STATUS E AJUDA
   ============================================================ */
void imprimirStatus() {
  Serial.println("======== STATUS DA MINIESTUFA ========");

  Serial.print("Modo            : ");
  if (modoAuto) Serial.println("AUTOMATICO");
  else          Serial.println("MANUAL");

  Serial.print("Seguranca bomba : ");
  if (segurancaOn) Serial.println("SEC ON (com tempo limite)");
  else             Serial.println("SEC OFF (ate o solo umedecer)");

  Serial.print("Perfil          : ");
  Serial.println(perfil);

  Serial.print("Limite do solo  : liga < ");
  Serial.print(limiteSoloMin);
  Serial.print(" %, desliga >= ");
  Serial.print(limiteSoloMin + HISTERESE_SOLO);
  Serial.println(" %");

  Serial.print("Limite de temp. : ventila >= ");
  Serial.print(limiteTempMax, 1);
  Serial.print(" C, fecha <= ");
  Serial.print(limiteTempMax - HISTERESE_TEMP, 1);
  Serial.println(" C");

  Serial.print("Temperatura     : ");
  if (sensorTempOk) {
    Serial.print(temperatura, 1);
    Serial.println(" C");
  } else {
    Serial.println("falha na leitura do DHT");
  }

  Serial.print("Umidade do ar   : ");
  if (sensorTempOk) {
    Serial.print(umidadeAr, 1);
    Serial.println(" %");
  } else {
    Serial.println("falha na leitura do DHT");
  }

  Serial.print("Umidade do solo : ");
  if (sensorSoloOk) {
    Serial.print(umidadeSolo);
    Serial.print(" %");
  } else {
    Serial.print("falha no sensor");
  }
  Serial.print(" (ADC ");
  Serial.print(leituraSolo);
  Serial.println(")");

  Serial.print("Luminosidade    : ");
  Serial.print(luminosidade);
  Serial.print(" % (ADC ");
  Serial.print(leituraLdr);
  Serial.println(")");

  Serial.print("Bomba           : ");
  if (bombaLigada) Serial.println("LIGADA");
  else             Serial.println("DESLIGADA");

  Serial.print("Cooler          : ");
  if (ventilando) Serial.println("LIGADO");
  else            Serial.println("DESLIGADO");

  Serial.print("Janela          : ");
  Serial.print(anguloJanela);
  Serial.println(" graus");

  Serial.print("Irrigacao rapida: ");
  Serial.println(irrigacaoRapida ? "LIGADA" : "DESLIGADA");
  Serial.print("Ventilacao max.: ");
  Serial.println(ventilacaoMaxima ? "LIGADA" : "DESLIGADA");
  Serial.print("Modo economico  : ");
  Serial.println(modoEconomico ? "LIGADO" : "DESLIGADO");

#if USA_WIFI
  Serial.print("Wi-Fi           : ");
  if (WiFi.status() == WL_CONNECTED) {
    Serial.print("conectado - IP ");
    Serial.println(WiFi.localIP());
  } else {
    Serial.println("desconectado");
  }
#endif

  Serial.println("======================================");
}

// Uma leitura isolada oscila; min/media/max mostram o ruido do ADC
void imprimirLeituraBruta(const char* nome, int pino) {
  long soma = 0;
  int minimo = ADC_MAX;
  int maximo = 0;
  for (int i = 0; i < AMOSTRAS_CALIBRACAO; i++) {
    int leitura = analogRead(pino);
    soma += leitura;
    minimo = min(minimo, leitura);
    maximo = max(maximo, leitura);
    delay(20);
  }
  Serial.print(nome);
  Serial.print(": min ");
  Serial.print(minimo);
  Serial.print(" | media ");
  Serial.print(soma / AMOSTRAS_CALIBRACAO);
  Serial.print(" | max ");
  Serial.println(maximo);
}

void imprimirCalibracao() {
  Serial.println("======== CALIBRACAO (ADC 0-4095) ========");
  imprimirLeituraBruta("Solo", SOLO);
  imprimirLeituraBruta("LDR ", LDR);
  Serial.print("Atual: SOLO_SECO ");
  Serial.print(SOLO_SECO);
  Serial.print(", SOLO_UMIDO ");
  Serial.print(SOLO_UMIDO);
  Serial.print(", LDR_ESCURO ");
  Serial.print(LDR_ESCURO);
  Serial.print(", LDR_CLARO ");
  Serial.println(LDR_CLARO);
  Serial.println("=========================================");
}

void mostrarAjuda() {
  Serial.println();
  Serial.println("===== MINIESTUFA INTELIGENTE (ESP32) =====");
  Serial.println("STATUS     - leituras dos sensores");
  Serial.println("CALIBRAR   - leituras brutas do solo e do LDR");
  Serial.println("BOMBA ON   - liga a bomba");
  Serial.println("BOMBA OFF  - desliga a bomba");
  Serial.println("VENT ON    - liga o cooler e abre a janela");
  Serial.println("VENT OFF   - desliga o cooler e fecha a janela");
  Serial.println("JANELA N   - angulo de 0 a 180 (manual)");
  Serial.println("IRRIGAR    - pulso seguro de bomba por 3 s");
  Serial.println("VENTMAX ON - cooler e janela a 180 graus");
  Serial.println("VENTMAX OFF - desliga cooler e fecha janela");
  Serial.println("ECO ON/OFF - economiza envios e irrigacao");
  Serial.println("AUTO       - modo automatico");
  Serial.println("MANUAL     - modo manual");
  Serial.println("SEC ON     - bomba com tempo limite e descanso");
  Serial.println("SEC OFF    - bomba ate o solo ficar umido");
  Serial.println("(use terminacao de linha Newline)");
  Serial.println("==========================================");
}

/* ============================================================
                  LCD 16x2 I2C - telas alternadas
   ============================================================ */
void atualizarLcd() {
  lcd.clear();

  if (tela == 0) {                        // temperatura
    lcd.print("Temperatura");
    lcd.setCursor(0, 1);
    if (sensorTempOk) {
      lcd.print(temperatura, 1);
      lcd.print((char)223);
      lcd.print("C");
    } else {
      lcd.print("--.- erro DHT");
    }
  }
  else if (tela == 1) {                   // umidade do ar
    lcd.print("Umidade do ar");
    lcd.setCursor(0, 1);
    if (sensorTempOk) {
      lcd.print(umidadeAr, 1);
      lcd.print(" %");
    } else {
      lcd.print("--.- erro DHT");
    }
  }
  else if (tela == 2) {                   // umidade do solo
    lcd.print("Umidade do solo");
    lcd.setCursor(0, 1);
    if (!sensorSoloOk) {
      lcd.print("Erro sensor solo");
    } else {
      lcd.print(umidadeSolo);
      lcd.print(" %  ");
      if (umidadeSolo < limiteSoloMin) lcd.print("SECO");
      else                           lcd.print("OK");
    }
  }
  else if (tela == 3) {                   // luminosidade
    lcd.print("Luminosidade");
    lcd.setCursor(0, 1);
    lcd.print(luminosidade);
    lcd.print(" %");
  }
  else {                                  // estado geral
    if (modoAuto) lcd.print("AUTO   ");
    else          lcd.print("MANUAL ");
    if (segurancaOn) lcd.print("SEC:ON");
    else             lcd.print("SEC:OFF");
    lcd.setCursor(0, 1);
    lcd.print("B:");
    if (bombaLigada) lcd.print("ON  ");
    else             lcd.print("OFF ");
    lcd.print("V:");
    if (ventilando) lcd.print("ON");
    else            lcd.print("OFF");
  }

  tela = tela + 1;
  if (tela > 4) tela = 0;
}

/* ============================================================
   ============  PARTE DE IoT - 3a UNIDADE  ===================
   Integracao com o Supabase (credenciais em secrets.h).
   A automacao acima continua funcionando sem o Wi-Fi.
   ============================================================ */
#if USA_WIFI

/* Conecta na rede (chamada uma vez no setup) */
void conectarWifi() {
  Serial.print("Conectando em ");
  Serial.println(WIFI_SSID);

  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_SENHA);

  lcd.clear();
  lcd.print("Conectando WiFi");

  int tentativas = 0;
  while (WiFi.status() != WL_CONNECTED && tentativas < 20) {
    delay(500);
    Serial.print(".");
    tentativas = tentativas + 1;
  }
  Serial.println();

  lcd.clear();
  if (WiFi.status() == WL_CONNECTED) {
    Serial.print("Conectado! IP: ");
    Serial.println(WiFi.localIP());
    lcd.print("WiFi OK");
    lcd.setCursor(0, 1);
    lcd.print(WiFi.localIP());
  } else {
    Serial.println("Falha no Wi-Fi - seguindo em modo automatico local");
    lcd.print("WiFi falhou");
    lcd.setCursor(0, 1);
    lcd.print("Modo local");
  }
  delay(1500);
}

/* Reconecta sozinho se a rede cair (sem travar o loop) */
void manterWifi() {
  static unsigned long tempoReconexao = 0;
  if (WiFi.status() != WL_CONNECTED &&
      millis() - tempoReconexao >= 10000) {
    tempoReconexao = millis();
    Serial.println("[WIFI] Reconectando...");
    WiFi.reconnect();
  }
}

/* Monta o JSON com as leituras - pronto para o aplicativo */
String montarJson() {
  String json = "{";
  json += "\"temperatura\":" + (sensorTempOk ? String(temperatura, 1) : String("null")) + ",";
  json += "\"umidadeAr\":" + (sensorTempOk ? String(umidadeAr, 1) : String("null")) + ",";
  json += "\"umidadeSolo\":" + (sensorSoloOk ? String(umidadeSolo) : String("null")) + ",";
  json += "\"alerta\":";
  if (!sensorTempOk && !sensorSoloOk) json += "\"falha_dht_solo\",";
  else if (!sensorTempOk) json += "\"falha_dht\",";
  else if (!sensorSoloOk) json += "\"falha_solo\",";
  else json += "null,";
  json += "\"luminosidade\":" + String(luminosidade) + ",";
  json += "\"bomba\":" + String(bombaLigada ? "true" : "false") + ",";
  json += "\"cooler\":" + String(ventilando ? "true" : "false") + ",";
  json += "\"janela\":" + String(anguloJanela > 0 ? "\"aberta\"" : "\"fechada\"") + ",";
  json += "\"anguloJanela\":" + String(anguloJanela) + ",";
  json += "\"irrigacaoRapida\":" + String(irrigacaoRapida ? "true" : "false") + ",";
  json += "\"ventilacaoMaxima\":" + String(ventilacaoMaxima ? "true" : "false") + ",";
  json += "\"modoEconomico\":" + String(modoEconomico ? "true" : "false") + ",";
  json += "\"modo\":" + String(modoAuto ? "\"AUTO\"" : "\"MANUAL\"") + ",";
  json += "\"seguranca\":" + String(segurancaOn ? "true" : "false");
  json += "}";
  return json;
}

/* Envia montarJson() para a tabela "leituras" do Supabase */
void enviarDados() {
  if (WiFi.status() != WL_CONNECTED) return;
  String json = montarJson();
  Serial.print("[ENVIO] ");
  Serial.println(json);

  WiFiClientSecure client;
  client.setInsecure();  // HTTPS sem validar certificado
  HTTPClient http;
  http.begin(client, String(SUPABASE_URL) + "/rest/v1/leituras");
  http.addHeader("apikey", SUPABASE_KEY);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("Prefer", "return=minimal");

  int code = http.POST(json);
  if (code != 201) {
    Serial.print("[ENVIO] erro HTTP ");
    Serial.println(code);
    Serial.println(http.getString());
  }
  http.end();
}

/* Busca o comando pendente mais antigo em "comandos", marca como
   executado e repassa para interpretarComando() (mesmos do Serial) */
void processarComandosRemotos() {
  static unsigned long tempoConsulta = 0;
  if (WiFi.status() != WL_CONNECTED) return;
  if (millis() - tempoConsulta < 2000) return;
  tempoConsulta = millis();

  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;

  http.begin(client, String(SUPABASE_URL) +
    "/rest/v1/comandos?executado=eq.false&order=id.asc&limit=1&select=id,comando");
  http.addHeader("apikey", SUPABASE_KEY);
  int code = http.GET();
  String body = http.getString();
  http.end();
  if (code != 200) return;

  // resposta: [{"id":12,"comando":"BOMBA ON"}]  ou  []
  int i = body.indexOf("\"id\":");
  if (i < 0) return;
  long id = body.substring(i + 5).toInt();
  int c = body.indexOf("\"comando\":\"") + 11;
  String cmd = body.substring(c, body.indexOf("\"", c));

  http.begin(client, String(SUPABASE_URL) + "/rest/v1/comandos?id=eq." + String(id));
  http.addHeader("apikey", SUPABASE_KEY);
  http.addHeader("Content-Type", "application/json");
  http.sendRequest("PATCH", "{\"executado\":true}");
  http.end();

  cmd.trim();
  cmd.toUpperCase();
  Serial.print("[APP] ");
  Serial.println(cmd);
  interpretarComando(cmd);
}

/* Valor de uma chave num JSON simples: {"a":35,"b":"texto"} */
String valorJson(String json, String chave) {
  int i = json.indexOf("\"" + chave + "\":");
  if (i < 0) return "";
  i = i + chave.length() + 3;
  if (json.charAt(i) == '"') {
    i = i + 1;
    return json.substring(i, json.indexOf("\"", i));
  }
  int fim = i;
  while (fim < (int)json.length() && json.charAt(fim) != ',' &&
         json.charAt(fim) != '}') {
    fim = fim + 1;
  }
  return json.substring(i, fim);
}

/* Le a linha unica da tabela "config" a cada INTERVALO_CONFIG,
   ou na hora quando chega o comando AUTO */
void lerConfig() {
  static unsigned long tempoConfig = 0;
  if (WiFi.status() != WL_CONNECTED) return;
  if (!recarregarConfig && millis() - tempoConfig < INTERVALO_CONFIG) return;
  recarregarConfig = false;
  tempoConfig = millis();

  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;

  http.begin(client, String(SUPABASE_URL) +
    "/rest/v1/config?id=eq.1&select=limiteUmidadeSoloMin,limiteTemperaturaMax,perfil");
  http.addHeader("apikey", SUPABASE_KEY);
  int code = http.GET();
  String body = http.getString();
  http.end();
  if (code != 200) {
    Serial.print("[CONFIG] erro HTTP ");
    Serial.println(code);
    return;
  }

  // resposta: [{"limiteUmidadeSoloMin":35,"limiteTemperaturaMax":28,"perfil":"Mudas"}]
  String solo = valorJson(body, "limiteUmidadeSoloMin");
  String temp = valorJson(body, "limiteTemperaturaMax");
  if (solo == "" || temp == "") return;   // tabela vazia: segue com os atuais
  aplicarLimites(solo.toInt(), temp.toFloat(), valorJson(body, "perfil"));
}

#endif
