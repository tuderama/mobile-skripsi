class IaqiCalculator {
  /// Breakpoint table format: [iHi, iLo, bpHi, bpLo]
  static const _breakpointsCo = [
    [100, 81,  1.7,  0.0 ],
    [80,  61,  8.7,  1.8 ],
    [60,  41,  10.0, 8.8 ],
    [40,  21,  15.0, 10.1],
    [20,  0,   30.0, 15.1],
  ];

  static const _breakpointsPm25 = [
    [100, 81,  20.0,  0.0 ],
    [80,  61,  50.0,  21.0],
    [60,  41,  90.0,  51.0],
    [40,  21,  140.0, 91.0],
    [20,  0,   200.0, 141.0],
  ];

  /// Rumus: Ip = ((IHi - ILo) / (BPHi - BPLo)) × (Cp - BPLo) + ILo
  static int _calculate(double cp, List<List<num>> breakpoints) {
    for (final bp in breakpoints) {
      final iHi  = bp[0].toDouble();
      final iLo  = bp[1].toDouble();
      final bpHi = bp[2].toDouble();
      final bpLo = bp[3].toDouble();

      if (cp >= bpLo && cp <= bpHi) {
        final ip = ((iHi - iLo) / (bpHi - bpLo)) * (cp - bpLo) + iLo;
        return ip.round();
      }
    }
    // Jika melebihi semua breakpoint → Severely Polluted
    return 0;
  }

  static int calculateCo(double co)     => _calculate(co,   _breakpointsCo);
  static int calculatePm25(double pm25) => _calculate(pm25, _breakpointsPm25);

  /// IAQI Final = MIN(IAQI_CO, IAQI_PM2.5)
  static int calculateFinal(int iaqiCo, int iaqiPm25) {
    return iaqiCo < iaqiPm25 ? iaqiCo : iaqiPm25;
  }

  static String getLabel(int iaqi) {
    if (iaqi >= 81) return 'Good';
    if (iaqi >= 61) return 'Moderate';
    if (iaqi >= 41) return 'Polluted';
    if (iaqi >= 21) return 'Very Polluted';
    return 'Severely Polluted';
  }

  static bool isGood(int iaqi) => iaqi >= 81;
}