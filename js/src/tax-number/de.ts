import type { IssueCode } from '../common/types';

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

export type DeState =
  | 'BW' | 'BY' | 'BE' | 'BB' | 'HB' | 'HH' | 'HE' | 'MV'
  | 'NI' | 'NW' | 'RP' | 'SL' | 'SN' | 'ST' | 'SH' | 'TH';

// Landesteil der Bundesfinanzamtsnummer (Tabelle 4-1 und Kapitel 3).
const PREFIX: Readonly<Record<DeState, string>> = {
  BW: '28', BY: '9', BE: '11', BB: '3', HB: '24', HH: '22', HE: '26', MV: '4',
  NI: '23', NW: '5', RP: '27', SL: '1', SN: '3', ST: '3', SH: '21', TH: '4',
};

// Bundesland aus den ersten Ziffern der Bundesfinanzamtsnummer.
function stateOfElster(d: string): DeState | null {
  if (d[0] === '5') return 'NW';
  if (d[0] === '9') return 'BY';
  switch (d.substring(0, 2)) {
    case '10': return 'SL';
    case '11': return 'BE';
    case '21': return 'SH';
    case '22': return 'HH';
    case '23': return 'NI';
    case '24': return 'HB';
    case '26': return 'HE';
    case '27': return 'RP';
    case '28': return 'BW';
    case '30': return 'BB';
    case '31': return 'ST';
    case '32': return 'SN';
    case '40': return 'MV';
    case '41': return 'TH';
    default: return null;
  }
}

// Laender des bayerischen Programmierverbundes: Bezirk nie unter 100.
const BAYERN_VERBUND: ReadonlySet<DeState> = new Set<DeState>(['BY', 'BB', 'MV', 'SL', 'SN', 'ST', 'TH']);

// Faktoren je Stelle 1..12 des ELSTER-Formats (Tabelle in 6.6.3 / 7.2).
const F_BAYERN = [0, 5, 4, 3, 0, 2, 7, 6, 5, 4, 3, 2];
const F_BREMEN = [0, 0, 4, 3, 0, 2, 7, 6, 5, 4, 3, 2];
const F_NIEDERSACHSEN = [0, 0, 2, 9, 0, 8, 7, 6, 5, 4, 3, 2];
const F_NRW = [0, 3, 2, 1, 0, 7, 6, 5, 4, 3, 2, 1];
const F_BERLIN_A = [0, 0, 0, 0, 0, 7, 6, 5, 8, 4, 3, 2];
const F_BERLIN_B = F_NIEDERSACHSEN;
const F_RP = [0, 0, 1, 2, 0, 1, 2, 1, 2, 1, 2, 1];
const S_2ER = [0, 0, 9, 8, 0, 7, 6, 5, 4, 3, 2, 1];
const F_2ER = [0, 0, 512, 256, 0, 128, 64, 32, 16, 8, 4, 2];

function digitSum(n: number): number {
  let s = 0;
  for (let x = n; x > 0; x = Math.floor(x / 10)) s += x % 10;
  return s;
}

// 11er-Verfahren (6.6): ausser NRW ist P = Abstand zum naechsten Vielfachen
// von 11, in NRW der Rest. 10 kommt bei gueltigen Nummern nicht vor (6.1).
function pruefziffer11(d: string, f: number[], nrw: boolean): number {
  let s = 0;
  for (let i = 0; i < 12; i++) s += Number(d[i]) * f[i];
  return nrw ? s % 11 : (11 - (s % 11)) % 11;
}

// 2er-Verfahren (6.5): BW, HE, SH.
function pruefziffer2er(d: string): number {
  let s = 0;
  for (let i = 0; i < 12; i++) {
    let q = digitSum(((Number(d[i]) + S_2ER[i]) % 10) * F_2ER[i]);
    while (q > 9) q = digitSum(q);
    s += q;
  }
  return (10 - (s % 10)) % 10;
}

// Modifiziertes 11er-Verfahren (6.4): Rheinland-Pfalz. Die Pruefziffer ist
// die Differenz zur "naechst hoeheren durch 10 teilbaren Zahl". Ist die Summe
// selbst durch 10 teilbar, ergibt das woertlich 10; nach 6.1 (mehrstellige
// Pruefziffer) wird eine solche Nummer nicht vergeben, sie ist also ungueltig.
// Eine Sonderregel P = 0 steht nur beim 2er-Verfahren (6.5), nicht hier.
function pruefzifferRp(d: string): number {
  let s = 0;
  for (let i = 0; i < 12; i++) {
    let p = Number(d[i]) * F_RP[i];
    if (p >= 10) p = (p % 10) + 1;
    s += p;
  }
  return 10 - (s % 10);
}

// Berlin (7.2): je Bundesfinanzamtsnummer Verfahren A oder B, teils nach Bezirk.
type Range = readonly [number, number];
const B_BIS_693: Range[] = [[201, 693]];
const BERLIN: Readonly<Record<string, { base: 'A' | 'B'; b?: Range[] }>> = {
  '1113': { base: 'A', b: B_BIS_693 },
  '1114': { base: 'A', b: B_BIS_693 },
  '1115': { base: 'B' },
  '1116': { base: 'A', b: [[1, 29], [201, 693], [875, 899]] },
  '1117': { base: 'A', b: B_BIS_693 },
  '1118': { base: 'B' },
  '1119': { base: 'A', b: [[201, 639], [680, 680], [684, 684]] },
  '1120': { base: 'A', b: B_BIS_693 },
  '1121': { base: 'A', b: B_BIS_693 },
  '1123': { base: 'A', b: B_BIS_693 },
  '1124': { base: 'A', b: B_BIS_693 },
  '1125': { base: 'A', b: B_BIS_693 },
  '1127': { base: 'A' },
  '1129': { base: 'A' },
  '1130': { base: 'A' },
  '1131': { base: 'B' }, '1132': { base: 'B' }, '1133': { base: 'B' },
  '1134': { base: 'B' }, '1135': { base: 'B' }, '1136': { base: 'B' },
  '1137': { base: 'B' }, '1138': { base: 'B' },
  '1194': { base: 'B' }, '1195': { base: 'B' }, '1196': { base: 'B' },
  '1197': { base: 'B' }, '1198': { base: 'B' },
};

// Erlaubte Pruefziffern; zwei, wenn die Berlin-Tabelle der Quelle (7.2) die
// Bundesfinanzamtsnummer nicht kennt: dann gilt Verfahren A oder B (nie zu
// Unrecht ablehnen).
function pruefziffern(d: string, state: DeState): number[] {
  switch (state) {
    case 'BW': case 'HE': case 'SH': return [pruefziffer2er(d)];
    case 'RP': return [pruefzifferRp(d)];
    case 'NW': return [pruefziffer11(d, F_NRW, true)];
    case 'HB': case 'HH': return [pruefziffer11(d, F_BREMEN, false)];
    case 'NI': return [pruefziffer11(d, F_NIEDERSACHSEN, false)];
    case 'BE': {
      const a = pruefziffer11(d, F_BERLIN_A, false);
      const b = pruefziffer11(d, F_BERLIN_B, false);
      const e = BERLIN[d.substring(0, 4)];
      if (e === undefined) return [a, b];
      const bezirk = Number(d.substring(5, 8));
      const inB = e.b !== undefined && e.b.some(([lo, hi]) => bezirk >= lo && bezirk <= hi);
      return (e.base === 'B') !== inB ? [b] : [a];
    }
    default: return [pruefziffer11(d, F_BAYERN, false)];
  }
}

export type DeResult =
  | { ok: true; elster13: string; state: DeState }
  | { ok: false; code: IssueCode; message: string };

function bad(code: IssueCode, message: string): DeResult {
  return { ok: false, code, message };
}

function isState(s: string): s is DeState {
  return Object.prototype.hasOwnProperty.call(PREFIX, s);
}

// Prueft die Eingabe (Trenner schon entfernt, nur Ziffern). `state` ist das
// Kuerzel des Bundeslands (ISO 3166-2:DE ohne "DE-"); bei 13 Ziffern darf es
// fehlen, bei den Landesformaten ist es Pflicht.
export function validateDe(compact: string, state: string | undefined): DeResult {
  let st: DeState | null = null;
  if (state !== undefined) {
    const up = state.toUpperCase();
    if (!isState(up)) return bad('taxNumberBadFormat', 'Unknown German state.');
    st = up;
  }
  let d: string;
  if (compact.length === 13) {
    d = compact;
    const derived = stateOfElster(d);
    if (derived === null) return bad('taxNumberBadFormat', 'Unknown Finanzamt number.');
    if (st !== null && st !== derived) {
      return bad('taxNumberBadFormat', 'Tax number does not belong to this state.');
    }
    st = derived;
  } else {
    if (st === null) {
      return bad('taxNumberBadFormat', 'The state is needed for the short state format.');
    }
    const prefix = PREFIX[st];
    let body = compact;
    let expected = prefix.length === 2 ? 10 : 11;
    if (st === 'HE') {
      // Hessen druckt 0FF/BBB/UUUUP; die fuehrende Null fehlt oft.
      if (body.length === 11 && body[0] === '0') body = body.substring(1);
      expected = 10;
    }
    if (body.length !== expected) {
      return bad('taxNumberBadLength', `Tax number for ${st} must be ${expected} digits or 13 digits.`);
    }
    const amt = prefix.length === 2 ? body.substring(0, 2) : body.substring(0, 3);
    d = prefix + amt + '0' + body.substring(amt.length);
  }

  if (d[4] !== '0') return bad('taxNumberBadFormat', 'The fifth digit must be 0.');
  const nrw = st === 'NW';
  const bezirk = Number(d.substring(5, nrw ? 9 : 8));
  if (bezirk === 0 || bezirk === 998 || bezirk === 999) {
    return bad('taxNumberBadFormat', 'District number is not allowed.');
  }
  if (BAYERN_VERBUND.has(st) && bezirk < 100) {
    return bad('taxNumberBadFormat', 'District number must be at least 100 in this state.');
  }
  if (nrw && Number(d.substring(9)) <= 9) {
    return bad('taxNumberBadFormat', 'Serial number and check digit are too small.');
  }
  if (!pruefziffern(d, st).includes(Number(d[12]))) {
    return bad('taxNumberBadChecksum', 'Tax number check digit is wrong.');
  }
  return { ok: true, elster13: d, state: st };
}

// Landesformat mit Schraegstrichen: FF/BBB/UUUUP, FFF/BBB/UUUUP, in Hessen
// 0FF/BBB/UUUUP, in NRW FFF/BBBB/UUUP.
export function formatDe(elster13: string, state: DeState): string {
  const plen = PREFIX[state].length;
  const amtLen = plen === 2 ? 2 : 3;
  const amt = elster13.substring(plen, plen + amtLen);
  const rest = elster13.substring(5);
  const bLen = state === 'NW' ? 4 : 3;
  return `${state === 'HE' ? '0' : ''}${amt}/${rest.substring(0, bLen)}/${rest.substring(bLen)}`;
}
