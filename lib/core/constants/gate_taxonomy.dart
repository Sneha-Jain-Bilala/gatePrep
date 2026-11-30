import 'package:flutter/material.dart';

/// Controlled GATE CSE taxonomy defined in PRD Section 4.5 & 4.7.
class GateSubject {
  const GateSubject({
    required this.id,
    required this.name,
    required this.shortName,
    required this.icon,
    required this.topics,
  });

  final String id;
  final String name;
  final String shortName;
  final IconData icon;
  final Map<String, List<String>> topics;
}

class GateTaxonomy {
  GateTaxonomy._();

  static const List<String> supportedBranches = [
    'GATE CSE',
    'GATE DA (Planned)',
    'GATE ECE (Planned)',
  ];

  static const List<GateSubject> cseSubjects = [
    GateSubject(
      id: 'os',
      name: 'Operating Systems',
      shortName: 'OS',
      icon: Icons.memory_rounded,
      topics: {
        'Process Management': [
          'Process States',
          'Context Switching',
          'Process Synchronization',
        ],
        'CPU Scheduling': ['FCFS', 'SJF', 'Round Robin'],
        'Deadlocks': [
          "Banker's Algorithm",
          'Deadlock Prevention',
          'Deadlock Avoidance',
        ],
        'Memory Management': ['Paging', 'Segmentation', 'Virtual Memory'],
        'File Systems': ['Disk Scheduling', 'Inode Allocation'],
      },
    ),
    GateSubject(
      id: 'algo',
      name: 'Algorithms',
      shortName: 'Algorithms',
      icon: Icons.account_tree_rounded,
      topics: {
        'Asymptotic Analysis': ['Time Complexity', 'Recurrence Relations'],
        'Divide and Conquer': ['Quick Sort', 'Merge Sort', 'Binary Search'],
        'Greedy Algorithms': ['Huffman Coding', 'MST', 'Dijkstra'],
        'Dynamic Programming': ['LCS', 'Knapsack', 'Matrix Chain'],
        'Graph Algorithms': ['BFS & DFS', 'Topological Sort', 'Shortest Paths'],
      },
    ),
    GateSubject(
      id: 'pds',
      name: 'Programming and Data Structures',
      shortName: 'PDS',
      icon: Icons.code_rounded,
      topics: {
        'C Programming': ['Pointers', 'Recursion', 'Storage Classes'],
        'Linear Structures': ['Arrays', 'Stacks', 'Queues', 'Linked Lists'],
        'Trees': ['Binary Search Trees', 'AVL Trees', 'Heaps'],
        'Hashing': ['Open Addressing', 'Chaining'],
      },
    ),
    GateSubject(
      id: 'dbms',
      name: 'Database Management Systems',
      shortName: 'DBMS',
      icon: Icons.storage_rounded,
      topics: {
        'Relational Model': ['Relational Algebra', 'SQL Queries'],
        'Normalization': ['Functional Dependencies', 'BCNF & 3NF'],
        'Transactions': ['Conflict Serializability', '2PL Locking'],
        'Indexing': ['B+ Trees', 'File Organization'],
      },
    ),
    GateSubject(
      id: 'cn',
      name: 'Computer Networks',
      shortName: 'CN',
      icon: Icons.hub_rounded,
      topics: {
        'Data Link Layer': ['Framing', 'Error Detection', 'Sliding Window'],
        'Network Layer': ['IPv4 Subnetting', 'CIDR', 'Routing'],
        'Transport Layer': ['TCP Congestion Control', 'Flow Control'],
        'Application Layer': ['DNS', 'HTTP', 'SMTP'],
      },
    ),
    GateSubject(
      id: 'toc',
      name: 'Theory of Computation',
      shortName: 'TOC',
      icon: Icons.all_inclusive_rounded,
      topics: {
        'Finite Automata': ['DFA & NFA', 'Regular Expressions', 'Pumping Lemma'],
        'Context-Free Languages': ['CFG', 'PDA', 'Closure Properties'],
        'Turing Machines': ['Decidability', 'Undecidability', 'Reducibility'],
      },
    ),
    GateSubject(
      id: 'cd',
      name: 'Compiler Design',
      shortName: 'Compiler',
      icon: Icons.build_circle_outlined,
      topics: {
        'Lexical Analysis': ['Tokenization', 'Finite State Scanners'],
        'Parsing': ['LL(1) Parsing', 'LR(0) & SLR', 'LALR(1)'],
        'Syntax-Directed Translation': ['S-Attributed', 'L-Attributed'],
        'Code Optimization': ['DAG', 'Liveness Analysis'],
      },
    ),
    GateSubject(
      id: 'coa',
      name: 'Computer Organization and Architecture',
      shortName: 'COA',
      icon: Icons.developer_board_rounded,
      topics: {
        'Pipelining': ['Data Hazards', 'Branch Prediction', 'Speedup'],
        'Memory Hierarchy': ['Cache Mapping', 'AMAT', 'TLB'],
        'Instruction Set': ['Addressing Modes', 'ALU Control'],
      },
    ),
    GateSubject(
      id: 'dl',
      name: 'Digital Logic',
      shortName: 'Digital Logic',
      icon: Icons.electrical_services_rounded,
      topics: {
        'Boolean Algebra': ['K-Maps', 'Minimization'],
        'Combinational Circuits': ['Multiplexers', 'Adders'],
        'Sequential Circuits': ['Flip-Flops', 'Counters', 'FSM'],
        'Number Systems': ["2's Complement", 'IEEE 754'],
      },
    ),
    GateSubject(
      id: 'dm',
      name: 'Discrete Mathematics',
      shortName: 'Discrete Math',
      icon: Icons.functions_rounded,
      topics: {
        'Propositional & First-Order Logic': ['Predicates', 'Inference Rules'],
        'Sets, Relations & Functions': ['Equivalence', 'Partial Orders', 'Lattices'],
        'Combinatorics': ['Permutations', 'Generating Functions'],
        'Graph Theory': ['Planar Graphs', 'Chromatic Number', 'Connectivity'],
      },
    ),
    GateSubject(
      id: 'em',
      name: 'Engineering Mathematics',
      shortName: 'Engg Math',
      icon: Icons.calculate_rounded,
      topics: {
        'Linear Algebra': ['Eigenvalues', 'Matrix Rank', 'Linear Systems'],
        'Calculus': ['Limits', 'Maxima & Minima', 'Integration'],
        'Probability & Statistics': ['Bayes Theorem', 'Random Variables'],
      },
    ),
    GateSubject(
      id: 'ga',
      name: 'General Aptitude',
      shortName: 'Aptitude',
      icon: Icons.psychology_rounded,
      topics: {
        'Quantitative Aptitude': ['Percentages', 'Time & Work', 'Geometry'],
        'Analytical Reasoning': ['Data Interpretation', 'Spatial Aptitude'],
        'Verbal Ability': ['Grammar', 'Reading Comprehension'],
      },
    ),
  ];

  static GateSubject byId(String id) {
    return cseSubjects.firstWhere(
      (subject) => subject.id == id,
      orElse: () => cseSubjects.first,
    );
  }
}
