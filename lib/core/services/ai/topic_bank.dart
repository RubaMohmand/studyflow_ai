/// Syllabus topics used by the on-device planner.
///
/// Matched by keyword against the user's subject name, so "Bio", "Biology" and
/// "Biology (HL)" all resolve to the same list. Unknown subjects fall back to a
/// generic unit progression, which still produces a credible schedule.
class TopicBank {
  const TopicBank._();

  static const Map<String, List<String>> _banks = <String, List<String>>{
    'bio': <String>[
      'Cell Structure',
      'Cell Membrane & Transport',
      'Biological Molecules',
      'Enzymes',
      'Bioenergetics',
      'Photosynthesis',
      'Respiration',
      'Genetics & Inheritance',
      'DNA Replication',
      'Protein Synthesis',
      'Evolution & Variation',
      'Human Digestive System',
      'Circulatory System',
      'Nervous Coordination',
      'Immunity',
      'Reproduction',
      'Ecology & Ecosystems',
      'Biotechnology',
    ],
    'chem': <String>[
      'Atomic Structure',
      'Periodic Trends',
      'Chemical Bonding',
      'States of Matter',
      'Stoichiometry',
      'Thermochemistry',
      'Chemical Equilibrium',
      'Acids, Bases & Salts',
      'Reaction Kinetics',
      'Electrochemistry',
      'Organic Basics',
      'Hydrocarbons',
      'Alcohols & Phenols',
      'Aldehydes & Ketones',
      'Carboxylic Acids',
      'Polymers',
      'Environmental Chemistry',
    ],
    'phys': <String>[
      'Measurement & Units',
      'Motion in One Dimension',
      'Vectors & Projectiles',
      'Newton\'s Laws',
      'Work, Energy & Power',
      'Circular Motion',
      'Gravitation',
      'Oscillations',
      'Waves & Sound',
      'Thermodynamics',
      'Electrostatics',
      'Current Electricity',
      'Magnetism',
      'Electromagnetic Induction',
      'Optics',
      'Modern Physics',
      'Nuclear Physics',
    ],
    'math': <String>[
      'Number Systems',
      'Algebraic Expressions',
      'Quadratic Equations',
      'Sequences & Series',
      'Functions & Graphs',
      'Trigonometric Ratios',
      'Trigonometric Identities',
      'Matrices & Determinants',
      'Vectors',
      'Limits & Continuity',
      'Differentiation',
      'Applications of Derivatives',
      'Integration',
      'Definite Integrals',
      'Differential Equations',
      'Analytic Geometry',
      'Probability',
      'Statistics',
    ],
    'eng': <String>[
      'Vocabulary Building',
      'Synonyms & Antonyms',
      'Sentence Correction',
      'Tenses & Verb Forms',
      'Prepositions',
      'Subject–Verb Agreement',
      'Reading Comprehension',
      'Inference Questions',
      'Paragraph Structure',
      'Essay Planning',
      'Argument Writing',
      'Précis Writing',
      'Idioms & Phrases',
      'Punctuation',
    ],
    'listen': <String>[
      'Section 1: Form Completion',
      'Section 2: Map Labelling',
      'Section 3: Multiple Choice',
      'Section 4: Lecture Notes',
      'Number & Spelling Traps',
      'Paraphrase Recognition',
      'Full Timed Practice',
    ],
    'read': <String>[
      'Skimming & Scanning',
      'True / False / Not Given',
      'Matching Headings',
      'Sentence Completion',
      'Matching Information',
      'Summary Completion',
      'Timed Passage Practice',
    ],
    'writ': <String>[
      'Task 1: Line Graphs',
      'Task 1: Bar & Pie Charts',
      'Task 1: Process Diagrams',
      'Task 2: Opinion Essays',
      'Task 2: Discussion Essays',
      'Task 2: Problem–Solution',
      'Cohesion & Linking',
      'Timed Full Essay',
    ],
    'speak': <String>[
      'Part 1: Familiar Topics',
      'Part 2: Cue Card Practice',
      'Part 3: Abstract Discussion',
      'Fluency & Hesitation',
      'Pronunciation Drills',
      'Lexical Range',
    ],
    'urdu': <String>[
      'نظم — تشریح',
      'غزل — تشریح',
      'اسباق کا خلاصہ',
      'گرامر: اسم و فعل',
      'محاورات و ضرب الامثال',
      'مضمون نویسی',
      'خط نویسی',
    ],
    'islam': <String>[
      'Quranic Ayat & Translation',
      'Seerat-un-Nabi',
      'Hadith Studies',
      'Pillars of Islam',
      'Islamic History',
      'Ethics & Muamalat',
    ],
    'current affair': <String>[
      'Domestic Politics',
      'Foreign Policy',
      'Economy & Budget',
      'Regional Conflicts',
      'International Organisations',
      'Climate & Energy',
      'Science & Technology Policy',
    ],
    'pakistan': <String>[
      'Freedom Movement',
      'Constitutional History',
      'Geography & Resources',
      'Political Development',
      'Economy of Pakistan',
      'Foreign Relations',
    ],
    'general science': <String>[
      'Physical Science Basics',
      'Life Science Basics',
      'Everyday Chemistry',
      'Environmental Science',
      'Information Technology',
      'Space & Astronomy',
    ],
    'logic': <String>[
      'Verbal Analogies',
      'Logical Deduction',
      'Series Completion',
      'Critical Reasoning',
      'Course of Action',
      'Data Sufficiency',
    ],
    'reason': <String>[
      'Verbal Analogies',
      'Logical Deduction',
      'Series Completion',
      'Critical Reasoning',
      'Cause & Effect',
      'Assumptions',
    ],
    'comp': <String>[
      'Data Types & Variables',
      'Control Flow',
      'Functions',
      'Arrays & Strings',
      'Object-Oriented Basics',
      'Data Structures',
      'Algorithms & Complexity',
      'Databases & SQL',
      'Networking Basics',
    ],
    'econ': <String>[
      'Demand & Supply',
      'Elasticity',
      'Market Structures',
      'National Income',
      'Inflation & Unemployment',
      'Monetary Policy',
      'Fiscal Policy',
      'International Trade',
    ],
    'account': <String>[
      'Accounting Equation',
      'Journal & Ledger',
      'Trial Balance',
      'Final Accounts',
      'Depreciation',
      'Bank Reconciliation',
      'Partnership Accounts',
    ],
  };

  static const List<String> _generic = <String>[
    'Foundations & Key Terms',
    'Core Concepts I',
    'Core Concepts II',
    'Worked Examples',
    'Common Exam Questions',
    'Applied Problems',
    'Past Paper Practice',
    'Weak-Area Drill',
    'Summary & Recall',
  ];

  /// Topic list for a subject, always non-empty.
  static List<String> forSubject(String subjectName) {
    final String n = subjectName.toLowerCase();
    for (final MapEntry<String, List<String>> e in _banks.entries) {
      if (n.contains(e.key)) return e.value;
    }
    return _generic;
  }

  /// Nth topic for a subject, cycling with a "Part 2/3" suffix once the bank
  /// is exhausted so long plans never repeat a bare title.
  static String topicAt(String subjectName, int index) {
    final List<String> bank = forSubject(subjectName);
    final String base = bank[index % bank.length];
    final int pass = index ~/ bank.length;
    if (pass == 0) return base;
    return '$base — Pass ${pass + 1}';
  }

  static int bankSize(String subjectName) => forSubject(subjectName).length;
}
