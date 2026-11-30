# Product Requirements Document (PRD)

# GATE PYQ Analyzer -- Flutter Application

**Version:** 1.1\
**Status:** Development-ready product specification\
**Primary platform:** Android\
**Application framework:** Flutter (Dart)\
**Backend:** Existing self-hosted Appwrite instance\
**AI provider:** Groq API (free-tier access, subject to Groq's current
limits)\
**PDF processing service:** Python + FastAPI\
**Document scope:** Native Flutter mobile application only

------------------------------------------------------------------------

## 1. Product Overview

### 1.1 Product vision

Build a native Flutter mobile application that converts GATE
previous-year question paper PDFs into an organized, interactive
question bank.

A student should be able to upload a question paper, optionally upload
its official answer key, and have the system extract and organize
questions by:

1.  GATE paper/branch
2.  Subject
3.  Marks (1-mark or 2-mark)
4.  Topic
5.  Subtopic
6.  Question type (MCQ, MSQ, or NAT)

Students should then be able to attempt questions inside the app, submit
answers, see whether they are correct, read a simple explanation, and
learn a short memory tip or solving trick.

### 1.2 Problem statement

GATE aspirants commonly keep previous-year papers and answer keys in
separate PDFs. Finding questions from a particular topic, checking
answers, understanding solutions, and tracking weak areas can require
substantial manual effort.

The application will reduce this effort by transforming uploaded papers
into searchable, categorized practice material.

### 1.3 Product goals

-   Make uploading and organizing PYQ PDFs simple.
-   Automatically extract questions and their options.
-   Classify questions by subject, marks, topic, and subtopic.
-   Match questions with official answer keys when supplied.
-   Provide reliable answer checking for MCQ, MSQ, and NAT.
-   Use Groq-powered AI assistance to generate explanations and memory
    tips.
-   Track attempts and topic-wise performance.
-   Keep the architecture extensible to additional GATE branches.

### 1.4 Non-goals

The initial product is not intended to provide: - A web application or
PWA. - Live classes or video lectures. - Social networking or discussion
forums. - A general-purpose AI chatbot. - Paid subscriptions or payment
processing. - A native desktop application.

**Platform constraint:** This PRD specifies a Flutter mobile application
only. Do not build a PWA, React frontend, website, or separate web
client as part of this scope. The backend APIs should remain
platform-independent, but the product UI and user experience must be
implemented in Flutter.

------------------------------------------------------------------------

## 2. Target Users and Initial Scope

### 2.1 Target users

-   GATE aspirants.
-   Undergraduate engineering students.
-   Students who prepare using previous-year question papers.
-   Students who want subject-wise and topic-wise practice.

### 2.2 Initial examination scope

The first release should focus on **GATE Computer Science and
Information Technology (CSE)**.

The data model should allow other GATE papers/branches to be added later
without redesigning the core question system.

### 2.3 Initial user model

The first release can support individual student accounts. Each
student's private uploads, practice attempts, bookmarks, and progress
must be associated with their authenticated Appwrite user ID.

------------------------------------------------------------------------

## 3. Core User Journey

1.  Student creates an account or logs in.
2.  Student opens the Papers section.
3.  Student uploads a GATE question paper PDF.
4.  Student optionally uploads the matching answer-key PDF.
5.  The app displays upload and processing status.
6.  A backend worker extracts questions and classifies them.
7.  The student reviews the processed paper and corrects uncertain
    classifications if needed.
8.  The student opens a subject.
9.  The student filters by marks, topic, year, or question type.
10. The student attempts a question.
11. The app checks the answer against a verified answer record.
12. The app displays the result, explanation, and memory tip.
13. The attempt is saved and reflected in performance analytics.

------------------------------------------------------------------------

## 4. Functional Requirements

### 4.1 Authentication and profile

Use Appwrite Authentication through the official Flutter SDK.

Requirements: - Email and password registration. - Login and logout. -
Password recovery. - Persistent authenticated session. - Profile
screen. - User preferences, including target GATE branch. -
Account-specific data access.

Acceptance criteria: - A user can register, log in, and log out. - A
user's private data is not accessible to another user. - A session is
restored after restarting the app when the Appwrite session remains
valid. - Authentication errors are shown in clear, user-friendly
language.

### 4.2 Home dashboard

The dashboard should provide a concise view of preparation progress.

Display: - Number of uploaded papers. - Number of extracted questions. -
Number of questions attempted. - Correct and incorrect answers. -
Overall accuracy. - Recently uploaded papers. - Continue-practising
shortcut. - Weak topics or topics needing revision.

Dashboard values must be calculated from saved records and must not be
fabricated or inferred from incomplete data.

### 4.3 PDF upload and paper management

Users can upload: - A question paper PDF. - An official answer-key
PDF. - Both files together.

Requirements: - Select PDFs using the device file picker. - Validate
file extension and MIME type. - Display filename and file size before
upload. - Show upload progress. - Allow retry after upload failure. -
Show processing status. - Allow users to open paper details. - Allow
deletion of a paper and its associated private records, subject to
confirmation. - Prevent accidental duplicate processing where possible.

Paper metadata: - Paper ID. - Owner user ID. - Exam name. - GATE
branch. - Year. - Session or paper code, if applicable. - Question paper
storage file ID. - Answer-key storage file ID, if supplied. - Upload
timestamp. - Processing status. - Processing error, if any. - Processing
version.

Processing statuses: - `uploaded` - `queued` - `extracting` -
`classifying` - `matching_answers` - `completed` - `needs_review` -
`failed`

The app must distinguish a successfully uploaded PDF from a successfully
processed paper.

### 4.4 PDF extraction and processing

PDF processing must run on the backend, not on the Flutter UI thread.

Recommended processing components: - Python. - FastAPI. - PyMuPDF for
text extraction. - Tesseract OCR for scanned pages, where appropriate. -
Image extraction for diagrams and figures. - Groq API for structured
classification and explanation tasks.

Processing workflow: 1. Flutter uploads the original PDF to Appwrite
Storage. 2. Flutter creates or requests a processing job. 3. Backend
verifies the user's authorization and file reference. 4. Backend
downloads the PDF using server-side credentials. 5. Backend extracts
text, page numbers, question numbers, options, marks, and relevant
layout information. 6. OCR is used for scanned pages when text
extraction is insufficient. 7. The processing service identifies
question boundaries. 8. The service identifies MCQ, MSQ, or NAT question
type. 9. Questions are classified into subject, topic, and subtopic. 10.
If an answer key is available, the service attempts to match answers.
11. Structured question records are saved in Appwrite. 12. Processing
status is updated. 13. Flutter displays the completed or needs-review
state.

Extraction requirements: - Preserve mathematical expressions as
accurately as possible. - Preserve option labels and option order. -
Preserve tables, code snippets, and diagrams where possible. - Store
source page number and original question number. - Flag uncertain
extraction or classification. - Avoid silently dropping questions. -
Support retrying failed jobs. - Make processing idempotent so retrying a
job does not create duplicate questions.

If a PDF is password-protected, corrupted, unsupported, or unreadable,
show a useful error and explain what the user can do.

### 4.5 Subject classification

The system should initially support the GATE CSE subject taxonomy,
including:

-   Engineering Mathematics
-   Discrete Mathematics
-   Digital Logic
-   Computer Organization and Architecture
-   Programming and Data Structures
-   Algorithms
-   Theory of Computation
-   Compiler Design
-   Operating Systems
-   Database Management Systems
-   Computer Networks
-   General Aptitude

Classification hierarchy:

`Branch → Subject → Topic → Subtopic → Questions`

Requirements: - Each question should have one primary subject. - A
question may optionally have secondary topic tags. - Classification
should use a controlled taxonomy rather than creating arbitrary topic
names for every question. - Users should be able to correct subject,
topic, and subtopic. - The system should store classification confidence
and verification status. - Uncertain classifications must be marked for
review.

### 4.6 Marks-wise organization

Support the standard GATE question marks categories: - 1 mark. - 2
marks.

Requirements: - Extract marks from the source paper where possible. - Do
not infer marks from question number alone. - Allow manual correction. -
Allow filtering by marks within a subject or topic. - Preserve the
original marks value in the question record.

### 4.7 Topic-wise and subtopic-wise organization

Example taxonomy:

**Operating Systems** - Process Management - Process States - Context
Switching - Process Synchronization - CPU Scheduling - FCFS - SJF -
Round Robin - Deadlocks - Banker's Algorithm - Deadlock Prevention -
Deadlock Avoidance - Memory Management - Paging - Segmentation - Virtual
Memory - File Systems

The taxonomy should be editable by an authorized administrator or
through a controlled configuration process. AI may suggest a new topic,
but should not automatically create unlimited inconsistent topic labels.

### 4.8 Question types and practice engine

The practice engine must support all three GATE question types.

#### MCQ -- Multiple Choice Question

-   Display single-select options.
-   Allow exactly one selected option.
-   Submit the selected option.
-   Compare with the verified correct option.

#### MSQ -- Multiple Select Question

-   Display multi-select options.
-   Allow multiple selections.
-   Compare the selected set with the official correct set.
-   Do not award partial correctness unless a specific official
    evaluation rule is configured.

#### NAT -- Numerical Answer Type

-   Provide a numeric input.
-   Support integer and decimal values.
-   Validate against the official accepted value or range.
-   Store accepted tolerance/range when supplied by a trusted source.
-   Do not assume a tolerance if none is known.

Question screen elements: - Question number. - Source paper and year. -
Subject and topic. - Marks. - Question text. - Options or numerical
input. - Submit button. - Next and previous navigation. - Bookmark
control. - Mark-for-review control. - Explanation visibility after
submission, according to practice mode.

The UI must support mathematical notation, code blocks, tables, and
question diagrams. Use an appropriate Flutter rendering approach and
provide a readable fallback for content that cannot be rendered
perfectly.

### 4.9 Answer verification and feedback

Answer sources must be tracked.

Priority: 1. Official answer key supplied by the user or obtained from a
verified source. 2. Manually verified answer entered by an authorized
editor. 3. AI-suggested answer, explicitly marked provisional and
unverified.

The app must never present an AI-generated answer as an official answer.

After submission, display: - Correct or incorrect status. - Correct
answer, if verified. - Explanation. - Step-by-step solution where
applicable. - Formula used. - Memory tip. - Common mistake to avoid. -
Answer verification status.

If the answer is unverified: - Clearly label it as unverified. - Avoid
presenting the result as definitive. - Allow the user to practise
without answer checking, or show a provisional explanation with an
appropriate warning.

### 4.10 Groq API integration for AI assistance

Use the **Groq API** as the primary AI inference provider for the
initial release, using its available free access where eligible.

Important operational constraints: - Groq free access is subject to
current account, model, and rate limits. - Do not describe the API as
unlimited. - Check current Groq documentation and account limits before
deployment. - Keep the model name configurable so it can be changed
without a Flutter app release. - Do not hardcode a model name throughout
the application. - Do not call Groq directly from Flutter. - Keep the
Groq API key exclusively on the backend in environment variables or a
secure secrets manager. - Implement rate-limit handling, retries with
backoff, and graceful failure. - Cache generated outputs to reduce
repeated requests. - Provide a provider abstraction so another AI
provider can be added later if needed.

Recommended Groq use cases: 1. Subject classification suggestions. 2.
Topic and subtopic classification suggestions. 3. Question type
detection assistance. 4. Explanation generation. 5. Step-by-step
solution generation. 6. Memory tip generation. 7. Explanation of why
distractor options are incorrect. 8. Simplification of difficult
technical language.

AI output requirements: - Request structured JSON rather than free-form
output for classification. - Validate every response against a backend
schema. - Reject malformed or incomplete output. - Keep the original
extracted question unchanged. - Do not allow AI to invent options or
alter the question statement. - Do not allow AI to determine official
answer status. - Store model/provider metadata and prompt version for
generated explanations. - Store generated explanations so they do not
need to be regenerated for every attempt.

Suggested explanation structure:

``` json
{
  "simple_explanation": "A concise explanation in easy language.",
  "step_by_step_solution": [
    "Step 1 ...",
    "Step 2 ..."
  ],
  "formula_used": [
    "Relevant formula"
  ],
  "why_other_options_are_wrong": {
    "A": "Reason",
    "C": "Reason",
    "D": "Reason"
  },
  "memory_tip": "A short trick to remember the concept.",
  "common_mistake": "A common error students make.",
  "related_concepts": [
    "Related concept 1"
  ]
}
```

The backend should request only the fields relevant to a particular
question. For example, NAT questions may need a numerical derivation,
while conceptual MCQs may need option-wise explanations.

#### Groq failure handling

If Groq is unavailable, rate-limited, or returns invalid output: - Do
not block question practice. - Continue using extracted questions and
verified answer keys. - Show a message that the explanation is
temporarily unavailable. - Allow the user to retry explanation
generation. - Do not repeatedly retry requests that have exceeded rate
limits. - Use cached explanations whenever available.

### 4.11 Search and filters

Provide search across: - Question text. - Subject. - Topic. -
Subtopic. - Year. - Question number.

Filters: - GATE branch. - Subject. - Topic. - Subtopic. - Year. - 1-mark
/ 2-mark. - MCQ / MSQ / NAT. - Attempted / unattempted. - Correct /
incorrect. - Bookmarked. - Needs revision.

### 4.12 Bookmarks and revision

Users can bookmark questions and mark questions for later revision.

Provide dedicated lists: - Bookmarked questions. - Incorrectly answered
questions. - Unattempted questions. - Marked-for-review questions.

Users should be able to start a practice session from any of these
lists.

### 4.13 Performance analytics

Track: - Questions attempted. - Correct answers. - Incorrect answers. -
Accuracy percentage. - Subject-wise accuracy. - Topic-wise accuracy. -
Marks-wise performance. - Time spent, where measured reliably. -
Practice history.

Identify weak topics using actual attempt data.

Example: - CPU Scheduling: 85% accuracy. - Deadlocks: 45% accuracy. -
Memory Management: 70% accuracy.

The app may recommend practising low-accuracy topics, but should explain
that recommendations are based on the student's recorded attempts.

### 4.14 Practice modes

Initial practice modes: - Subject-wise practice. - Topic-wise
practice. - Marks-wise practice. - Year-wise practice. - Mixed
practice. - Incorrect-question practice. - Bookmarked-question practice.

A later release may add timed mock tests with GATE-like sections,
navigation, review, and submission rules.

------------------------------------------------------------------------

## 5. Flutter Application Structure and Navigation

### 5.1 Platform scope

-   Build a Flutter mobile application.
-   Android is the first target.
-   Keep the codebase compatible with future iOS support.
-   Do not build a PWA or website as part of this product.
-   Do not add web-specific UI or web deployment requirements.

### 5.2 Main navigation

Recommended bottom navigation:

1.  Home
2.  Papers
3.  Practice
4.  Performance
5.  Profile

#### Home

-   Preparation dashboard.
-   Recent papers.
-   Continue practising.
-   Weak topics.
-   Quick practice shortcuts.

#### Papers

-   Upload paper.
-   Upload answer key.
-   Uploaded papers.
-   Processing status.
-   Paper details and review.

#### Practice

-   Subject list.
-   Topic list.
-   Marks filters.
-   Question practice.
-   Bookmarks.
-   Incorrect questions.
-   Mixed practice.

#### Performance

-   Overall accuracy.
-   Subject-wise analytics.
-   Topic-wise analytics.
-   Attempt history.
-   Revision recommendations.

#### Profile

-   Account details.
-   GATE branch preference.
-   Theme preference.
-   App settings.
-   Logout.

### 5.3 UI/UX requirements

-   Use Material 3.
-   Design for mobile-first interaction.
-   Use readable typography and comfortable spacing.
-   Support light and dark themes.
-   Keep question text prominent.
-   Make mathematical content readable.
-   Show clear loading, empty, success, and error states.
-   Avoid unnecessary animations.
-   Support small and large Android screens.
-   Handle device back navigation consistently.

------------------------------------------------------------------------

## 6. Technical Architecture

### 6.1 Flutter frontend

Recommended stack: - Flutter and Dart. - Material 3. - Appwrite Flutter
SDK. - Riverpod or Bloc for state management (select one and use
consistently). - GoRouter for navigation. - A device file picker for PDF
selection. - A suitable PDF/document viewer for source-paper preview. -
A math rendering package for LaTeX expressions.

The Flutter app is responsible for: - Authentication UI. - PDF selection
and upload. - Displaying processing status. - Browsing question banks. -
Answer submission. - Displaying explanations. - Saving bookmarks and
attempts. - Showing analytics.

The Flutter app must not contain: - Groq API keys. - Appwrite server API
keys. - Privileged backend credentials. - Long-running PDF extraction
logic. - AI prompt secrets.

### 6.2 Appwrite backend

Use the existing self-hosted Appwrite deployment.

Appwrite services: - Authentication. - Database. - Storage. - Realtime,
where useful. - Functions for lightweight event handling, if required.

Appwrite responsibilities: - User identity and sessions. -
Access-controlled file storage. - Structured application data. - User
attempts and bookmarks. - Paper metadata and processing status. -
Realtime status updates where supported and useful.

### 6.3 Python processing service

Use a separate Python FastAPI service for: - PDF text extraction. - OCR
orchestration. - Question segmentation. - Image and diagram
extraction. - Groq API calls. - Classification and explanation
validation. - Answer-key matching assistance. - Background job
processing.

Use a background job queue or worker process for long-running jobs.
FastAPI request handlers should enqueue work and return a job identifier
rather than keeping the mobile request open until a large PDF finishes
processing.

### 6.4 High-level architecture

``` text
             FLUTTER ANDROID APP
                     |
          Appwrite Flutter SDK
                     |
       +-------------+-------------+
       |             |             |
   Appwrite       Appwrite      Appwrite
    Auth          Storage       Database
       |             |             |
       +-------------+-------------+
                     |
             Processing Job
                     |
             PYTHON FASTAPI
                     |
              Background Worker
                     |
       +-------------+-------------+
       |             |             |
    PyMuPDF       Tesseract      Groq API
   Extraction       OCR        AI Assistance
       |             |             |
       +-------------+-------------+
                     |
          Structured Question Data
                     |
             Appwrite Database
                     |
               Flutter App
```

### 6.5 Backend security

-   Use Appwrite user sessions for client authentication.
-   Use server-side Appwrite credentials only in the backend.
-   Keep Groq API keys in backend environment variables or secure secret
    storage.
-   Validate user ownership for every paper and question-bank operation.
-   Validate file type, file size, and processing permissions.
-   Protect FastAPI endpoints with authenticated requests.
-   Use short-lived or otherwise securely scoped authorization where
    appropriate.
-   Apply request throttling to expensive processing endpoints.
-   Do not trust user-supplied file IDs without checking ownership.
-   Log errors without logging secrets or unnecessary personal data.

------------------------------------------------------------------------

## 7. Suggested Appwrite Data Model

The following is a logical collection design. Adapt collection and
attribute definitions to the Appwrite version and database model used by
the existing server.

### 7.1 `user_profiles`

Fields: - `userId` -- Appwrite authenticated user ID. - `displayName` -
`email` - `targetBranch` - `createdAt` - `updatedAt`

### 7.2 `uploaded_papers`

Fields: - `ownerId` - `examName` - `branch` - `year` - `session` -
`questionPdfFileId` - `answerKeyPdfFileId` - `processingStatus` -
`processingJobId` - `processingVersion` - `totalQuestions` -
`createdAt` - `updatedAt`

### 7.3 `subjects`

Fields: - `branch` - `name` - `slug` - `displayOrder` - `isActive`

Subject taxonomy may be shared across users.

### 7.4 `topics`

Fields: - `branch` - `subjectId` - `parentTopicId` (optional) - `name` -
`slug` - `displayOrder` - `isActive`

Use `parentTopicId` to represent subtopics where appropriate.

### 7.5 `questions`

Fields: - `ownerId` - `paperId` - `branch` - `year` - `questionNumber` -
`sourcePage` - `subjectId` - `topicId` - `subtopicId` - `marks` -
`questionType` - `questionText` - `options` (structured JSON) -
`diagramFileIds` (optional array) - `correctAnswer` (optional structured
JSON) - `answerSource` - `verificationStatus` - `extractionConfidence` -
`classificationConfidence` - `createdAt` - `updatedAt`

### 7.6 `question_explanations`

Fields: - `questionId` - `simpleExplanation` - `stepByStepSolution` -
`formulas` - `optionExplanations` - `memoryTip` - `commonMistake` -
`relatedConcepts` - `provider` - `model` - `promptVersion` -
`generationStatus` - `createdAt` - `updatedAt`

### 7.7 `user_attempts`

Fields: - `ownerId` - `questionId` - `selectedAnswer` - `isCorrect` -
`timeTakenSeconds` (optional) - `attemptedAt` - `practiceSessionId`
(optional)

### 7.8 `bookmarks`

Fields: - `ownerId` - `questionId` - `createdAt`

### 7.9 `processing_jobs`

Fields: - `ownerId` - `paperId` - `jobType` - `status` - `progress` -
`errorCode` - `errorMessage` - `attemptCount` - `startedAt` -
`completedAt` - `createdAt`

### 7.10 Data modelling notes

-   Use stable IDs and references between collections.
-   Add indexes for frequently filtered fields, subject to Appwrite's
    index requirements.
-   Paginate question lists.
-   Avoid storing large PDF binary content in database documents.
-   Store PDFs and extracted diagrams in Appwrite Storage.
-   Keep private user-owned question records separate from shared
    verified content if public sharing is introduced later.
-   Define retention and deletion behaviour for papers, derived
    questions, and generated explanations.
-   Check Appwrite document size and attribute limits before finalizing
    schemas.

------------------------------------------------------------------------

## 8. API and Processing Contracts

The exact endpoint names may be finalized during implementation. The
following logical contracts define required behaviour.

### 8.1 Create processing job

`POST /api/v1/papers/process`

Request:

``` json
{
  "paperId": "appwrite-paper-document-id",
  "questionPdfFileId": "storage-file-id",
  "answerKeyPdfFileId": "optional-storage-file-id"
}
```

Response:

``` json
{
  "jobId": "processing-job-id",
  "status": "queued"
}
```

The backend must authenticate the request and verify that the requesting
user owns the paper and referenced files.

### 8.2 Get processing status

`GET /api/v1/jobs/{jobId}`

Response:

``` json
{
  "jobId": "processing-job-id",
  "status": "classifying",
  "progress": 60,
  "message": "Classifying extracted questions"
}
```

Progress values should be meaningful and monotonic where practical. Do
not display fabricated precision.

### 8.3 Retry processing

`POST /api/v1/jobs/{jobId}/retry`

Only the owner or an authorized administrator may retry a job.

### 8.4 Generate explanation

`POST /api/v1/questions/{questionId}/explanation`

The backend should: 1. Authenticate the user. 2. Check access to the
question. 3. Return a cached valid explanation if one exists. 4.
Otherwise call Groq. 5. Validate the structured response. 6. Save the
explanation. 7. Return the result.

### 8.5 Submit answer

Answer evaluation should use a trusted backend or verified question
record. The app must not decide that an unverified AI answer is
official.

The evaluation contract must support: - Single option selection. -
Multiple option selection. - Numeric values and accepted
ranges/tolerances.

------------------------------------------------------------------------

## 9. Answer-Key Matching and Verification Rules

Answer-key matching is a high-risk accuracy area because a wrong answer
can teach a student the wrong concept.

Requirements: - Keep the original answer-key PDF. - Record the page or
source location of each matched answer where possible. - Preserve the
raw extracted answer. - Store the normalized answer separately. - Mark
uncertain matches as `needs_review`. - Provide a manual correction
workflow. - Keep an audit trail for answer changes. - Do not mark an
answer verified solely because Groq generated it.

Suggested verification states: - `unmatched` - `provisional` -
`needs_review` - `verified_official` - `verified_manual`

For MSQ, normalize the correct answer as a set of option identifiers.
For NAT, store the accepted numeric value and any documented tolerance
or range.

------------------------------------------------------------------------

## 10. Non-Functional Requirements

### 10.1 Performance

-   Keep the Flutter UI responsive during uploads and processing.
-   Use background processing for PDFs.
-   Paginate large question lists.
-   Lazy-load diagrams and large assets.
-   Cache frequently accessed question data where appropriate.
-   Avoid repeatedly downloading original PDFs.

### 10.2 Reliability

-   Support retrying failed uploads and processing jobs.
-   Make processing idempotent.
-   Preserve original uploaded files.
-   Save attempts reliably.
-   Handle temporary network loss.
-   Show clear error and retry states.

### 10.3 Scalability

-   Support multiple authenticated students.
-   Support multiple GATE branches in future.
-   Keep PDF processing independent from Flutter.
-   Keep AI provider integration configurable.
-   Separate shared taxonomy from user-owned paper data.

### 10.4 Maintainability

-   Use modular Flutter architecture.
-   Separate presentation, application, domain, and data layers.
-   Centralize API and Appwrite access.
-   Use typed models and validation.
-   Maintain environment-specific configuration.
-   Add automated tests for answer evaluation and processing contracts.

### 10.5 Accessibility and usability

-   Use readable text sizes.
-   Ensure sufficient contrast.
-   Provide accessible labels for controls.
-   Avoid relying only on colour to communicate correctness.
-   Support screen sizes commonly used by Android phones and tablets.

------------------------------------------------------------------------

## 11. Suggested Flutter Project Structure

``` text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── router.dart
│   └── theme/
├── core/
│   ├── config/
│   ├── constants/
│   ├── errors/
│   ├── network/
│   ├── services/
│   └── utils/
├── shared/
│   ├── widgets/
│   ├── models/
│   └── extensions/
├── features/
│   ├── auth/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   ├── dashboard/
│   ├── papers/
│   ├── pdf_processing/
│   ├── subjects/
│   ├── topics/
│   ├── questions/
│   ├── practice/
│   ├── explanations/
│   ├── bookmarks/
│   ├── analytics/
│   └── profile/
└── appwrite/
    ├── appwrite_client.dart
    ├── auth_service.dart
    ├── database_service.dart
    └── storage_service.dart
```

Use the same architectural conventions across features. Do not put all
application logic into screens or widgets.

------------------------------------------------------------------------

## 12. Testing Requirements

### 12.1 Flutter tests

-   Registration and login.
-   Session restoration.
-   PDF selection and upload.
-   Upload progress and failure.
-   Processing status display.
-   Subject and topic filtering.
-   MCQ selection and submission.
-   MSQ multi-selection.
-   NAT numeric input.
-   Bookmark creation and removal.
-   Attempt persistence.
-   Analytics calculations.

### 12.2 Backend tests

-   PDF extraction from text-based PDFs.
-   OCR for scanned PDFs.
-   Question boundary detection.
-   Option extraction.
-   Marks extraction.
-   MCQ/MSQ/NAT classification.
-   Subject and topic classification.
-   Answer-key matching.
-   Idempotent job retry.
-   Groq timeout and rate-limit handling.
-   Invalid AI JSON handling.
-   Authorization and file ownership.

### 12.3 Ground-truth evaluation dataset

Before launch, create a manually checked set of representative GATE
papers and questions.

Measure: - Question extraction precision and recall. - Option extraction
accuracy. - Marks extraction accuracy. - Question-type classification
accuracy. - Subject classification accuracy. - Topic classification
accuracy. - Official answer-key matching accuracy.

Do not claim a processing accuracy percentage until it has been measured
against this dataset.

------------------------------------------------------------------------

## 13. MVP Release Plan

### Phase 1 -- Flutter foundation

-   Initialize Flutter project.
-   Configure Appwrite.
-   Implement authentication.
-   Build navigation and theme.
-   Create dashboard shell.

### Phase 2 -- Paper upload

-   Implement PDF picker.
-   Upload PDFs to Appwrite Storage.
-   Create paper metadata.
-   Display upload and processing states.

### Phase 3 -- PDF processing backend

-   Set up FastAPI.
-   Implement background worker.
-   Extract text and images.
-   Add OCR fallback.
-   Store structured questions.

### Phase 4 -- Classification

-   Integrate Groq API on the backend.
-   Classify subject, topic, and subtopic.
-   Validate structured output.
-   Add manual correction and review states.

### Phase 5 -- Answer keys

-   Upload answer-key PDFs.
-   Extract and match answers.
-   Add verification status.
-   Implement manual answer correction.

### Phase 6 -- Practice engine

-   Build MCQ, MSQ, and NAT screens.
-   Implement answer evaluation.
-   Display explanations and memory tips.
-   Add bookmarks and incorrect-question practice.

### Phase 7 -- Analytics

-   Save attempts.
-   Calculate accuracy.
-   Show subject and topic performance.
-   Add weak-topic recommendations.

### Phase 8 -- Quality and release

-   Test with representative GATE papers.
-   Fix extraction and answer-matching issues.
-   Test security and access control.
-   Optimize performance.
-   Prepare Android release build.

------------------------------------------------------------------------

## 14. MVP Acceptance Criteria

The MVP is ready for controlled release when:

1.  A student can register and log in.
2.  A student can upload a question paper PDF.
3.  The original PDF is stored in Appwrite Storage.
4.  Processing runs asynchronously outside the Flutter UI.
5.  Extracted questions retain their source paper and page references.
6.  Questions are organized by subject, marks, and topic.
7.  Uncertain classifications can be reviewed and corrected.
8.  An answer-key PDF can be uploaded and matched.
9.  Answer verification status is visible.
10. MCQ, MSQ, and NAT questions can be attempted.
11. Verified answers are evaluated correctly.
12. Groq can generate validated explanations and memory tips through the
    backend.
13. Groq failures do not prevent normal question practice.
14. Attempts and bookmarks persist across sessions.
15. Basic subject-wise and topic-wise performance is displayed.
16. User data access is protected by Appwrite permissions and backend
    authorization.
17. The delivered product is a Flutter mobile application, not a PWA or
    website.

------------------------------------------------------------------------

## 15. Risks and Mitigations

  -----------------------------------------------------------------------
  Risk                                Mitigation
  ----------------------------------- -----------------------------------
  Complex PDF layouts                 Use page-aware extraction and OCR
                                      fallback

  Scanned question papers             Apply OCR and flag low-confidence
                                      text

  Incorrect AI classification         Controlled taxonomy and manual
                                      review

  Incorrect AI explanations           Ground explanations in question
                                      data and verified answers

  Wrong answer-key matching           Track source and verification
                                      status

  Groq rate limits                    Cache outputs, throttle requests,
                                      and retry safely

  Groq service unavailable            Keep verified answer checking
                                      independent of AI

  Duplicate processing                Idempotent jobs and stable question
                                      identifiers

  Large PDFs                          Asynchronous processing and
                                      file-size limits

  Unauthorized file access            Appwrite permissions and backend
                                      ownership checks
  -----------------------------------------------------------------------

------------------------------------------------------------------------

## 16. Final Product Definition

The GATE PYQ Analyzer is a **native Flutter mobile application** backed
by the user's existing self-hosted Appwrite infrastructure.

Its core workflow is:

**Upload PDF → Extract Questions → Classify by Subject → Organize by
Marks and Topic → Match Verified Answers → Practise → Get Explanations
and Memory Tips → Track Performance.**

Appwrite will manage authentication, storage, and application data. A
Python FastAPI worker will process PDFs and communicate with Groq for
AI-assisted classification and explanations. Groq credentials will
remain on the backend, and all generated content will be validated
before being stored or shown.

The first release should focus on GATE CSE, reliable question
extraction, correct answer verification, and a smooth Flutter practice
experience.

**Product success means a student can turn their own GATE PYQ PDFs into
a structured, searchable, and interactive practice resource without
manually organizing every question.**
