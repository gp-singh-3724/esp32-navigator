# ESP32 Offline Navigator — Project Plan

*Living document — edit freely, we iterate here.*
*Started 2026-08-07. Goal: learn hardware-level programming by building a portable offline GPS navigator from scratch parts.*

## Decisions locked

| Decision | Choice | Why |
|---|---|---|
| Hardware path | Scratch build (no T-Deck) | Maximum hardware learning |
| Map coverage | Home city + trip regions, swapped via SD | Small data, fast pipeline |
| Must-have features | On-device A* routing; follow planned GPX routes | Moving map is the implicit substrate for both |
| Deferred | Track recording, multi-day battery, enclosure, sunlight-readable display | v2+ |
| Toolchain | PlatformIO (VS Code) on macOS, Arduino framework first, ESP-IDF later | Painless on Apple Silicon |

## Bill of materials (POC budget)

**Step zero — costs nothing:** try to resurrect the ESP32 already on hand. Test with a known-good USB-C data cable (charge-only cables are the #1 cause), check `ls /dev/cu.*`, install the CH34x/CP210x driver if needed. If it enumerates, the POC needs no new MCU board.

*Sourcing: India — Robu.in (single-cart, 2–4 days), Robocraze, Amazon.in. AliExpress doesn't ship to India.*

| Part | Pick | ~Cost (INR) | Notes |
|---|---|---|---|
| MCU board | **Existing ESP32 if salvageable** → ₹0. Insurance/upgrade: **ESP32-S3 DevKit N16R8** ([Robu](https://robu.in/product/esp32-s3-devkit-esp32-s3-wroom-1-n16r8/), Amazon.in "Robotism N16R8") | ₹0 / ₹700–1,000 | USB-C, native USB, 8MB PSRAM removes all framebuffer worry. Classic WROOM boards have no PSRAM — full 320×240 framebuffer (~150KB) possible but tight |
| GPS | **ATGM336H** (search Amazon.in/IndiaMART); fallback **NEO-6M** (stocked everywhere) | ₹350–600 | ATGM336H does GPS+BeiDou+GLONASS — BeiDou coverage over India is excellent. NEO-6M is GPS-only, slower fix, identical code (TinyGPSPlus), swap later costs nothing. No compass — heading from movement; fine for POC |
| Display | **2.8" ILI9341 SPI TFT, 320×240, XPT2046 resistive touch, microSD slot on back** (Robu, DNA Tech, Amazon.in HiLetgo) — verify SD slot in listing photos | ₹550–850 | The exact combo IceNav supports. One module = screen + touch (destination picking for A*) + map storage. Don't cut this one — it's the whole UI |
| microSD | Any spare card lying around, or SanDisk 8–16GB | ₹0–250 | City-scale maps + routing graph ≪ 1GB; even 4GB works |
| Power | USB power bank already owned | ₹0 | Battery/charging circuit cut from POC — power bank in pocket is portable enough for outdoor tests |
| Misc | Full-size breadboard + dupont jumpers M-M and F-M (skip buttons — touch covers UI) | ₹150–250 | |
| Cable | USB-C **data** cable (one that transfers files to a phone qualifies) | ₹0–150 | Likely the reason the existing ESP32 "didn't work" |

**Total: ~₹1,100–1,900 if the existing ESP32 revives; ~₹1,800–2,700 with the S3 board.** The S3 is worth including anyway — it de-risks both the dead-board and no-PSRAM problems for ₹700.

Deferred until the POC proves out: u-blox M10 GPS upgrade (~$15), compass, LiPo+charging, enclosure.

## Architecture

```
                    ┌────────────────────────────┐
   u-blox M10 ──────┤ UART1          ESP32-S3    │
   (NMEA 10Hz)      │                 16MB flash │
   QMC5883 ─────────┤ I2C             8MB PSRAM  │
   (compass)        │                            │
   ILI9341 TFT ─────┤ SPI2 (own CS)              │
   XPT2046 touch ───┤ SPI2 (own CS)              │
   microSD ─────────┤ SPI3 (separate host!)      │
                    │ USB-C ── Mac (flash/debug) │
                    └────────────────────────────┘
```

Key hardware lesson baked in: TFT + touch share one SPI host with separate chip-selects; SD gets the S3's second SPI host to avoid bus-contention corruption and let the display run at 40–80MHz.

### Software stack (scratch firmware)

- `TinyGPSPlus` — NMEA parsing
- `LovyanGFX` — display driver (faster than TFT_eSPI on S3, cleaner config)
- `SdFat` — SD card
- Map format: **IceNav vector format** (binary tiles from Tile-Generator) — we write our own renderer for it, but reuse the proven format + pipeline
- Routing: **IceNav routing-graph format** (0.05° subcells, pedestrian/bicycle/car profiles) + our own A* implementation, cribbing from IceNav's

### Mac-side map pipeline

1. Download region `.osm.pbf` from Geofabrik (free, city/state extracts)
2. Run **jgauchia/Tile-Generator** in a Docker Linux container (ARM64 fine; needs libosmium/GEOS/GDAL — Linux-targeted, don't port to Homebrew)
3. Validate output in its Python/Pygame viewer
4. Copy `NAVMAP/` + `ROUTE/` directories to SD card

No tile-server scraping, no OSM usage-policy issues — everything generated locally from raw OSM data.

## Milestones

Each milestone is a working checkpoint; roughly an evening-to-a-weekend each except M6.

- [ ] **M0 — Toolchain + board revival.** PlatformIO installed. Diagnose the existing ESP32: known-good data cable, `system_profiler SPUSBDataType`, CH34x/CP210x driver if its serial chip shows up. Whichever board wins: enumerates on the Mac, LED blinks, serial monitor works.
- [ ] **M1 — GPS.** Wire M10 to UART1, parse NMEA with TinyGPSPlus, print lat/lon/sats/HDOP. *Do this outdoors/at a window — cold fix takes 30s+, indoors may never lock.* Read compass over I2C.
- [ ] **M2 — Display.** LovyanGFX config for ILI9341, draw text/shapes, touch calibration.
- [ ] **M3 — Storage.** Read files from SD on second SPI host while display runs. The bus-sharing lesson lives here.
- [ ] **M4 — Moving map.** Parse IceNav vector tiles from SD, render polylines/polygons, center on GPS fix, pan/zoom. The substrate milestone — biggest rendering work.
- [ ] **M5 — Route following.** Load GPX (planned on Mac, e.g. in a web planner), draw route line over map, distance/bearing to next waypoint, off-course detection.
- [ ] **M6 — On-device routing.** Load routing subcells, implement A* over the graph, tap destination on touch screen → route drawn on map. Hardest milestone; port from IceNav's implementation as needed.
- [ ] **M7 — Portable via power bank.** Tidy the wiring so the rig survives a pocket/backpack; outdoor field test of M5+M6. (LiPo + charging circuit deferred past POC.)
- [ ] **M8 (stretch)** — Track recording to GPX, enclosure, ESP-IDF port of one subsystem to go deeper than Arduino.

## Risks / open questions

- **Sourcing:** where are we ordering from? (Affects vendor picks and shipping time.)
- **Existing ESP32 may not revive, or may lack PSRAM** — if it's a WROOM board, the M4 renderer must draw in strips instead of a full framebuffer (workable, slower). The $6–9 S3 clone is the insurance policy.
- **PSRAM + LovyanGFX config** on S3 clones needs correct build flags (`BOARD_HAS_PSRAM`, octal PSRAM mode for N16R8) — known fiddly step at M0/M2.
- **Tile-Generator on ARM64 Docker** — expected to work (standard geo libs) but unverified; verify early, at M0, not at M4.
- **IceNav is "experimental" status** — its formats may shift; pin to a release tag when we start M4.
- Escape hatch: if scratch firmware bogs down, the same hardware runs stock IceNav (our parts list matches its reference build) — useful for A/B debugging ("is it my code or my wiring?").

## Reference shelf

- [IceNav-v3](https://github.com/jgauchia/IceNav-v3) — the proven implementation on this exact hardware class
- [Tile-Generator](https://github.com/jgauchia/Tile-Generator) — map + routing-graph pipeline
- [aresta/ESP32_GPS](https://github.com/aresta/ESP32_GPS) — small readable vector-map navigator; best first read
- [aresta/OSM_Extract](https://github.com/aresta/OSM_Extract) — its companion extraction pipeline
- [lspr98/bike-computer-32](https://github.com/lspr98/bike-computer-32) — minimal reference
