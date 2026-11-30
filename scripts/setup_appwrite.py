#!/usr/bin/env python3
"""Provision Appwrite database, collections, attributes, indexes, buckets,
and shared GATE CSE taxonomy matching PRD Section 7.

Usage:
  export APPWRITE_ENDPOINT="https://your-appwrite.example.com/v1"
  export APPWRITE_PROJECT_ID="your_project_id"
  export APPWRITE_API_KEY="standard_..."
  python scripts/setup_appwrite.py
"""

from __future__ import annotations

import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from typing import Any

DATABASE_ID = os.environ.get("APPWRITE_DATABASE_ID", "gateprep_db")

GATE_CSE_TAXONOMY: list[dict[str, Any]] = [
    {
        "id": "os",
        "name": "Operating Systems",
        "shortName": "OS",
        "topics": {
            "Process Management": ["Process States", "Context Switching", "Process Synchronization"],
            "CPU Scheduling": ["FCFS", "SJF", "Round Robin"],
            "Deadlocks": ["Banker's Algorithm", "Deadlock Prevention", "Deadlock Avoidance"],
            "Memory Management": ["Paging", "Segmentation", "Virtual Memory"],
            "File Systems": ["Disk Scheduling", "Inode Allocation"],
        },
    },
    {
        "id": "algo",
        "name": "Algorithms",
        "shortName": "Algorithms",
        "topics": {
            "Asymptotic Analysis": ["Time Complexity", "Recurrence Relations"],
            "Divide and Conquer": ["Quick Sort", "Merge Sort", "Binary Search"],
            "Greedy Algorithms": ["Huffman Coding", "MST", "Dijkstra"],
            "Dynamic Programming": ["LCS", "Knapsack", "Matrix Chain"],
            "Graph Algorithms": ["BFS & DFS", "Topological Sort", "Shortest Paths"],
        },
    },
    {
        "id": "pds",
        "name": "Programming and Data Structures",
        "shortName": "PDS",
        "topics": {
            "C Programming": ["Pointers", "Recursion", "Storage Classes"],
            "Linear Structures": ["Arrays", "Stacks", "Queues", "Linked Lists"],
            "Trees": ["Binary Search Trees", "AVL Trees", "Heaps"],
            "Hashing": ["Open Addressing", "Chaining"],
        },
    },
    {
        "id": "dbms",
        "name": "Database Management Systems",
        "shortName": "DBMS",
        "topics": {
            "Relational Model": ["Relational Algebra", "SQL Queries"],
            "Normalization": ["Functional Dependencies", "BCNF & 3NF"],
            "Transactions": ["Conflict Serializability", "2PL Locking"],
            "Indexing": ["B+ Trees", "File Organization"],
        },
    },
    {
        "id": "cn",
        "name": "Computer Networks",
        "shortName": "CN",
        "topics": {
            "Data Link Layer": ["Framing", "Error Detection", "Sliding Window"],
            "Network Layer": ["IPv4 Subnetting", "CIDR", "Routing"],
            "Transport Layer": ["TCP Congestion Control", "Flow Control"],
            "Application Layer": ["DNS", "HTTP", "SMTP"],
        },
    },
    {
        "id": "toc",
        "name": "Theory of Computation",
        "shortName": "TOC",
        "topics": {
            "Finite Automata": ["DFA & NFA", "Regular Expressions", "Pumping Lemma"],
            "Context-Free Languages": ["CFG", "PDA", "Closure Properties"],
            "Turing Machines": ["Decidability", "Undecidability", "Reducibility"],
        },
    },
    {
        "id": "cd",
        "name": "Compiler Design",
        "shortName": "Compiler",
        "topics": {
            "Lexical Analysis": ["Tokenization", "Finite State Scanners"],
            "Parsing": ["LL(1) Parsing", "LR(0) & SLR", "LALR(1)"],
            "Syntax-Directed Translation": ["S-Attributed", "L-Attributed"],
            "Code Optimization": ["DAG", "Liveness Analysis"],
        },
    },
    {
        "id": "coa",
        "name": "Computer Organization and Architecture",
        "shortName": "COA",
        "topics": {
            "Pipelining": ["Data Hazards", "Branch Prediction", "Speedup"],
            "Memory Hierarchy": ["Cache Mapping", "AMAT", "TLB"],
            "Instruction Set": ["Addressing Modes", "ALU Control"],
        },
    },
    {
        "id": "dl",
        "name": "Digital Logic",
        "shortName": "Digital Logic",
        "topics": {
            "Boolean Algebra": ["K-Maps", "Minimization"],
            "Combinational Circuits": ["Multiplexers", "Adders"],
            "Sequential Circuits": ["Flip-Flops", "Counters", "FSM"],
            "Number Systems": ["2's Complement", "IEEE 754"],
        },
    },
    {
        "id": "dm",
        "name": "Discrete Mathematics",
        "shortName": "Discrete Math",
        "topics": {
            "Propositional & First-Order Logic": ["Predicates", "Inference Rules"],
            "Sets, Relations & Functions": ["Equivalence", "Partial Orders", "Lattices"],
            "Combinatorics": ["Permutations", "Generating Functions"],
            "Graph Theory": ["Planar Graphs", "Chromatic Number", "Connectivity"],
        },
    },
    {
        "id": "em",
        "name": "Engineering Mathematics",
        "shortName": "Engg Math",
        "topics": {
            "Linear Algebra": ["Eigenvalues", "Matrix Rank", "Linear Systems"],
            "Calculus": ["Limits", "Maxima & Minima", "Integration"],
            "Probability & Statistics": ["Bayes Theorem", "Random Variables"],
        },
    },
    {
        "id": "ga",
        "name": "General Aptitude",
        "shortName": "Aptitude",
        "topics": {
            "Quantitative Aptitude": ["Percentages", "Time & Work", "Geometry"],
            "Analytical Reasoning": ["Data Interpretation", "Spatial Aptitude"],
            "Verbal Ability": ["Grammar", "Reading Comprehension"],
        },
    },
]


class AppwriteAdminClient:
    def __init__(self, endpoint: str, project_id: str, api_key: str) -> None:
        self.endpoint = endpoint.rstrip("/")
        self.headers = {
            "X-Appwrite-Project": project_id,
            "X-Appwrite-Key": api_key,
            "Content-Type": "application/json",
            "Accept": "application/json",
            "User-Agent": "gateprep-appwrite-setup/1.0",
        }

    def request(
        self,
        method: str,
        path: str,
        payload: dict[str, Any] | None = None,
        allow_conflict: bool = True,
    ) -> dict[str, Any] | None:
        url = f"{self.endpoint}{path}"
        data = json.dumps(payload).encode("utf-8") if payload is not None else None
        req = urllib.request.Request(url, data=data, headers=self.headers, method=method)
        try:
            with urllib.request.urlopen(req, timeout=30) as resp:
                raw = resp.read().decode("utf-8")
                return json.loads(raw) if raw else None
        except urllib.error.HTTPError as err:
            body = err.read().decode("utf-8", errors="replace")
            if allow_conflict and err.code == 409:
                return None
            raise RuntimeError(f"{method} {path} -> HTTP {err.code}: {body}") from err


def slugify(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def wait_for_columns(client: AppwriteAdminClient, table_id: str) -> None:
    for _ in range(30):
        res = client.request(
            "GET",
            f"/tablesdb/{DATABASE_ID}/tables/{table_id}/columns",
            allow_conflict=False,
        )
        cols = (res or {}).get("columns", [])
        pending = [c for c in cols if c.get("status") != "available"]
        if not pending:
            return
        time.sleep(0.5)
    raise RuntimeError(f"Timed out waiting for columns on {table_id}")


def ensure_table(
    client: AppwriteAdminClient,
    table_id: str,
    name: str,
    permissions: list[str],
    row_security: bool,
    columns: list[tuple[str, dict[str, Any]]],
    indexes: list[dict[str, Any]],
) -> None:
    created = client.request(
        "POST",
        f"/tablesdb/{DATABASE_ID}/tables",
        {
            "tableId": table_id,
            "name": name,
            "permissions": permissions,
            "rowSecurity": row_security,
            "enabled": True,
        },
    )
    print(f"  Table '{table_id}': {'created' if created else 'exists'}")

    for col_type, col_body in columns:
        client.request(
            "POST",
            f"/tablesdb/{DATABASE_ID}/tables/{table_id}/columns/{col_type}",
            col_body,
        )

    wait_for_columns(client, table_id)

    for idx in indexes:
        idx_payload = dict(idx)
        if "attributes" in idx_payload and "columns" not in idx_payload:
            idx_payload["columns"] = idx_payload.pop("attributes")
        client.request(
            "POST",
            f"/tablesdb/{DATABASE_ID}/tables/{table_id}/indexes",
            idx_payload,
        )


def seed_taxonomy(client: AppwriteAdminClient) -> None:
    print("Seeding shared GATE CSE subjects & topics...")
    for s_order, subject in enumerate(GATE_CSE_TAXONOMY, start=1):
        sid = subject["id"]
        client.request(
            "POST",
            f"/tablesdb/{DATABASE_ID}/tables/subjects/rows",
            {
                "rowId": sid,
                "data": {
                    "branch": "GATE CSE",
                    "name": subject["name"],
                    "shortName": subject["shortName"],
                    "slug": sid,
                    "displayOrder": s_order,
                    "isActive": True,
                },
            },
        )
        for t_order, (topic_name, subtopics) in enumerate(subject["topics"].items(), start=1):
            topic_id = f"{sid}_{slugify(topic_name)}"[:36]
            client.request(
                "POST",
                f"/tablesdb/{DATABASE_ID}/tables/topics/rows",
                {
                    "rowId": topic_id,
                    "data": {
                        "branch": "GATE CSE",
                        "subjectId": sid,
                        "name": topic_name,
                        "slug": slugify(topic_name),
                        "displayOrder": t_order,
                        "isActive": True,
                    },
                },
            )
            for st_order, sub_name in enumerate(subtopics, start=1):
                sub_id = f"{sid}_{slugify(topic_name)}_{slugify(sub_name)}"[:36]
                client.request(
                    "POST",
                    f"/tablesdb/{DATABASE_ID}/tables/topics/rows",
                    {
                        "rowId": sub_id,
                        "data": {
                            "branch": "GATE CSE",
                            "subjectId": sid,
                            "parentTopicId": topic_id,
                            "name": sub_name,
                            "slug": slugify(sub_name),
                            "displayOrder": st_order,
                            "isActive": True,
                        },
                    },
                )


def main() -> int:
    endpoint = os.environ.get("APPWRITE_ENDPOINT", "").strip()
    project_id = os.environ.get("APPWRITE_PROJECT_ID", "").strip()
    api_key = os.environ.get("APPWRITE_API_KEY", "").strip()

    if not endpoint or not project_id or not api_key:
        print(
            "Missing required environment variables: APPWRITE_ENDPOINT, APPWRITE_PROJECT_ID, APPWRITE_API_KEY",
            file=sys.stderr,
        )
        return 1

    client = AppwriteAdminClient(endpoint, project_id, api_key)

    print(f"Provisioning Appwrite database '{DATABASE_ID}'...")
    client.request("POST", "/tablesdb", {"databaseId": DATABASE_ID, "name": "GATE PYQ Analyzer DB"})

    print("Provisioning storage buckets...")
    client.request(
        "POST",
        "/storage/buckets",
        {
            "bucketId": "paper_pdfs",
            "name": "GATE Paper PDFs",
            "permissions": ['create("users")'],
            "fileSecurity": True,
            "enabled": True,
            "maximumFileSize": 30000000,
            "allowedFileExtensions": ["pdf"],
        },
    )
    client.request(
        "POST",
        "/storage/buckets",
        {
            "bucketId": "question_diagrams",
            "name": "Question Diagrams",
            "permissions": ['create("users")'],
            "fileSecurity": True,
            "enabled": True,
            "maximumFileSize": 10485760,
            "allowedFileExtensions": ["png", "jpg", "jpeg", "webp"],
        },
    )

    user_create = ['create("users")']
    shared_read = ['read("users")']

    print("Provisioning tables...")
    ensure_table(
        client,
        "user_profiles",
        "User Profiles",
        user_create,
        True,
        [
            ("string", {"key": "userId", "size": 64, "required": True}),
            ("string", {"key": "displayName", "size": 128, "required": True}),
            ("string", {"key": "email", "size": 255, "required": True}),
            ("string", {"key": "targetBranch", "size": 64, "required": True}),
            ("integer", {"key": "targetExamYear", "required": False, "default": 2026}),
            ("boolean", {"key": "autoExpandExplanation", "required": False, "default": True}),
            ("string", {"key": "createdAt", "size": 64, "required": True}),
            ("string", {"key": "updatedAt", "size": 64, "required": True}),
        ],
        [{"key": "idx_user_id", "type": "unique", "attributes": ["userId"]}],
    )

    ensure_table(
        client,
        "uploaded_papers",
        "Uploaded Papers",
        user_create,
        True,
        [
            ("string", {"key": "ownerId", "size": 64, "required": True}),
            ("string", {"key": "examName", "size": 64, "required": True}),
            ("string", {"key": "branch", "size": 64, "required": True}),
            ("integer", {"key": "year", "required": True}),
            ("string", {"key": "session", "size": 64, "required": False}),
            ("string", {"key": "questionPdfFileId", "size": 64, "required": True}),
            ("string", {"key": "questionPdfName", "size": 255, "required": True}),
            ("float", {"key": "questionPdfSizeMb", "required": False, "default": 0.0}),
            ("string", {"key": "answerKeyPdfFileId", "size": 64, "required": False}),
            ("string", {"key": "answerKeyPdfName", "size": 255, "required": False}),
            ("string", {"key": "processingStatus", "size": 32, "required": True}),
            ("string", {"key": "processingJobId", "size": 64, "required": False}),
            ("integer", {"key": "processingVersion", "required": False, "default": 1}),
            ("integer", {"key": "progress", "required": False, "default": 0}),
            ("string", {"key": "statusMessage", "size": 512, "required": False}),
            ("string", {"key": "errorMessage", "size": 1024, "required": False}),
            ("integer", {"key": "totalQuestions", "required": False, "default": 0}),
            ("integer", {"key": "uncertainCount", "required": False, "default": 0}),
            ("string", {"key": "createdAt", "size": 64, "required": True}),
            ("string", {"key": "updatedAt", "size": 64, "required": True}),
        ],
        [{"key": "idx_owner_created", "type": "key", "attributes": ["ownerId", "createdAt"], "orders": ["ASC", "DESC"]}],
    )

    ensure_table(
        client,
        "subjects",
        "Subjects",
        shared_read,
        False,
        [
            ("string", {"key": "branch", "size": 64, "required": True}),
            ("string", {"key": "name", "size": 128, "required": True}),
            ("string", {"key": "shortName", "size": 32, "required": True}),
            ("string", {"key": "slug", "size": 64, "required": True}),
            ("integer", {"key": "displayOrder", "required": True}),
            ("boolean", {"key": "isActive", "required": True}),
        ],
        [{"key": "idx_branch_order", "type": "key", "attributes": ["branch", "displayOrder"]}],
    )

    ensure_table(
        client,
        "topics",
        "Topics",
        shared_read,
        False,
        [
            ("string", {"key": "branch", "size": 64, "required": True}),
            ("string", {"key": "subjectId", "size": 64, "required": True}),
            ("string", {"key": "parentTopicId", "size": 64, "required": False}),
            ("string", {"key": "name", "size": 128, "required": True}),
            ("string", {"key": "slug", "size": 128, "required": True}),
            ("integer", {"key": "displayOrder", "required": True}),
            ("boolean", {"key": "isActive", "required": True}),
        ],
        [{"key": "idx_subject_parent", "type": "key", "attributes": ["subjectId", "parentTopicId"]}],
    )

    ensure_table(
        client,
        "questions",
        "Questions",
        user_create,
        True,
        [
            ("string", {"key": "ownerId", "size": 64, "required": True}),
            ("string", {"key": "paperId", "size": 64, "required": True}),
            ("string", {"key": "paperTitle", "size": 96, "required": False}),
            ("string", {"key": "branch", "size": 32, "required": True}),
            ("integer", {"key": "year", "required": True}),
            ("integer", {"key": "questionNumber", "required": True}),
            ("integer", {"key": "sourcePage", "required": True}),
            ("string", {"key": "subjectId", "size": 32, "required": True}),
            ("string", {"key": "topicId", "size": 96, "required": True}),
            ("string", {"key": "subtopicId", "size": 96, "required": False}),
            ("integer", {"key": "marks", "required": True}),
            ("string", {"key": "questionType", "size": 16, "required": True}),
            ("string", {"key": "questionText", "size": 4096, "required": True}),
            ("string", {"key": "codeOrTableSnippet", "size": 2048, "required": False}),
            ("string", {"key": "options", "size": 2048, "required": False}),
            ("string", {"key": "diagramFileIds", "size": 64, "required": False, "array": True}),
            ("string", {"key": "correctAnswer", "size": 512, "required": False}),
            ("string", {"key": "answerSource", "size": 32, "required": False}),
            ("string", {"key": "verificationStatus", "size": 32, "required": True}),
            ("float", {"key": "extractionConfidence", "required": False, "default": 1.0}),
            ("float", {"key": "classificationConfidence", "required": False, "default": 0.95}),
            ("boolean", {"key": "needsClassificationReview", "required": False, "default": False}),
            ("string", {"key": "createdAt", "size": 40, "required": True}),
            ("string", {"key": "updatedAt", "size": 40, "required": True}),
        ],
        [
            {"key": "idx_owner_paper", "type": "key", "attributes": ["ownerId", "paperId"]},
            {"key": "idx_owner_subject", "type": "key", "attributes": ["ownerId", "subjectId"]},
            {"key": "idx_owner_year", "type": "key", "attributes": ["ownerId", "year"]},
        ],
    )

    ensure_table(
        client,
        "question_explanations",
        "Question Explanations",
        user_create,
        True,
        [
            ("string", {"key": "ownerId", "size": 64, "required": True}),
            ("string", {"key": "questionId", "size": 64, "required": True}),
            ("string", {"key": "simpleExplanation", "size": 3072, "required": True}),
            ("string", {"key": "stepByStepSolution", "size": 4096, "required": False}),
            ("string", {"key": "formulas", "size": 1024, "required": False}),
            ("string", {"key": "optionExplanations", "size": 2048, "required": False}),
            ("string", {"key": "memoryTip", "size": 512, "required": False}),
            ("string", {"key": "commonMistake", "size": 512, "required": False}),
            ("string", {"key": "relatedConcepts", "size": 512, "required": False}),
            ("string", {"key": "provider", "size": 32, "required": False}),
            ("string", {"key": "model", "size": 64, "required": False}),
            ("string", {"key": "promptVersion", "size": 32, "required": False}),
            ("string", {"key": "generationStatus", "size": 32, "required": True}),
            ("string", {"key": "createdAt", "size": 40, "required": True}),
            ("string", {"key": "updatedAt", "size": 40, "required": True}),
        ],
        [{"key": "idx_owner_question", "type": "key", "attributes": ["ownerId", "questionId"]}],
    )

    ensure_table(
        client,
        "user_attempts",
        "User Attempts",
        user_create,
        True,
        [
            ("string", {"key": "ownerId", "size": 64, "required": True}),
            ("string", {"key": "questionId", "size": 64, "required": True}),
            ("string", {"key": "selectedAnswer", "size": 512, "required": True}),
            ("boolean", {"key": "isCorrect", "required": False}),
            ("integer", {"key": "timeTakenSeconds", "required": False}),
            ("string", {"key": "attemptedAt", "size": 64, "required": True}),
            ("string", {"key": "practiceSessionId", "size": 64, "required": False}),
        ],
        [
            {"key": "idx_owner_attempted", "type": "key", "attributes": ["ownerId", "attemptedAt"], "orders": ["ASC", "DESC"]},
            {"key": "idx_owner_question", "type": "key", "attributes": ["ownerId", "questionId"]},
        ],
    )

    ensure_table(
        client,
        "bookmarks",
        "Bookmarks",
        user_create,
        True,
        [
            ("string", {"key": "ownerId", "size": 64, "required": True}),
            ("string", {"key": "questionId", "size": 64, "required": True}),
            ("string", {"key": "kind", "size": 32, "required": False, "default": "bookmark"}),
            ("string", {"key": "createdAt", "size": 64, "required": True}),
        ],
        [
            {"key": "idx_owner_kind", "type": "key", "attributes": ["ownerId", "kind"]},
            {"key": "idx_owner_q_kind", "type": "unique", "attributes": ["ownerId", "questionId", "kind"]},
        ],
    )

    ensure_table(
        client,
        "processing_jobs",
        "Processing Jobs",
        user_create,
        True,
        [
            ("string", {"key": "ownerId", "size": 64, "required": True}),
            ("string", {"key": "paperId", "size": 64, "required": True}),
            ("string", {"key": "jobType", "size": 32, "required": True}),
            ("string", {"key": "status", "size": 32, "required": True}),
            ("integer", {"key": "progress", "required": False, "default": 0}),
            ("string", {"key": "errorCode", "size": 64, "required": False}),
            ("string", {"key": "errorMessage", "size": 1024, "required": False}),
            ("integer", {"key": "attemptCount", "required": False, "default": 1}),
            ("string", {"key": "startedAt", "size": 64, "required": False}),
            ("string", {"key": "completedAt", "size": 64, "required": False}),
            ("string", {"key": "createdAt", "size": 64, "required": True}),
        ],
        [{"key": "idx_owner_paper", "type": "key", "attributes": ["ownerId", "paperId"]}],
    )

    seed_taxonomy(client)
    print("Appwrite provisioning complete.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
