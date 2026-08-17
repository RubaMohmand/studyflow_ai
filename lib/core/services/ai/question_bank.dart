/// Offline question bank backing [MockAiService].
///
/// These are real, checkable questions rather than lorem ipsum, so the quiz
/// feature is genuinely usable before an AI endpoint is configured. When the
/// remote provider is switched on this bank stays as the offline fallback.
class QuestionBank {
  const QuestionBank._();

  static const Map<String, List<Map<String, Object>>> _banks =
      <String, List<Map<String, Object>>>{
    'bio': <Map<String, Object>>[
      <String, Object>{
        'topic': 'Cell Structure',
        'prompt': 'Which organelle is the primary site of ATP synthesis in a eukaryotic cell?',
        'options': <String>['Ribosome', 'Mitochondrion', 'Golgi apparatus', 'Lysosome'],
        'correctIndex': 1,
        'explanation': 'Oxidative phosphorylation happens on the inner mitochondrial membrane, where the electron transport chain drives ATP synthase. Ribosomes build proteins, the Golgi packages them, and lysosomes handle digestion.',
      },
      <String, Object>{
        'topic': 'Cell Membrane & Transport',
        'prompt': 'Movement of water across a semi-permeable membrane from low to high solute concentration is called:',
        'options': <String>['Active transport', 'Osmosis', 'Phagocytosis', 'Facilitated diffusion'],
        'correctIndex': 1,
        'explanation': 'Osmosis is the passive diffusion of water down its own concentration gradient. It needs no ATP, which rules out active transport, and it moves water rather than solutes.',
      },
      <String, Object>{
        'topic': 'Enzymes',
        'prompt': 'A competitive inhibitor affects an enzyme reaction by:',
        'options': <String>[
          'Lowering Vmax without changing Km',
          'Raising the apparent Km without changing Vmax',
          'Denaturing the enzyme permanently',
          'Increasing the activation energy of the reaction',
        ],
        'correctIndex': 1,
        'explanation': 'A competitive inhibitor binds the active site, so more substrate is needed to reach half-maximal velocity (higher apparent Km). Enough substrate still saturates the enzyme, so Vmax is unchanged.',
      },
      <String, Object>{
        'topic': 'Genetics & Inheritance',
        'prompt': 'Two heterozygous parents (Aa x Aa) are crossed. What fraction of offspring is expected to show the recessive phenotype?',
        'options': <String>['1/2', '1/4', '3/4', '0'],
        'correctIndex': 1,
        'explanation': 'The Punnett square gives AA : Aa : aa in a 1:2:1 ratio. Only aa shows the recessive phenotype, so 1 in 4.',
      },
      <String, Object>{
        'topic': 'Photosynthesis',
        'prompt': 'In the light-dependent reactions, the immediate source of electrons that replace those lost by photosystem II is:',
        'options': <String>['NADPH', 'Carbon dioxide', 'Water', 'Glucose'],
        'correctIndex': 2,
        'explanation': 'Photolysis splits water into electrons, protons and oxygen. The electrons refill photosystem II, which is why oxygen is released as a by-product.',
      },
      <String, Object>{
        'topic': 'Circulatory System',
        'prompt': 'Which vessel carries deoxygenated blood away from the heart?',
        'options': <String>['Pulmonary artery', 'Pulmonary vein', 'Aorta', 'Carotid artery'],
        'correctIndex': 0,
        'explanation': 'The pulmonary artery is the exception to the "arteries carry oxygenated blood" rule: it takes deoxygenated blood from the right ventricle to the lungs.',
      },
    ],
    'chem': <Map<String, Object>>[
      <String, Object>{
        'topic': 'Atomic Structure',
        'prompt': 'How many electrons can the third shell (n = 3) hold at maximum?',
        'options': <String>['8', '18', '32', '10'],
        'correctIndex': 1,
        'explanation': 'Maximum occupancy is 2n². For n = 3 that is 2 x 9 = 18 electrons, spread over the 3s, 3p and 3d subshells.',
      },
      <String, Object>{
        'topic': 'Chemical Bonding',
        'prompt': 'Which of these molecules is non-polar despite containing polar bonds?',
        'options': <String>['H₂O', 'NH₃', 'CO₂', 'HCl'],
        'correctIndex': 2,
        'explanation': 'CO₂ is linear, so the two equal and opposite C=O bond dipoles cancel. Water and ammonia are bent/pyramidal, so their dipoles add up.',
      },
      <String, Object>{
        'topic': 'Acids, Bases & Salts',
        'prompt': 'What is the pH of a 0.001 M solution of a strong monoprotic acid?',
        'options': <String>['1', '2', '3', '11'],
        'correctIndex': 2,
        'explanation': 'A strong acid dissociates fully, so [H⁺] = 1 x 10⁻³ M and pH = -log(10⁻³) = 3.',
      },
      <String, Object>{
        'topic': 'Chemical Equilibrium',
        'prompt': 'For an exothermic reaction at equilibrium, raising the temperature will:',
        'options': <String>[
          'Shift the position toward the products',
          'Shift the position toward the reactants',
          'Have no effect on the position',
          'Increase the value of Kc',
        ],
        'correctIndex': 1,
        'explanation': 'Le Chatelier: the system opposes the added heat by favouring the endothermic (reverse) direction, so it shifts left and Kc decreases.',
      },
      <String, Object>{
        'topic': 'Organic Basics',
        'prompt': 'Which functional group defines a carboxylic acid?',
        'options': <String>['-OH', '-CHO', '-COOH', '-NH₂'],
        'correctIndex': 2,
        'explanation': '-COOH is a carbonyl and a hydroxyl on the same carbon. -OH alone is an alcohol, -CHO an aldehyde and -NH₂ an amine.',
      },
      <String, Object>{
        'topic': 'Stoichiometry',
        'prompt': 'How many moles are in 44 g of CO₂ (Mr = 44)?',
        'options': <String>['0.5 mol', '1 mol', '2 mol', '44 mol'],
        'correctIndex': 1,
        'explanation': 'moles = mass / Mr = 44 / 44 = 1 mol, which also occupies 24 dm³ at room temperature and pressure.',
      },
    ],
    'phys': <Map<String, Object>>[
      <String, Object>{
        'topic': 'Motion in One Dimension',
        'prompt': 'A body starts from rest and accelerates uniformly at 2 m/s². How far does it travel in 5 s?',
        'options': <String>['10 m', '20 m', '25 m', '50 m'],
        'correctIndex': 2,
        'explanation': 's = ut + ½at². With u = 0: s = ½ x 2 x 25 = 25 m. Picking 10 m confuses distance with final velocity (10 m/s).',
      },
      <String, Object>{
        'topic': "Newton's Laws",
        'prompt': 'A book rests on a table. The reaction force to the book\'s weight (in Newton\'s third law terms) acts on:',
        'options': <String>['The table', 'The book', 'The Earth', 'Nothing — it is balanced'],
        'correctIndex': 2,
        'explanation': 'Third-law pairs act on different bodies of the same interaction. The Earth pulls the book down, so the book pulls the Earth up. The table\'s normal force is a separate interaction.',
      },
      <String, Object>{
        'topic': 'Work, Energy & Power',
        'prompt': 'A 2 kg mass is lifted 5 m at constant speed. Taking g = 10 m/s², the work done against gravity is:',
        'options': <String>['10 J', '50 J', '100 J', '400 J'],
        'correctIndex': 2,
        'explanation': 'W = mgh = 2 x 10 x 5 = 100 J. At constant speed kinetic energy does not change, so all the work becomes gravitational potential energy.',
      },
      <String, Object>{
        'topic': 'Current Electricity',
        'prompt': 'Two 6 Ω resistors are connected in parallel. The equivalent resistance is:',
        'options': <String>['12 Ω', '6 Ω', '3 Ω', '1.5 Ω'],
        'correctIndex': 2,
        'explanation': 'For two equal resistors in parallel, R = R₁/2 = 3 Ω. Parallel combinations are always smaller than the smallest branch.',
      },
      <String, Object>{
        'topic': 'Waves & Sound',
        'prompt': 'A wave has frequency 50 Hz and wavelength 4 m. Its speed is:',
        'options': <String>['12.5 m/s', '54 m/s', '200 m/s', '0.08 m/s'],
        'correctIndex': 2,
        'explanation': 'v = fλ = 50 x 4 = 200 m/s. Dividing instead of multiplying is the classic trap answer here.',
      },
      <String, Object>{
        'topic': 'Modern Physics',
        'prompt': 'In the photoelectric effect, increasing the intensity of light above the threshold frequency increases:',
        'options': <String>[
          'The kinetic energy of each emitted electron',
          'The number of emitted electrons per second',
          'The threshold frequency',
          'The work function of the metal',
        ],
        'correctIndex': 1,
        'explanation': 'Intensity means more photons, so more electrons are ejected. Each electron\'s kinetic energy depends on photon frequency, not on how many photons arrive.',
      },
    ],
    'math': <Map<String, Object>>[
      <String, Object>{
        'topic': 'Quadratic Equations',
        'prompt': 'The roots of x² - 5x + 6 = 0 are:',
        'options': <String>['1 and 6', '2 and 3', '-2 and -3', '5 and 6'],
        'correctIndex': 1,
        'explanation': 'Factorise to (x - 2)(x - 3) = 0. The roots multiply to +6 and add to +5, which matches 2 and 3.',
      },
      <String, Object>{
        'topic': 'Differentiation',
        'prompt': 'If f(x) = 3x⁴, then f\'(x) equals:',
        'options': <String>['12x³', '3x³', '12x⁴', '4x³'],
        'correctIndex': 0,
        'explanation': 'Power rule: multiply by the exponent and reduce it by one, giving 3 x 4 x x³ = 12x³.',
      },
      <String, Object>{
        'topic': 'Trigonometric Identities',
        'prompt': 'sin²θ + cos²θ is equal to:',
        'options': <String>['0', '1', 'tan²θ', '2'],
        'correctIndex': 1,
        'explanation': 'This is the fundamental Pythagorean identity and holds for every value of θ — it follows directly from the unit circle.',
      },
      <String, Object>{
        'topic': 'Sequences & Series',
        'prompt': 'What is the 10th term of the arithmetic sequence 3, 7, 11, …?',
        'options': <String>['37', '39', '40', '43'],
        'correctIndex': 1,
        'explanation': 'aₙ = a + (n-1)d = 3 + 9 x 4 = 39. Using n instead of (n-1) is the usual slip and gives 43.',
      },
      <String, Object>{
        'topic': 'Probability',
        'prompt': 'Two fair coins are tossed. What is the probability of getting exactly one head?',
        'options': <String>['1/4', '1/3', '1/2', '3/4'],
        'correctIndex': 2,
        'explanation': 'The sample space is HH, HT, TH, TT. Two of the four outcomes have exactly one head, so 2/4 = 1/2.',
      },
      <String, Object>{
        'topic': 'Integration',
        'prompt': '∫ 2x dx equals:',
        'options': <String>['x² + C', '2x² + C', 'x²/2 + C', '2 + C'],
        'correctIndex': 0,
        'explanation': 'Raise the power and divide: 2 x x²/2 = x², plus the constant of integration.',
      },
    ],
    'eng': <Map<String, Object>>[
      <String, Object>{
        'topic': 'Sentence Correction',
        'prompt': 'Choose the grammatically correct sentence.',
        'options': <String>[
          'Neither of the answers are correct.',
          'Neither of the answers is correct.',
          'Neither of the answer are correct.',
          'Neither of the answers were correct.',
        ],
        'correctIndex': 1,
        'explanation': '"Neither" is singular, so it takes a singular verb. The plural noun in the prepositional phrase ("of the answers") does not control agreement.',
      },
      <String, Object>{
        'topic': 'Synonyms & Antonyms',
        'prompt': 'Select the word closest in meaning to "meticulous".',
        'options': <String>['Careless', 'Painstaking', 'Hostile', 'Brief'],
        'correctIndex': 1,
        'explanation': 'Meticulous means showing great attention to detail — painstaking is the near synonym, while careless is its opposite.',
      },
      <String, Object>{
        'topic': 'Prepositions',
        'prompt': 'She has been working ___ this project since March.',
        'options': <String>['at', 'on', 'in', 'for'],
        'correctIndex': 1,
        'explanation': 'The fixed collocation is "work on a project". "Work at" suits a place or a skill, and "work in" suits a field or industry.',
      },
      <String, Object>{
        'topic': 'Tenses & Verb Forms',
        'prompt': 'By the time we arrived, the lecture ___.',
        'options': <String>['already started', 'has already started', 'had already started', 'was already starting'],
        'correctIndex': 2,
        'explanation': 'Two past events need the past perfect for the earlier one: the lecture started before we arrived.',
      },
      <String, Object>{
        'topic': 'Idioms & Phrases',
        'prompt': 'What does "to cut corners" mean?',
        'options': <String>[
          'To take a shortcut that lowers quality',
          'To organise something neatly',
          'To argue over small details',
          'To finish ahead of schedule',
        ],
        'correctIndex': 0,
        'explanation': 'Cutting corners means doing something the quick, cheap way at the expense of quality or safety.',
      },
      <String, Object>{
        'topic': 'Reading Comprehension',
        'prompt': 'In a passage, the phrase "the author concedes" signals that the author is:',
        'options': <String>[
          'Introducing their main argument',
          'Admitting a point that weakens their case',
          'Quoting a statistic',
          'Summarising the conclusion',
        ],
        'correctIndex': 1,
        'explanation': 'To concede is to acknowledge an opposing point. Spotting concession markers helps you separate the author\'s position from counterarguments.',
      },
    ],
  };

  static const List<Map<String, Object>> _generic = <Map<String, Object>>[
    <String, Object>{
      'topic': 'Study Skills',
      'prompt': 'Which revision technique has the strongest evidence for long-term retention?',
      'options': <String>[
        'Re-reading notes repeatedly',
        'Highlighting key sentences',
        'Spaced retrieval practice',
        'Listening to recorded lectures passively',
      ],
      'correctIndex': 2,
      'explanation': 'Actively retrieving information at increasing intervals strengthens memory far more than passive review. Re-reading and highlighting feel productive but produce weak recall.',
    },
    <String, Object>{
      'topic': 'Study Skills',
      'prompt': 'The Pomodoro technique recommends a focus block of roughly:',
      'options': <String>['5 minutes', '25 minutes', '90 minutes', '3 hours'],
      'correctIndex': 1,
      'explanation': 'A classic Pomodoro is 25 minutes of focus followed by a 5-minute break, with a longer break after four cycles.',
    },
    <String, Object>{
      'topic': 'Exam Strategy',
      'prompt': 'When you hit a question you cannot answer in a timed exam, the best first move is to:',
      'options': <String>[
        'Spend as long as it takes to solve it',
        'Mark it, move on, and return if time allows',
        'Leave the rest of the section blank',
        'Guess randomly without reading the options',
      ],
      'correctIndex': 1,
      'explanation': 'Every question carries the same marks per minute of your time. Banking the easy marks first and returning later maximises your total score.',
    },
    <String, Object>{
      'topic': 'Memory',
      'prompt': 'Interleaving your practice means:',
      'options': <String>[
        'Studying one topic until mastered, then the next',
        'Mixing different topics or problem types in one session',
        'Studying only in the morning',
        'Reading the syllabus start to finish',
      ],
      'correctIndex': 1,
      'explanation': 'Interleaving forces you to choose the right approach each time rather than repeating one method on autopilot, which improves transfer to exam conditions.',
    },
    <String, Object>{
      'topic': 'Study Skills',
      'prompt': 'Which sleep pattern best supports memory consolidation before an exam?',
      'options': <String>[
        'An all-nighter the day before',
        'Consistent 7–9 hours across the revision period',
        'Four hours a night plus caffeine',
        'Sleeping only after each study session',
      ],
      'correctIndex': 1,
      'explanation': 'Consolidation happens largely during sleep, especially slow-wave and REM stages. Cutting sleep to add study hours reliably lowers exam performance.',
    },
  ];

  static List<Map<String, Object>> forSubject(String subject) {
    final String n = subject.toLowerCase();
    for (final MapEntry<String, List<Map<String, Object>>> e in _banks.entries) {
      if (n.contains(e.key)) return e.value;
    }
    return _generic;
  }

  /// Pool used when a subject bank is smaller than the requested quiz length —
  /// the study-skills questions always apply.
  static List<Map<String, Object>> get filler => _generic;
}
