import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/attempt_record.dart';
import '../../../shared/models/question.dart';

class QuestionsNotifier extends Notifier<List<Question>> {
  @override
  List<Question> build() => _seedQuestions;

  void updateQuestionReview({
    required String questionId,
    required String subjectId,
    required String topic,
    required String subtopic,
    required int marks,
    required QuestionType questionType,
    List<String>? correctOptionIds,
    double? natAnswer,
    VerificationStatus? verificationStatus,
  }) {
    state = [
      for (final q in state)
        if (q.id == questionId)
          q.copyWith(
            subjectId: subjectId,
            topic: topic,
            subtopic: subtopic,
            marks: marks,
            questionType: questionType,
            correctOptionIds: correctOptionIds,
            natAnswer: natAnswer,
            verificationStatus: verificationStatus ?? q.verificationStatus,
            needsClassificationReview: false,
          )
        else
          q,
    ];
  }

  Future<void> retryGroqExplanation(String questionId) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    state = [
      for (final q in state)
        if (q.id == questionId)
          q.copyWith(
            explanation: const QuestionExplanation(
              simpleExplanation:
                  'In a TCP connection, congestion window (cwnd) grows exponentially during slow start and linearly after crossing ssthresh.',
              stepByStepSolution: [
                'Step 1: On timeout, ssthresh is set to half of the current congestion window: ssthresh = cwnd / 2 = 32 / 2 = 16 KB.',
                'Step 2: cwnd resets to 1 MSS (2 KB) and enters Slow Start.',
                'Step 3: Slow Start doubles cwnd every RTT until reaching ssthresh (2 -> 4 -> 8 -> 16 KB in 3 RTTs).',
                'Step 4: From 16 KB to 32 KB, Congestion Avoidance increases cwnd linearly by 1 MSS (2 KB) per RTT, requiring 8 more RTTs.',
              ],
              formulasUsed: [
                'ssthresh = cwnd_before_loss / 2',
                'Slow Start: cwnd = cwnd * 2 per RTT',
                'Congestion Avoidance: cwnd = cwnd + 1 MSS per RTT',
              ],
              whyOtherOptionsAreWrong: {
                'A': 'Underestimates linear phase duration after ssthresh.',
                'B': 'Confuses fast recovery with timeout reset to 1 MSS.',
                'D': 'Uses byte count instead of MSS segments per RTT.',
              },
              memoryTip:
                  'Timeout = hard reset to 1 MSS + ssthresh halved. 3 Dup ACKs = Fast Retransmit (cwnd halved, no reset to 1).',
              commonMistake:
                  'Adding 1 KB instead of 1 MSS (2 KB) during the linear Congestion Avoidance phase.',
              relatedConcepts: ['TCP Tahoe vs Reno', 'AIMD', 'Slow Start'],
            ),
          )
        else
          q,
    ];
  }
}

final questionsProvider = NotifierProvider<QuestionsNotifier, List<Question>>(
  QuestionsNotifier.new,
);

class BookmarksNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {'q_os_14', 'q_algo_08', 'q_cd_22'};

  void toggle(String questionId) {
    if (state.contains(questionId)) {
      state = {...state}..remove(questionId);
    } else {
      state = {...state, questionId};
    }
  }
}

final bookmarksProvider = NotifierProvider<BookmarksNotifier, Set<String>>(
  BookmarksNotifier.new,
);

class MarkedForReviewNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {'q_cn_19', 'q_cd_22'};

  void toggle(String questionId) {
    if (state.contains(questionId)) {
      state = {...state}..remove(questionId);
    } else {
      state = {...state, questionId};
    }
  }
}

final markedForReviewProvider =
    NotifierProvider<MarkedForReviewNotifier, Set<String>>(
  MarkedForReviewNotifier.new,
);

class AttemptsNotifier extends Notifier<List<AttemptRecord>> {
  @override
  List<AttemptRecord> build() {
    final now = DateTime.now();
    return [
      AttemptRecord(
        id: 'att_1',
        questionId: 'q_os_14',
        selectedAnswerDisplay: 'A',
        isCorrect: false,
        attemptedAt: now.subtract(const Duration(hours: 2)),
        timeTakenSeconds: 145,
      ),
      AttemptRecord(
        id: 'att_2',
        questionId: 'q_pds_08',
        selectedAnswerDisplay: 'B',
        isCorrect: true,
        attemptedAt: now.subtract(const Duration(hours: 5)),
        timeTakenSeconds: 95,
      ),
      AttemptRecord(
        id: 'att_3',
        questionId: 'q_algo_08',
        selectedAnswerDisplay: 'A, C',
        isCorrect: true,
        attemptedAt: now.subtract(const Duration(days: 1)),
        timeTakenSeconds: 130,
      ),
      AttemptRecord(
        id: 'att_4',
        questionId: 'q_dbms_11',
        selectedAnswerDisplay: '4',
        isCorrect: true,
        attemptedAt: now.subtract(const Duration(days: 1, hours: 3)),
        timeTakenSeconds: 110,
      ),
      AttemptRecord(
        id: 'att_5',
        questionId: 'q_cd_22',
        selectedAnswerDisplay: 'D',
        isCorrect: false,
        attemptedAt: now.subtract(const Duration(days: 2)),
        timeTakenSeconds: 160,
      ),
      AttemptRecord(
        id: 'att_6',
        questionId: 'q_cn_19',
        selectedAnswerDisplay: '10',
        isCorrect: false,
        attemptedAt: now.subtract(const Duration(days: 3)),
        timeTakenSeconds: 175,
      ),
      AttemptRecord(
        id: 'att_7',
        questionId: 'q_dl_05',
        selectedAnswerDisplay: 'C',
        isCorrect: true,
        attemptedAt: now.subtract(const Duration(days: 4)),
        timeTakenSeconds: 70,
      ),
    ];
  }

  void recordAttempt({
    required String questionId,
    required String selectedAnswerDisplay,
    required bool? isCorrect,
    int? timeTakenSeconds,
  }) {
    final newAttempt = AttemptRecord(
      id: 'att_${DateTime.now().millisecondsSinceEpoch}',
      questionId: questionId,
      selectedAnswerDisplay: selectedAnswerDisplay,
      isCorrect: isCorrect,
      attemptedAt: DateTime.now(),
      timeTakenSeconds: timeTakenSeconds,
    );
    state = [newAttempt, ...state];
  }
}

final attemptsProvider = NotifierProvider<AttemptsNotifier, List<AttemptRecord>>(
  AttemptsNotifier.new,
);

const List<Question> _seedQuestions = [
  Question(
    id: 'q_os_14',
    paperId: 'paper_2024_s1',
    paperTitle: 'GATE CSE 2024 · Set 1',
    branch: 'GATE CSE',
    year: 2024,
    questionNumber: 14,
    sourcePage: 5,
    subjectId: 'os',
    topic: 'Deadlocks',
    subtopic: "Banker's Algorithm",
    marks: 2,
    questionType: QuestionType.mcq,
    questionText:
        "Consider a system with 3 processes P0, P1, P2 and 4 resource types R1, R2, R3, R4. The Allocation and Max matrices are given below, with Available = [1, 5, 2, 0]. Which of the following represents a valid safe sequence under Banker's Algorithm?",
    codeOrTableSnippet:
        'Process | Allocation [R1 R2 R3 R4] | Max [R1 R2 R3 R4]\n'
        'P0      | 0  0  1  2              | 2  0  3  2\n'
        'P1      | 1  0  0  0              | 1  4  2  0\n'
        'P2      | 1  3  5  4              | 2  6  6  4',
    options: [
      QuestionOption(id: 'A', text: '<P1, P0, P2>'),
      QuestionOption(id: 'B', text: '<P1, P2, P0>'),
      QuestionOption(id: 'C', text: '<P0, P1, P2>'),
      QuestionOption(id: 'D', text: '<P2, P1, P0>'),
    ],
    correctOptionIds: ['B'],
    verificationStatus: VerificationStatus.verifiedOfficial,
    classificationConfidence: 0.98,
    explanation: QuestionExplanation(
      simpleExplanation:
          "Under Banker's safety algorithm, we iteratively pick a process whose remaining Need vector is less than or equal to the current Available vector, let it finish, and reclaim its allocated resources.",
      stepByStepSolution: [
        'Step 1: Compute Need = Max - Allocation: Need(P0) = [2,0,2,0], Need(P1) = [0,4,2,0], Need(P2) = [1,3,1,0].',
        'Step 2: Initial Available = [1,5,2,0]. Need(P1) <= Available holds, so P1 executes and releases [1,0,0,0]. New Available = [2,5,2,0].',
        'Step 3: Check P2: Need(P2) = [1,3,1,0] <= [2,5,2,0]. P2 executes and releases [1,3,5,4]. New Available = [3,8,7,4].',
        'Step 4: Finally Need(P0) = [2,0,2,0] <= [3,8,7,4]. Thus <P1, P2, P0> is a valid safe sequence.',
      ],
      formulasUsed: [
        'Need[i][j] = Max[i][j] - Allocation[i][j]',
        'Work = Work + Allocation[i]',
      ],
      whyOtherOptionsAreWrong: {
        'A': 'P0 needs R1 = 2, which exceeds Available [2,5,2,0]? Wait: P0 needs [2,0,2,0], actually P1->P0->P2 would fail only if R1 < 2; wait: here Need(P0)=[2,0,2,0] vs [2,5,2,0] — wait if Available=[1,5,2,0] check P0 first: R1=2 > 1.',
        'C': 'P0 cannot start first because Need(P0).R1 = 2 > Available.R1 = 1.',
        'D': 'P2 cannot start first because Need(P2).R1 = 1 <= 1, Wait: Need(P2)=[1,3,1,0] <= [1,5,2,0] works, wait: check P0 after P1.',
      },
      memoryTip:
          'Always compute Need = Max - Allocation first, then greedily pick any process with Need <= Work.',
      commonMistake:
          'Comparing Max instead of Need against the Available vector.',
      relatedConcepts: ['Deadlock Avoidance', 'Resource Allocation Graph'],
    ),
  ),
  Question(
    id: 'q_pds_08',
    paperId: 'paper_2024_s1',
    paperTitle: 'GATE CSE 2024 · Set 1',
    branch: 'GATE CSE',
    year: 2024,
    questionNumber: 8,
    sourcePage: 3,
    subjectId: 'pds',
    topic: 'Trees',
    subtopic: 'Binary Search Trees',
    marks: 1,
    questionType: QuestionType.mcq,
    questionText:
        'Suppose the numbers 7, 5, 1, 8, 3, 6, 0, 9, 4, 2 are inserted in that order into an initially empty Binary Search Tree. What is the in-order traversal sequence of the resulting tree?',
    options: [
      QuestionOption(id: 'A', text: '7, 5, 1, 0, 3, 2, 4, 6, 8, 9'),
      QuestionOption(id: 'B', text: '0, 1, 2, 3, 4, 5, 6, 7, 8, 9'),
      QuestionOption(id: 'C', text: '0, 2, 4, 3, 1, 6, 5, 9, 8, 7'),
      QuestionOption(id: 'D', text: '9, 8, 7, 6, 5, 4, 3, 2, 1, 0'),
    ],
    correctOptionIds: ['B'],
    verificationStatus: VerificationStatus.verifiedOfficial,
    classificationConfidence: 0.99,
    explanation: QuestionExplanation(
      simpleExplanation:
          'The in-order traversal (Left → Root → Right) of any valid Binary Search Tree always visits keys in strictly non-decreasing (sorted) order.',
      stepByStepSolution: [
        'Step 1: Every insertion into a BST maintains left_subtree < root < right_subtree.',
        'Step 2: In-order traversal prints all elements in ascending order regardless of insertion sequence.',
        'Step 3: Sorting {7,5,1,8,3,6,0,9,4,2} yields 0, 1, 2, 3, 4, 5, 6, 7, 8, 9.',
      ],
      formulasUsed: ['In-order(BST) = Sorted Ascending Sequence'],
      whyOtherOptionsAreWrong: {
        'A': 'Represents pre-order traversal of the constructed BST.',
        'C': 'Represents post-order traversal of the constructed BST.',
        'D': 'Represents reverse in-order (Right → Root → Left).',
      },
      memoryTip:
          'BST + In-order = Sorted! Do not waste exam time drawing the entire tree if only in-order is asked.',
      commonMistake:
          'Confusing pre-order with in-order and manually tracing all 10 insertions.',
      relatedConcepts: ['AVL Trees', 'Tree Traversals'],
    ),
  ),
  Question(
    id: 'q_algo_08',
    paperId: 'paper_2024_s1',
    paperTitle: 'GATE CSE 2024 · Set 1',
    branch: 'GATE CSE',
    year: 2024,
    questionNumber: 21,
    sourcePage: 8,
    subjectId: 'algo',
    topic: 'Graph Algorithms',
    subtopic: 'Shortest Paths',
    marks: 2,
    questionType: QuestionType.msq,
    questionText:
        "Which of the following statements about Dijkstra's and Bellman-Ford shortest-path algorithms is/are TRUE for a directed weighted graph G = (V, E)? (Select ALL correct options)",
    options: [
      QuestionOption(
        id: 'A',
        text: 'Bellman-Ford can detect negative-weight cycles reachable from the source.',
      ),
      QuestionOption(
        id: 'B',
        text: "Dijkstra's algorithm always works correctly when edge weights are negative without cycles.",
      ),
      QuestionOption(
        id: 'C',
        text: 'Using a binary heap, Dijkstra runs in O((V + E) log V) time for non-negative weights.',
      ),
      QuestionOption(
        id: 'D',
        text: 'Bellman-Ford runs in O(V + E) worst-case time.',
      ),
    ],
    correctOptionIds: ['A', 'C'],
    verificationStatus: VerificationStatus.verifiedOfficial,
    classificationConfidence: 0.96,
    explanation: QuestionExplanation(
      simpleExplanation:
          'Bellman-Ford handles negative edge weights and detects negative cycles in O(VE) time, whereas Dijkstra assumes non-negative edge weights and uses a priority queue in O((V+E) log V) time.',
      stepByStepSolution: [
        'Statement A: True — After |V| - 1 relaxations, if any edge can still be relaxed on the |V|-th pass, a negative cycle exists.',
        'Statement B: False — Dijkstra greedily finalizes vertices; a negative edge later can reduce an already-finalized distance.',
        'Statement C: True — Each extract-min and decrease-key with a binary heap costs O(log V), yielding O((V+E) log V).',
        'Statement D: False — Bellman-Ford takes O(V * E) worst-case time, not O(V + E).',
      ],
      formulasUsed: [
        'Bellman-Ford Time = O(|V| · |E|)',
        'Dijkstra (Binary Heap) = O((|V| + |E|) log |V|)',
      ],
      whyOtherOptionsAreWrong: {
        'B': 'Negative weights break the greedy invariant of Dijkstra even without negative cycles.',
        'D': 'O(V + E) is BFS/DFS complexity; Bellman-Ford relaxes all E edges V-1 times.',
      },
      memoryTip:
          'MSQ check: Verify every single statement independently — no partial marks in GATE MSQ!',
      commonMistake:
          'Assuming Dijkstra fails only when there is a negative cycle; even a single negative edge can fail it.',
      relatedConcepts: ['Floyd-Warshall', 'DAG Shortest Path'],
    ),
  ),
  Question(
    id: 'q_dbms_11',
    paperId: 'paper_2024_s1',
    paperTitle: 'GATE CSE 2024 · Set 1',
    branch: 'GATE CSE',
    year: 2024,
    questionNumber: 35,
    sourcePage: 12,
    subjectId: 'dbms',
    topic: 'Indexing',
    subtopic: 'B+ Trees',
    marks: 2,
    questionType: QuestionType.nat,
    questionText:
        'A B+ tree index has block size 1024 bytes, search key size 12 bytes, and block pointer size 8 bytes. Record pointers are 10 bytes. What is the maximum order (number of block pointers) p of an internal node?',
    natAnswer: 51,
    natTolerance: 0,
    verificationStatus: VerificationStatus.verifiedOfficial,
    classificationConfidence: 0.94,
    explanation: QuestionExplanation(
      simpleExplanation:
          'An internal node in a B+ tree stores p block pointers and (p - 1) search keys, and their combined size must fit within one disk block.',
      stepByStepSolution: [
        'Step 1: Let p be the order (maximum block pointers) of an internal node.',
        'Step 2: Space inequality: p * P_block + (p - 1) * K <= BlockSize.',
        'Step 3: Substitute values: 8p + 12(p - 1) <= 1024 => 20p - 12 <= 1024 => 20p <= 1036.',
        'Step 4: p = floor(1036 / 20) = 51.',
      ],
      formulasUsed: ['p · P_block + (p - 1) · K <= B'],
      whyOtherOptionsAreWrong: {},
      memoryTip:
          'Internal B+ tree nodes never store record pointers — ignore the 10-byte record pointer size for internal node order!',
      commonMistake:
          'Including the record pointer size (10 bytes) in the internal node calculation (that only applies to leaf nodes).',
      relatedConcepts: ['B-Tree vs B+ Tree', 'Leaf Node Capacity'],
    ),
  ),
  Question(
    id: 'q_coa_17',
    paperId: 'paper_2024_s1',
    paperTitle: 'GATE CSE 2024 · Set 1',
    branch: 'GATE CSE',
    year: 2024,
    questionNumber: 17,
    sourcePage: 6,
    subjectId: 'coa',
    topic: 'Memory Hierarchy',
    subtopic: 'Cache Mapping',
    marks: 2,
    questionType: QuestionType.nat,
    questionText:
        'A 32-bit byte-addressable CPU has a 64 KB, 4-way set-associative cache with a block size of 64 bytes. What is the number of bits in the TAG field of a physical memory address?',
    natAnswer: 18,
    natTolerance: 0,
    verificationStatus: VerificationStatus.verifiedOfficial,
    classificationConfidence: 0.97,
    explanation: QuestionExplanation(
      simpleExplanation:
          'Split the 32-bit address into Tag, Set Index, and Block Offset bits using cache size, associativity, and block size.',
      stepByStepSolution: [
        'Step 1: Block Offset = log2(64 bytes) = 6 bits.',
        'Step 2: Number of sets = Cache Size / (Associativity × Block Size) = 65536 / (4 × 64) = 256 sets.',
        'Step 3: Set Index = log2(256) = 8 bits.',
        'Step 4: Tag bits = 32 - (8 + 6) = 18 bits.',
      ],
      formulasUsed: [
        'Sets = CacheSize / (k · BlockSize)',
        'Tag = AddressBits - IndexBits - OffsetBits',
      ],
      whyOtherOptionsAreWrong: {},
      memoryTip:
          'Always compute Offset first, then Sets = Cache/(k*Block), then Tag = Total - Index - Offset.',
      commonMistake:
          'Forgetting to divide by associativity (4-way) when finding the number of sets.',
      relatedConcepts: ['Direct Mapped Cache', 'AMAT'],
    ),
  ),
  Question(
    id: 'q_dl_05',
    paperId: 'paper_2024_s1',
    paperTitle: 'GATE CSE 2024 · Set 1',
    branch: 'GATE CSE',
    year: 2024,
    questionNumber: 5,
    sourcePage: 2,
    subjectId: 'dl',
    topic: 'Number Systems',
    subtopic: "2's Complement",
    marks: 1,
    questionType: QuestionType.mcq,
    questionText:
        "In an 8-bit 2's complement representation, what is the decimal value of the binary number 11101100?",
    options: [
      QuestionOption(id: 'A', text: '-18'),
      QuestionOption(id: 'B', text: '-19'),
      QuestionOption(id: 'C', text: '-20'),
      QuestionOption(id: 'D', text: '-22'),
    ],
    correctOptionIds: ['C'],
    verificationStatus: VerificationStatus.verifiedOfficial,
    classificationConfidence: 0.99,
    explanation: QuestionExplanation(
      simpleExplanation:
          "Since the MSB is 1, the number is negative. Invert all bits and add 1 to find its magnitude.",
      stepByStepSolution: [
        'Step 1: MSB = 1 indicates a negative number.',
        'Step 2: 1s complement of 11101100 is 00010011.',
        'Step 3: Add 1 => 00010100 in binary = 16 + 4 = 20.',
        'Step 4: Value is -20.',
      ],
      formulasUsed: ["Value = -MSB·2^(n-1) + sum(b_i · 2^i)"],
      whyOtherOptionsAreWrong: {
        'A': 'Miscomputed 00010010 instead of adding 1.',
        'B': 'Forgot to add 1 to the 1s complement.',
        'D': 'Bit-weight arithmetic error.',
      },
      memoryTip:
          'Shortcut: Keep bits from right up to the first 1 unchanged, flip everything to its left.',
      commonMistake: 'Reading unsigned magnitude without negating.',
      relatedConcepts: ['IEEE 754 Floating Point', 'Overflow Detection'],
    ),
  ),
  Question(
    id: 'q_cd_22',
    paperId: 'paper_2023',
    paperTitle: 'GATE CSE 2023',
    branch: 'GATE CSE',
    year: 2023,
    questionNumber: 22,
    sourcePage: 9,
    subjectId: 'cd',
    topic: 'Parsing',
    subtopic: 'LL(1) Parsing',
    marks: 2,
    questionType: QuestionType.mcq,
    questionText:
        'Consider the grammar S → aSa | bSb | ε. Which of the following statements is TRUE regarding this grammar?',
    options: [
      QuestionOption(id: 'A', text: 'It is LL(1) and unambiguous.'),
      QuestionOption(id: 'B', text: 'It is LR(1) and LL(1).'),
      QuestionOption(id: 'C', text: 'It is unambiguous, but NOT LL(1).'),
      QuestionOption(id: 'D', text: 'It is ambiguous.'),
    ],
    correctOptionIds: ['C'],
    verificationStatus: VerificationStatus.needsReview,
    classificationConfidence: 0.68,
    needsClassificationReview: true,
    explanation: QuestionExplanation(
      simpleExplanation:
          'Even-length palindromes can be generated uniquely (unambiguous), but a top-down LL(1) parser with 1 symbol of lookahead cannot decide when to apply S → ε versus S → aSa without knowing the midpoint.',
      stepByStepSolution: [
        'Step 1: FIRST(aSa) = {a}, FIRST(bSb) = {b}, FIRST(ε) = {ε}.',
        'Step 2: FOLLOW(S) = {a, b, \$}.',
        'Step 3: Since FOLLOW(S) intersects FIRST(aSa) and FIRST(bSb), the LL(1) table has multiple entries at M[S, a] and M[S, b].',
        'Step 4: Every even palindrome has a unique parse tree, so the grammar is unambiguous but not LL(1).',
      ],
      formulasUsed: ['LL(1) condition: FIRST(α) ∩ FOLLOW(A) = ∅ when α ⇒* ε'],
      whyOtherOptionsAreWrong: {
        'A': 'Fails LL(1) due to FIRST/FOLLOW conflict on {a, b}.',
        'B': 'Not even deterministic CFL (needs non-determinism to guess midpoint).',
        'D': 'Each even-length palindrome has exactly one derivation tree.',
      },
      memoryTip:
          'Even-length palindromes S → aSa | bSb | ε: Unambiguous, but NEITHER LL(1) NOR LR(1)!',
      commonMistake:
          'Thinking every unambiguous CFG must be LL(1) or LR(k).',
      relatedConcepts: ['Deterministic CFL', 'LR(0) Items'],
    ),
  ),
  Question(
    id: 'q_cn_19',
    paperId: 'paper_2023',
    paperTitle: 'GATE CSE 2023',
    branch: 'GATE CSE',
    year: 2023,
    questionNumber: 19,
    sourcePage: 7,
    subjectId: 'cn',
    topic: 'Transport Layer',
    subtopic: 'TCP Congestion Control',
    marks: 2,
    questionType: QuestionType.nat,
    questionText:
        'A TCP connection has MSS = 2 KB and current congestion window cwnd = 32 KB. A timeout occurs at t = 0. Assuming no further packet losses, how many RTTs are required for cwnd to reach 32 KB again?',
    natAnswer: 11,
    natTolerance: 0,
    verificationStatus: VerificationStatus.verifiedOfficial,
    classificationConfidence: 0.91,
    // Intentionally null to demonstrate graceful Groq unavailability & Retry!
    explanation: null,
  ),
  Question(
    id: 'q_toc_12',
    paperId: 'paper_2023',
    paperTitle: 'GATE CSE 2023',
    branch: 'GATE CSE',
    year: 2023,
    questionNumber: 12,
    sourcePage: 4,
    subjectId: 'toc',
    topic: 'Turing Machines',
    subtopic: 'Decidability',
    marks: 1,
    questionType: QuestionType.msq,
    questionText:
        'Which of the following decision problems are UNDECIDABLE for arbitrary Turing Machines M?',
    options: [
      QuestionOption(id: 'A', text: 'Does M halt on empty string ε?'),
      QuestionOption(id: 'B', text: 'Is L(M) regular?'),
      QuestionOption(id: 'C', text: 'Does M have at most 10 states?'),
      QuestionOption(id: 'D', text: 'Is L(M) empty?'),
    ],
    correctOptionIds: ['A', 'B', 'D'],
    verificationStatus: VerificationStatus.verifiedManual,
    classificationConfidence: 0.95,
    explanation: QuestionExplanation(
      simpleExplanation:
          "By Rice's Theorem, any non-trivial semantic property of the language L(M) recognized by a Turing Machine is undecidable. Syntactic properties of M's description (like state count) are decidable.",
      stepByStepSolution: [
        'A: Halting on ε is the classic undecidable Halting Problem reduction.',
        "B: Regularity of L(M) is a non-trivial semantic property → Undecidable by Rice's theorem.",
        'C: Counting states in the encoding of M is purely syntactic → Decidable.',
        "D: Emptiness of L(M) is a non-trivial semantic property → Undecidable by Rice's theorem.",
      ],
      formulasUsed: ["Rice's Theorem (Semantic vs Syntactic properties)"],
      whyOtherOptionsAreWrong: {
        'C': 'Syntactic property of the TM tuple <M>, easily checked by inspection.',
      },
      memoryTip:
          "Ask: 'Is this about L(M) or about M's code?' About L(M) and non-trivial => Undecidable!",
      commonMistake:
          "Applying Rice's Theorem to syntactic properties like number of states.",
      relatedConcepts: ['Recursively Enumerable Languages', 'Mapping Reduction'],
    ),
  ),
  Question(
    id: 'q_dm_04',
    paperId: 'paper_2023',
    paperTitle: 'GATE CSE 2023',
    branch: 'GATE CSE',
    year: 2023,
    questionNumber: 4,
    sourcePage: 2,
    subjectId: 'dm',
    topic: 'Graph Theory',
    subtopic: 'Planar Graphs',
    marks: 1,
    questionType: QuestionType.nat,
    questionText:
        'A connected planar simple graph has 10 vertices, each of degree 3. How many regions (faces) does a planar embedding of this graph have?',
    natAnswer: 7,
    natTolerance: 0,
    verificationStatus: VerificationStatus.provisional,
    classificationConfidence: 0.72,
    needsClassificationReview: true,
    explanation: QuestionExplanation(
      simpleExplanation:
          "Use the Handshaking Lemma to count edges from vertex degrees, then apply Euler's planar graph formula V - E + F = 2.",
      stepByStepSolution: [
        'Step 1: Sum of degrees = 10 × 3 = 30, so E = 30 / 2 = 15 edges.',
        "Step 2: Euler's formula for connected planar graphs: V - E + F = 2.",
        'Step 3: 10 - 15 + F = 2 => F = 7 regions.',
      ],
      formulasUsed: ['2E = sum(deg(v))', 'V - E + F = 2'],
      whyOtherOptionsAreWrong: {},
      memoryTip: 'Always include the unbounded outer region when counting faces F.',
      commonMistake: 'Forgetting to divide sum of degrees by 2 when computing E.',
      relatedConcepts: ["Euler's Formula", 'K5 and K3,3'],
    ),
  ),
  Question(
    id: 'q_em_02',
    paperId: 'paper_2022_s2',
    paperTitle: 'GATE CSE 2022 · Set 2',
    branch: 'GATE CSE',
    year: 2022,
    questionNumber: 2,
    sourcePage: 1,
    subjectId: 'em',
    topic: 'Linear Algebra',
    subtopic: 'Eigenvalues',
    marks: 1,
    questionType: QuestionType.mcq,
    questionText:
        'Let A be a 3×3 real matrix with eigenvalues 2, 3, and 5. What is the determinant of A² + A?',
    options: [
      QuestionOption(id: 'A', text: '120'),
      QuestionOption(id: 'B', text: '1800'),
      QuestionOption(id: 'C', text: '2160'),
      QuestionOption(id: 'D', text: '2400'),
    ],
    correctOptionIds: ['C'],
    verificationStatus: VerificationStatus.provisional,
    classificationConfidence: 0.84,
    explanation: QuestionExplanation(
      simpleExplanation:
          'If λ is an eigenvalue of A, then λ² + λ is an eigenvalue of A² + A. The determinant is the product of all eigenvalues.',
      stepByStepSolution: [
        'Step 1: Compute f(λ) = λ² + λ for each eigenvalue of A.',
        'Step 2: For λ = 2: 4 + 2 = 6. For λ = 3: 9 + 3 = 12. For λ = 5: 25 + 5 = 30.',
        'Step 3: det(A² + A) = 6 × 12 × 30 = 2160.',
      ],
      formulasUsed: ['eig(p(A)) = p(eig(A))', 'det(M) = product of eigenvalues'],
      whyOtherOptionsAreWrong: {
        'A': 'Only multiplied 2 × 3 × 5 × 4 instead of transforming each eigenvalue.',
        'B': 'Arithmetic slip on 6 × 12 × 30.',
        'D': 'Used λ² + 2λ instead of λ² + λ.',
      },
      memoryTip: 'Polynomial of a matrix transforms every eigenvalue by the exact same polynomial.',
      commonMistake: 'Computing det(A)² + det(A) instead of transforming individual eigenvalues.',
      relatedConcepts: ['Cayley-Hamilton Theorem', 'Trace of Matrix'],
    ),
  ),
  Question(
    id: 'q_ga_01',
    paperId: 'paper_2022_s2',
    paperTitle: 'GATE CSE 2022 · Set 2',
    branch: 'GATE CSE',
    year: 2022,
    questionNumber: 1,
    sourcePage: 1,
    subjectId: 'ga',
    topic: 'Quantitative Aptitude',
    subtopic: 'Percentages',
    marks: 1,
    questionType: QuestionType.nat,
    questionText:
        'If the price of a textbook increases by 25%, by what percentage must a student reduce consumption so that total expenditure remains unchanged?',
    natAnswer: 20,
    natTolerance: 0,
    verificationStatus: VerificationStatus.unmatched,
    classificationConfidence: 0.78,
    needsClassificationReview: true,
    explanation: QuestionExplanation(
      simpleExplanation:
          'Expenditure = Price × Quantity. When Price becomes 1.25P, Quantity must become Q / 1.25 = 0.8Q, which is a 20% reduction.',
      stepByStepSolution: [
        'Step 1: Let initial price = 100, quantity = 100 => expenditure = 10,000.',
        'Step 2: New price = 125. Required quantity = 10,000 / 125 = 80.',
        'Step 3: Percentage reduction = (100 - 80)% = 20%.',
      ],
      formulasUsed: ['Reduction % = (r / (100 + r)) × 100'],
      whyOtherOptionsAreWrong: {},
      memoryTip: '+25% (+1/4) increase requires -20% (-1/5) decrease to stay constant.',
      commonMistake: 'Answering 25% directly without adjusting the denominator.',
      relatedConcepts: ['Ratio and Proportion'],
    ),
  ),
];
