# APRICITY Concrete Nominal Mix Determinator

An offline-ready Flutter Android app for determining **IS 456 concrete nominal mix ratios** and **water/cement (W/C) ratio** on construction sites — using **50 kg cement bag-to-pan calibration**.

## Download Android APK

Download the latest signed release build directly from the **Releases** page on GitHub (`APRICITY-Concrete-Nominal-Mix-Determinator-v1.1.1.apk`), open it on your Android device, and install.

## Key Feature: Bag-to-Pan Batching

On site, workers pour whole or half **50 kg cement bags** into the mixer while measuring sand and coarse aggregate in **pans** (volume units):

1. Set how many measuring pans equal **1 bag (50 kg)** of cement (e.g., `3` pans → `1 pan ≈ 16.67 kg`).
2. Count **Cement** in **BAGS** (not pans).
3. Count **Sand** and **Coarse Aggregate** in **PANS**.

### Formula

- `Cement Weight (kg) = Cement Bags × 50`
- `Cement Volume (pans) = Cement Bags × Pans per Bag`
- `W/C Ratio = Water (kg) ÷ Cement (kg)` (with `1 lit = 1 kg` and `1 m³ = 1000 kg`)
- `Mix Ratio = 1 : (Sand pans ÷ Cement pans) : (Aggregate pans ÷ Cement pans)`

**Example (`1 bag = 3 pans`):** `1 bag` cement + `4.5 pans` sand + `9 pans` aggregate + `25 lit` water → `1 : 1.5 : 3` (**M20**), W/C **`0.50`**.

## Features

- **Mix Calc Tab:** Site & structural part fields, water unit switcher (`lit` / `m³`), bag-to-pan calibration with `[1]–[5]` quick chips, glove-friendly counter cards with haptic feedback and `±0.5` / `+2` shortcuts, live ratio preview strip, **Site Concrete Photo** capture (Camera or Gallery), auto-reset toggle, and animated color-coded W/C ratio gauge.
- **Reference Tab:** IS 456 nominal mix table (`M25`–`M5`) with exact/between-grade highlighting and dynamic per-bag pan targets (`0.5`, `1`, or `2` bags).
- **History Tab:** Persistent on-device batch log with recorded **concrete photo thumbnails**, full-screen pinch-to-zoom viewer, add/update photo for past batches, **Share w/ Photo** for WhatsApp/email reporting, summary KPIs, search/filter, individual delete (cleans up photo files), and **UTF-8 BOM CSV export** (includes `Photo File` column).
- **100% Offline:** Zero network dependencies at site.

## Build & Test

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

---

*Aaron • Concrete Mix Engineering Utility*
