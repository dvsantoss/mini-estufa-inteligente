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

#include <Wire.h>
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

/* --------------- CALIBRACAO DO SOLO ------------------
   RECALIBRE NO ESP32! Os valores do UNO nao servem.
   Meca o ADC com o sensor no ar e dentro da agua
   (o comando STATUS mostra a leitura bruta).            */
#define SOLO_SECO     3200    // ADC do solo seco   ->   0 %
#define SOLO_UMIDO    1400    // ADC do solo umido  -> 100 %

/* ---------------- LIMIARES DA AUTOMACAO -------------- */
#define LIMITE_SECO     35    // % abaixo disso: solo seco
#define LIMITE_UMIDO    60    // % acima disso: solo umido
#define TEMP_ALTA     28.0    // C acima disso: ventila
#define TEMP_NORMAL   26.0    // C abaixo disso: fecha

/* ------------- SEGURANCA DA BOMBA (SEC ON) ----------- */
#define TEMPO_MAX_BOMBA  15000   // 15 s ligada no maximo
#define TEMPO_DESCANSO   60000   // 60 s antes de religar

/* ------------------- TEMPORIZACAO -------------------- */
#define INTERVALO_SENSORES 2000
#define INTERVALO_LCD      3000

/* --------------- POSICOES DA JANELA ------------------ */
#define JANELA_FECHADA   0
#define JANELA_ABERTA   90

/* -------------------- OBJETOS ------------------------ */
LiquidCrystal_I2C lcd(0x27, 16, 2);
DHT dht(PIN_DHT, TIPO_DHT);
Servo s;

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
  s.write(JANELA_FECHADA);

  dht.begin();

  Wire.begin(PIN_SDA, PIN_SCL);
  lcd.init();
  lcd.backlight();
  lcd.clear();
  lcd.print("Miniestufa");
  lcd.setCursor(0, 1);
  lcd.print("Inteligente");

  mostrarAjuda();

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

  protecaoBomba();                   // vale nos dois modos

  if (millis() - tempoLcd >= INTERVALO_LCD) {
    tempoLcd = millis();
    atualizarLcd();                  // telas alternadas
  }

#if USA_WIFI
  manterWifi();
  processarComandosRemotos();
  if (millis() - tempoEnvio >= INTERVALO_ENVIO) {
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
  umidadeSolo = map(leituraSolo, SOLO_SECO, SOLO_UMIDO, 0, 100);
  umidadeSolo = constrain(umidadeSolo, 0, 100);

  // luminosidade: ADC -> porcentagem
  leituraLdr = analogRead(LDR);
  luminosidade = map(leituraLdr, 0, ADC_MAX, 0, 100);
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

  if (segurancaOn) {

    if (!bombaLigada && umidadeSolo < LIMITE_SECO) {
      if (tempoDesligouBomba == 0 ||
          millis() - tempoDesligouBomba >= TEMPO_DESCANSO) {
        Serial.println("[AUTO] Solo seco -> bomba ligada");
        ligarBomba();
      }
    }
    else if (bombaLigada && umidadeSolo >= LIMITE_UMIDO) {
      Serial.println("[AUTO] Solo umido -> bomba desligada");
      desligarBomba();
    }

  } else {

    if (!bombaLigada && umidadeSolo < LIMITE_SECO) {
      Serial.println("[AUTO/SEC OFF] Solo seco -> bomba ligada");
      ligarBomba();                  // religa na hora, sem descanso
    }
    else if (bombaLigada && umidadeSolo >= LIMITE_SECO) {
      Serial.println("[AUTO/SEC OFF] Solo umido -> bomba desligada");
      desligarBomba();               // para assim que ficar umido
    }
  }
}

/* Tempo maximo da bomba - so vale com SEC ON */
void protecaoBomba() {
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
  if (!ventilando && temperatura >= TEMP_ALTA) {
    Serial.println("[AUTO] Temperatura alta -> cooler ON + janela aberta");
    ligarVentilacao();
  }
  else if (ventilando && temperatura <= TEMP_NORMAL) {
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
  tempoDesligouBomba = millis();
}

void ligarVentilacao() {
  if (ventilando) return;
  digitalWrite(VENTOINHA, RELE_ON);
  s.write(JANELA_ABERTA);
  ventilando = true;
}

void desligarVentilacao() {
  if (!ventilando) return;
  digitalWrite(VENTOINHA, RELE_OFF);
  s.write(JANELA_FECHADA);
  ventilando = false;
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
  else if (cmd == "AUTO") {
    modoAuto = true;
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
    ligarBomba();
    Serial.println(">> Bomba LIGADA (manual)");
  }
  else if (cmd == "BOMBA OFF") {
    if (modoAuto) { avisoModo(); return; }
    desligarBomba();
    Serial.println(">> Bomba DESLIGADA (manual)");
  }
  else if (cmd == "VENT ON") {
    if (modoAuto) { avisoModo(); return; }
    ligarVentilacao();
    Serial.println(">> Cooler LIGADO e janela ABERTA (manual)");
  }
  else if (cmd == "VENT OFF") {
    if (modoAuto) { avisoModo(); return; }
    desligarVentilacao();
    Serial.println(">> Cooler DESLIGADO e janela FECHADA (manual)");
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
  Serial.print(umidadeSolo);
  Serial.print(" % (ADC ");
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
  if (ventilando) Serial.println("ABERTA");
  else            Serial.println("FECHADA");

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

void mostrarAjuda() {
  Serial.println();
  Serial.println("===== MINIESTUFA INTELIGENTE (ESP32) =====");
  Serial.println("STATUS     - leituras dos sensores");
  Serial.println("BOMBA ON   - liga a bomba");
  Serial.println("BOMBA OFF  - desliga a bomba");
  Serial.println("VENT ON    - liga o cooler e abre a janela");
  Serial.println("VENT OFF   - desliga o cooler e fecha a janela");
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
    lcd.print(umidadeSolo);
    lcd.print(" %  ");
    if (umidadeSolo < LIMITE_SECO) lcd.print("SECO");
    else                           lcd.print("OK");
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
  json += "\"temperatura\":" + String(temperatura, 1) + ",";
  json += "\"umidadeAr\":" + String(umidadeAr, 1) + ",";
  json += "\"umidadeSolo\":" + String(umidadeSolo) + ",";
  json += "\"luminosidade\":" + String(luminosidade) + ",";
  json += "\"bomba\":" + String(bombaLigada ? "true" : "false") + ",";
  json += "\"cooler\":" + String(ventilando ? "true" : "false") + ",";
  json += "\"janela\":" + String(ventilando ? "\"aberta\"" : "\"fechada\"") + ",";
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

#endif
