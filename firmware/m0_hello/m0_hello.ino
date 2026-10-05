// M0 — board revival.
// Proves three things at once: the toolchain builds, the USB link flashes,
// and the log stream comes back. Everything after this milestone assumes it.

#include "esp_chip_info.h"

static const uint32_t BEAT_MS = 1000;
static uint32_t beat = 0;
static uint32_t nextBeat = 0;

static void led(bool on) {
#if defined(RGB_BUILTIN)
  // Most S3 devkits have a WS2812 here, not a plain LED. Keep it dim.
  rgbLedWrite(RGB_BUILTIN, on ? 8 : 0, on ? 3 : 0, on ? 0 : 0);
#elif defined(LED_BUILTIN)
  digitalWrite(LED_BUILTIN, on ? HIGH : LOW);
#endif
}

static void banner() {
  esp_chip_info_t info;
  esp_chip_info(&info);

  Serial.println();
  Serial.println("=== esp32-navigator :: M0 hello ===");
  Serial.printf("chip      : %s rev %d, %d core(s)\n",
                ESP.getChipModel(), ESP.getChipRevision(), info.cores);
  Serial.printf("cpu       : %u MHz\n", (unsigned)getCpuFrequencyMhz());
  Serial.printf("flash     : %u KB\n", (unsigned)(ESP.getFlashChipSize() / 1024));
  Serial.printf("psram     : %u KB%s\n", (unsigned)(ESP.getPsramSize() / 1024),
                ESP.getPsramSize() ? "" : "  (none, or not enabled in the build flags)");
  Serial.printf("free heap : %u KB\n", (unsigned)(ESP.getFreeHeap() / 1024));
  Serial.printf("sdk       : %s\n", ESP.getSdkVersion());
  Serial.printf("built     : %s %s\n", __DATE__, __TIME__);
  Serial.println("===================================");
}

void setup() {
  Serial.begin(115200);

  // Native USB enumerates only once the host opens the port — without this the
  // banner is printed into the void and you see nothing but heartbeats.
  uint32_t t0 = millis();
  while (!Serial && millis() - t0 < 3000) {
    delay(10);
  }

#if !defined(RGB_BUILTIN) && defined(LED_BUILTIN)
  pinMode(LED_BUILTIN, OUTPUT);
#endif

  banner();
}

void loop() {
  if ((int32_t)(millis() - nextBeat) < 0) {
    return;
  }
  nextBeat = millis() + BEAT_MS;

  beat++;
  led(beat % 2);
  Serial.printf("[%8lu ms] beat %lu  heap %u KB\n",
                (unsigned long)millis(), (unsigned long)beat,
                (unsigned)(ESP.getFreeHeap() / 1024));
}
