import '../common/issue_code.dart';

// Deutsche Steuernummer: ELSTER-Format (13 Ziffern) und die Landesformate.
//
// Quelle fuer Aufbau, Formatregeln und Pruefziffernverfahren:
// Bayerisches Landesamt fuer Steuern, "Pruefung der Steuer- und
// Steueridentifikationsnummer sowie der Ordnungskriterien bei der Grundsteuer",
// Stand 02.09.2026, Kapitel 3 bis 7:
// https://download.elster.de/download/schnittstellen/Pruefung_der_Steuer_und_Steueridentifikatsnummer.pdf
//
// ELSTER-Format: FFFF 0 BBB UUUU P (NRW: FFFF 0 BBBB UUU P) -- vierstellige
// Bundesfinanzamtsnummer, die Null als Formatschluessel, Bezirk, Unterscheidungs-
// nummer, eine Pruefziffer. Die Landesformate (FF/BBB/UUUUP usw.) lassen den
// Landesteil der Bundesfinanzamtsnummer weg; er kommt aus dem Bundesland.
//
// Nicht geprueft wird, ob die Bundesfinanzamtsnummer ein existierendes
// Finanzamt ist (ELSTER fuehrt dafuer eine eigene Liste).

/// Ergebnis von [validateDe]: entweder die 13-stellige Form samt Bundesland
/// oder ein Fehler.
class DeResult {
  const DeResult.ok(String this.elster13, String this.state)
      : code = null,
        message = null;
  const DeResult.bad(IssueCode this.code, String this.message)
      : elster13 = null,
        state = null;

  final String? elster13;
  final String? state;
  final IssueCode? code;
  final String? message;
}

// Landesteil der Bundesfinanzamtsnummer (Tabelle 4-1 und Kapitel 3).
const Map<String, String> _prefix = {
  'BW': '28',
  'BY': '9',
  'BE': '11',
  'BB': '3',
  'HB': '24',
  'HH': '22',
  'HE': '26',
  'MV': '4',
  'NI': '23',
  'NW': '5',
  'RP': '27',
  'SL': '1',
  'SN': '3',
  'ST': '3',
  'SH': '21',
  'TH': '4',
};

// Bundesland aus den ersten Ziffern der Bundesfinanzamtsnummer.
String? _stateOfElster(String d) {
  if (d[0] == '5') return 'NW';
  if (d[0] == '9') return 'BY';
  return switch (d.substring(0, 2)) {
    '10' => 'SL',
    '11' => 'BE',
    '21' => 'SH',
    '22' => 'HH',
    '23' => 'NI',
    '24' => 'HB',
    '26' => 'HE',
    '27' => 'RP',
    '28' => 'BW',
    '30' => 'BB',
    '31' => 'ST',
    '32' => 'SN',
    '40' => 'MV',
    '41' => 'TH',
    _ => null,
  };
}

// Laender des bayerischen Programmierverbundes: Bezirk nie unter 100.
const Set<String> _bayernVerbund = {'BY', 'BB', 'MV', 'SL', 'SN', 'ST', 'TH'};

// Faktoren je Stelle 1..12 des ELSTER-Formats (Tabelle in 6.6.3 / 7.2).
const List<int> _fBayern = [0, 5, 4, 3, 0, 2, 7, 6, 5, 4, 3, 2];
const List<int> _fBremen = [0, 0, 4, 3, 0, 2, 7, 6, 5, 4, 3, 2];
const List<int> _fNiedersachsen = [0, 0, 2, 9, 0, 8, 7, 6, 5, 4, 3, 2];
const List<int> _fNrw = [0, 3, 2, 1, 0, 7, 6, 5, 4, 3, 2, 1];
const List<int> _fBerlinA = [0, 0, 0, 0, 0, 7, 6, 5, 8, 4, 3, 2];
const List<int> _fBerlinB = _fNiedersachsen;
const List<int> _fRp = [0, 0, 1, 2, 0, 1, 2, 1, 2, 1, 2, 1];
const List<int> _s2er = [0, 0, 9, 8, 0, 7, 6, 5, 4, 3, 2, 1];
const List<int> _f2er = [0, 0, 512, 256, 0, 128, 64, 32, 16, 8, 4, 2];

int _digitSum(int n) {
  var s = 0;
  for (var x = n; x > 0; x ~/= 10) {
    s += x % 10;
  }
  return s;
}

int _digit(String d, int i) => d.codeUnitAt(i) - 0x30;

// 11er-Verfahren (6.6): ausser NRW ist P = Abstand zum naechsten Vielfachen
// von 11, in NRW der Rest. 10 kommt bei gueltigen Nummern nicht vor (6.1).
int _pruefziffer11(String d, List<int> f, {required bool nrw}) {
  var s = 0;
  for (var i = 0; i < 12; i++) {
    s += _digit(d, i) * f[i];
  }
  return nrw ? s % 11 : (11 - (s % 11)) % 11;
}

// 2er-Verfahren (6.5): BW, HE, SH.
int _pruefziffer2er(String d) {
  var s = 0;
  for (var i = 0; i < 12; i++) {
    var q = _digitSum(((_digit(d, i) + _s2er[i]) % 10) * _f2er[i]);
    while (q > 9) {
      q = _digitSum(q);
    }
    s += q;
  }
  return (10 - (s % 10)) % 10;
}

// Modifiziertes 11er-Verfahren (6.4): Rheinland-Pfalz. Die Pruefziffer ist
// die Differenz zur "naechst hoeheren durch 10 teilbaren Zahl". Ist die Summe
// selbst durch 10 teilbar, ergibt das woertlich 10; nach 6.1 (mehrstellige
// Pruefziffer) wird eine solche Nummer nicht vergeben, sie ist also ungueltig.
// Eine Sonderregel P = 0 steht nur beim 2er-Verfahren (6.5), nicht hier.
int _pruefzifferRp(String d) {
  var s = 0;
  for (var i = 0; i < 12; i++) {
    var p = _digit(d, i) * _fRp[i];
    if (p >= 10) p = (p % 10) + 1;
    s += p;
  }
  return 10 - (s % 10);
}

// Berlin (7.2): je Bundesfinanzamtsnummer Verfahren A oder B, teils nach
// Bezirk. Ausnahmebereiche (von, bis) gelten fuer das jeweils andere Verfahren.
const List<List<int>> _bis693 = [
  [201, 693]
];
const Map<String, (String, List<List<int>>)> _berlin = {
  '1113': ('A', _bis693),
  '1114': ('A', _bis693),
  '1115': ('B', []),
  '1116': (
    'A',
    [
      [1, 29],
      [201, 693],
      [875, 899]
    ]
  ),
  '1117': ('A', _bis693),
  '1118': ('B', []),
  '1119': (
    'A',
    [
      [201, 639],
      [680, 680],
      [684, 684]
    ]
  ),
  '1120': ('A', _bis693),
  '1121': ('A', _bis693),
  '1123': ('A', _bis693),
  '1124': ('A', _bis693),
  '1125': ('A', _bis693),
  '1127': ('A', []),
  '1129': ('A', []),
  '1130': ('A', []),
  '1131': ('B', []),
  '1132': ('B', []),
  '1133': ('B', []),
  '1134': ('B', []),
  '1135': ('B', []),
  '1136': ('B', []),
  '1137': ('B', []),
  '1138': ('B', []),
  '1194': ('B', []),
  '1195': ('B', []),
  '1196': ('B', []),
  '1197': ('B', []),
  '1198': ('B', []),
};

// Erlaubte Pruefziffern; zwei, wenn die Berlin-Tabelle der Quelle (7.2) die
// Bundesfinanzamtsnummer nicht kennt: dann gilt Verfahren A oder B (nie zu
// Unrecht ablehnen).
List<int> _pruefziffern(String d, String state) {
  switch (state) {
    case 'BW':
    case 'HE':
    case 'SH':
      return [_pruefziffer2er(d)];
    case 'RP':
      return [_pruefzifferRp(d)];
    case 'NW':
      return [_pruefziffer11(d, _fNrw, nrw: true)];
    case 'HB':
    case 'HH':
      return [_pruefziffer11(d, _fBremen, nrw: false)];
    case 'NI':
      return [_pruefziffer11(d, _fNiedersachsen, nrw: false)];
    case 'BE':
      final a = _pruefziffer11(d, _fBerlinA, nrw: false);
      final b = _pruefziffer11(d, _fBerlinB, nrw: false);
      final e = _berlin[d.substring(0, 4)];
      if (e == null) return [a, b];
      final bezirk = int.parse(d.substring(5, 8));
      final inB = e.$2.any((r) => bezirk >= r[0] && bezirk <= r[1]);
      return ((e.$1 == 'B') != inB) ? [b] : [a];
    default:
      return [_pruefziffer11(d, _fBayern, nrw: false)];
  }
}

/// Prueft die Eingabe (Trenner schon entfernt, nur Ziffern). [state] ist das
/// Kuerzel des Bundeslands (ISO 3166-2:DE ohne "DE-"); bei 13 Ziffern darf es
/// fehlen, bei den Landesformaten ist es Pflicht.
DeResult validateDe(String compact, String? state) {
  String? st;
  if (state != null) {
    final up = state.toUpperCase();
    if (!_prefix.containsKey(up)) {
      return const DeResult.bad(
          IssueCode.taxNumberBadFormat, 'Unknown German state.');
    }
    st = up;
  }
  String d;
  if (compact.length == 13) {
    d = compact;
    final derived = _stateOfElster(d);
    if (derived == null) {
      return const DeResult.bad(
          IssueCode.taxNumberBadFormat, 'Unknown Finanzamt number.');
    }
    if (st != null && st != derived) {
      return const DeResult.bad(IssueCode.taxNumberBadFormat,
          'Tax number does not belong to this state.');
    }
    st = derived;
  } else {
    if (st == null) {
      return const DeResult.bad(IssueCode.taxNumberBadFormat,
          'The state is needed for the short state format.');
    }
    final prefix = _prefix[st]!;
    var body = compact;
    var expected = prefix.length == 2 ? 10 : 11;
    if (st == 'HE') {
      // Hessen druckt 0FF/BBB/UUUUP; die fuehrende Null fehlt oft.
      if (body.length == 11 && body[0] == '0') body = body.substring(1);
      expected = 10;
    }
    if (body.length != expected) {
      return DeResult.bad(IssueCode.taxNumberBadLength,
          'Tax number for $st must be $expected digits or 13 digits.');
    }
    final amtLen = prefix.length == 2 ? 2 : 3;
    d = '$prefix${body.substring(0, amtLen)}0${body.substring(amtLen)}';
  }

  if (d[4] != '0') {
    return const DeResult.bad(
        IssueCode.taxNumberBadFormat, 'The fifth digit must be 0.');
  }
  final nrw = st == 'NW';
  final bezirk = int.parse(d.substring(5, nrw ? 9 : 8));
  if (bezirk == 0 || bezirk == 998 || bezirk == 999) {
    return const DeResult.bad(
        IssueCode.taxNumberBadFormat, 'District number is not allowed.');
  }
  if (_bayernVerbund.contains(st) && bezirk < 100) {
    return const DeResult.bad(IssueCode.taxNumberBadFormat,
        'District number must be at least 100 in this state.');
  }
  if (nrw && int.parse(d.substring(9)) <= 9) {
    return const DeResult.bad(IssueCode.taxNumberBadFormat,
        'Serial number and check digit are too small.');
  }
  if (!_pruefziffern(d, st).contains(_digit(d, 12))) {
    return const DeResult.bad(
        IssueCode.taxNumberBadChecksum, 'Tax number check digit is wrong.');
  }
  return DeResult.ok(d, st);
}

/// Landesformat mit Schraegstrichen: FF/BBB/UUUUP, FFF/BBB/UUUUP, in Hessen
/// 0FF/BBB/UUUUP, in NRW FFF/BBBB/UUUP.
String formatDe(String elster13, String state) {
  final plen = _prefix[state]!.length;
  final amtLen = plen == 2 ? 2 : 3;
  final amt = elster13.substring(plen, plen + amtLen);
  final rest = elster13.substring(5);
  final bLen = state == 'NW' ? 4 : 3;
  return '${state == 'HE' ? '0' : ''}$amt/${rest.substring(0, bLen)}/${rest.substring(bLen)}';
}
