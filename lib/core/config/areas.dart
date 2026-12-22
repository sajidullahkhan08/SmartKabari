/// Canonical, grouped list of Islamabad areas: CDA sectors (including
/// sub-sectors), commercial/civic districts, private housing societies and
/// rural/suburban localities.
///
/// The database stores `area` as free text, so this dataset is the single
/// client-side source of truth; the area picker also allows a manual
/// "Other" entry for anything not listed here.
library;

class AreaEntry {
  const AreaEntry(this.name, {this.keywords = const []});

  /// Canonical value stored on bookings, profiles and saved addresses.
  final String name;

  /// Extra search aliases, e.g. `['g11', 'markaz']` for `G-11`.
  final List<String> keywords;
}

class AreaGroup {
  const AreaGroup({
    required this.id,
    required this.label,
    required this.hint,
    required this.areas,
  });

  final String id;
  final String label;
  final String hint;
  final List<AreaEntry> areas;
}

/// Lower-case, ASCII-only form used for matching ("G-11/3" -> "g113").
String normalizeArea(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

List<AreaEntry> _sector(String block, int number, {bool subSectors = true}) {
  final code = '$block-$number';
  return [
    AreaEntry(code, keywords: ['${block.toLowerCase()}$number']),
    if (subSectors)
      for (var i = 1; i <= 4; i++)
        AreaEntry(
          '$code/$i',
          keywords: ['${block.toLowerCase()}$number$i', '$code $i'],
        ),
  ];
}

List<AreaEntry> _plain(Iterable<String> names) =>
    [for (final name in names) AreaEntry(name)];

abstract final class Areas {
  static final List<AreaGroup> groups = [
    AreaGroup(
      id: 'sectors-fe',
      label: 'Sectors F & E',
      hint: 'F-5 to F-11 and E-7 to E-11, including sub-sectors',
      areas: [
        const AreaEntry('F-5'),
        ..._sector('F', 6),
        ..._sector('F', 7),
        ..._sector('F', 8),
        ..._plain(['F-9']),
        ..._sector('F', 10, subSectors: false),
        ..._sector('F', 11, subSectors: false),
        ..._sector('E', 7),
        ..._sector('E', 8),
        ..._plain(['E-9', 'E-10']),
        ..._sector('E', 11),
      ],
    ),
    AreaGroup(
      id: 'sectors-gh',
      label: 'Sectors G & H',
      hint: 'G-5 to G-16 and H-8 to H-16, including sub-sectors',
      areas: [
        ..._plain(['G-5']),
        ..._sector('G', 6),
        ..._sector('G', 7),
        ..._sector('G', 8),
        ..._sector('G', 9),
        ..._sector('G', 10),
        ..._sector('G', 11),
        ..._plain(['G-12', 'G-13', 'G-14', 'G-15', 'G-16']),
        ..._plain(['H-8']),
        ..._sector('H', 9),
        ..._plain(['H-10']),
        ..._sector('H', 11),
        ..._plain(['H-12', 'H-13', 'H-14', 'H-15', 'H-16']),
      ],
    ),
    AreaGroup(
      id: 'sectors-idc',
      label: 'Sectors I, D & C',
      hint: 'I-8 to I-18, D-10 to D-17 and the planned C series',
      areas: [
        ..._sector('I', 8),
        ..._sector('I', 9),
        ..._sector('I', 10),
        ..._sector('I', 11),
        ..._plain(['I-12', 'I-13', 'I-14', 'I-15', 'I-16', 'I-17', 'I-18']),
        ..._plain(['D-10', 'D-11']),
        ..._sector('D', 12),
        ..._plain(['D-13', 'D-14', 'D-15', 'D-16', 'D-17']),
        ..._plain(['C-12', 'C-13', 'C-14', 'C-15', 'C-16']),
      ],
    ),
    AreaGroup(
      id: 'core',
      label: 'Commercial & civic',
      hint: 'Markets, business districts and industrial areas',
      areas: _plain([
        'Blue Area',
        'Jinnah Avenue',
        'Aabpara',
        'Melody Market',
        'Karachi Company',
        'Sitara Market',
        'Peshawar Mor',
        'Faizabad',
        'I-9 Industrial Area',
        'I-10 Industrial Area',
        'Sabzi Mandi',
        'Fruit & Vegetable Market',
        'Diplomatic Enclave',
        'Red Zone',
        'Constitution Avenue',
        'Secretariat',
        'Golra Sharif',
        'Tarnol',
        'Sangjani',
        'New Shakrial',
        'Old Shakrial',
        'Khanna',
      ]),
    ),
    AreaGroup(
      id: 'societies',
      label: 'Housing societies',
      hint: 'Private societies and housing schemes across Islamabad',
      areas: [
        const AreaEntry('DHA Islamabad Phase I',
            keywords: ['dha1', 'phase1', 'dha phase 1']),
        const AreaEntry('DHA Islamabad Phase II',
            keywords: ['dha2', 'phase2', 'dha phase 2']),
        const AreaEntry('DHA Islamabad Phase III',
            keywords: ['dha3', 'phase3', 'dha phase 3']),
        const AreaEntry('DHA Islamabad Phase IV',
            keywords: ['dha4', 'phase4', 'dha phase 4']),
        const AreaEntry('DHA Islamabad Phase V',
            keywords: ['dha5', 'phase5', 'dha phase 5']),
        const AreaEntry('DHA Sector A', keywords: ['dha a', 'dha-a']),
        const AreaEntry('DHA Sector B', keywords: ['dha b', 'dha-b']),
        const AreaEntry('DHA Sector C', keywords: ['dha c', 'dha-c']),
        const AreaEntry('DHA Sector D', keywords: ['dha d', 'dha-d']),
        const AreaEntry('DHA Sector E', keywords: ['dha e', 'dha-e']),
        const AreaEntry('DHA Sector F', keywords: ['dha f', 'dha-f']),
        ..._plain([
          'Bahria Town Islamabad Phase 1',
          'Bahria Town Islamabad Phase 2',
          'Bahria Town Islamabad Phase 3',
          'Bahria Town Islamabad Phase 4',
          'Bahria Town Islamabad Phase 5',
          'Bahria Town Islamabad Phase 6',
          'Bahria Town Islamabad Phase 7',
          'Bahria Town Islamabad Phase 8',
          'Bahria Safari Valley',
          'Gulberg Greens',
          'Gulberg Residencia',
          'Gulberg Heights',
          'Gulberg Civic Centre',
          'Multi Gardens B-17',
          'PWD Housing Scheme',
          'Askari I',
          'Askari II',
          'Askari III',
          'Askari IV',
          'Askari V',
          'Askari Villas',
          'Naval Anchorage',
          'PAEC Employees Housing Society',
          'Pakistan Town Phase 1',
          'Pakistan Town Phase 2',
          'Kashmir Housing Society',
          'Soan Gardens',
          'Rawal Town',
          'Garden City',
          'Gulshan-e-Sehat',
          'Al-Noor Garden',
          'Jinnah Garden',
          'Faisal Town',
          'Margalla Town',
          'Media Town',
          'CBR Town',
          'Police Foundation',
          'Al-Haram City',
          'Paradise City',
          'Top City-1',
          'Airport Enclave',
          'New Airport Enclave',
          'Gulzar-e-Hijri',
          'Kuri Town',
          'Sohan Garden',
          'Sheranwala Garden',
          'Ideal Park',
          'Al-Mustafa Town',
          'Zaraj Housing Scheme',
          'Mumtaz City',
          'Rawal Enclave',
          'Prime Enclave',
          'WAPDA Town',
        ]),
      ],
    ),
    AreaGroup(
      id: 'rural',
      label: 'Rural & suburban',
      hint: 'Villages and union councils of Islamabad Capital Territory',
      areas: _plain([
        'Bhara Kahu',
        'Malpur',
        'Bani Gala',
        'Tarlai Kalan',
        'Tarlai Khurd',
        'Sohan',
        'Sohan Dehati',
        'Kurri',
        'Koral',
        'Alipur',
        'Jandala',
        'Chirah',
        'Shahdara',
        'Phulgran',
        'Kirpa',
        'Rawat',
        'Humak',
        'Nilore',
        'Tumair',
        'Chattar',
        'Jagiot',
        'Maira Kalan',
        'Mera Begwal',
        'Pind Begwal',
        'Tamma',
        'Gokina',
        'Kot Hathyal',
        'Dhok Jilani',
        'Noorpur Shahan',
        'Saidpur',
        'Losar Sharfu',
        'Sihala',
        'Sihala Khurd',
        'Gagri',
        'Kanyal',
        'Parital',
        'Athal',
        'Aiza',
        'Nara Saidpur',
        'Mohra Noor',
        'Bhadana Kalan',
        'Dakhner',
        'Bagga',
        'Malot',
        'Brelvi',
        'Chhappar',
        'Sitara',
        'Kachnar',
        'Dhoke Paracha',
      ]),
    ),
  ];

  /// Flat list of every canonical area name. Derived once from [groups].
  static final List<String> all = [
    for (final group in groups)
      for (final entry in group.areas) entry.name,
  ];

  /// The group a canonical area belongs to, or `null` for custom entries.
  static AreaGroup? groupFor(String name) {
    for (final group in groups) {
      for (final entry in group.areas) {
        if (entry.name == name) return group;
      }
    }
    return null;
  }

  /// Ranked search across names and keywords. Exact and prefix matches on
  /// the canonical name come first, then name-substring matches, then
  /// keyword matches, then everything else in dataset order.
  static List<AreaEntry> search(String query, {int limit = 80}) {
    final q = normalizeArea(query);
    if (q.isEmpty) return const [];
    final scored = <({int score, int order, AreaEntry entry})>[];
    var order = 0;
    for (final group in groups) {
      for (final entry in group.areas) {
        final name = normalizeArea(entry.name);
        int? score;
        if (name == q) {
          score = 0;
        } else if (name.startsWith(q)) {
          score = 1;
        } else if (name.contains(q)) {
          score = 2;
        } else if (entry.keywords.any((k) => normalizeArea(k).contains(q))) {
          score = 3;
        }
        if (score != null) {
          scored.add((score: score, order: order, entry: entry));
        }
        order++;
      }
    }
    scored.sort((a, b) {
      final byScore = a.score.compareTo(b.score);
      return byScore != 0 ? byScore : a.order.compareTo(b.order);
    });
    return [for (final item in scored.take(limit)) item.entry];
  }
}
