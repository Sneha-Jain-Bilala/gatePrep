import io
import json
import os
import re
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Tuple

from pypdf import PdfReader


GROQ_API_URL = "https://api.groq.com/openai/v1/chat/completions"
GROQ_MODELS_URL = "https://api.groq.com/openai/v1/models"
DEFAULT_MODEL = "llama-3.3-70b-versatile"

_PREFERRED_MODEL_ORDER = [
    "llama-3.3-70b-versatile",
    "meta-llama/llama-4-maverick-17b-128e-instruct",
    "meta-llama/llama-4-scout-17b-16e-instruct",
    "openai/gpt-oss-120b",
    "openai/gpt-oss-20b",
    "qwen/qwen3-32b",
    "llama-3.1-8b-instant",
]


def _now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def _appwrite_request(
    method: str,
    path: str,
    payload: Optional[Dict[str, Any]] = None,
) -> Any:
    endpoint = os.environ.get("APPWRITE_ENDPOINT", "").rstrip("/")
    project_id = os.environ.get("APPWRITE_PROJECT_ID", "")
    api_key = os.environ.get("APPWRITE_API_KEY", "")
    headers = {
        "X-Appwrite-Project": project_id,
        "X-Appwrite-Key": api_key,
        "Accept": "application/json",
        "User-Agent": "gateprep-appwrite-function/1.0",
    }
    data = None
    if payload is not None:
        headers["Content-Type"] = "application/json"
        data = json.dumps(payload).encode("utf-8")

    req = urllib.request.Request(f"{endpoint}{path}", data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            raw = resp.read()
            if path.endswith("/download"):
                return raw
            text = raw.decode("utf-8")
            return json.loads(text) if text else None
    except urllib.error.HTTPError as err:
        body = err.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"Appwrite {method} {path} HTTP {err.code}: {body[:300]}") from err


def _update_paper(db_id: str, paper_id: str, fields: Dict[str, Any]) -> None:
    _appwrite_request(
        "PATCH",
        f"/tablesdb/{db_id}/tables/uploaded_papers/rows/{paper_id}",
        {"data": {**fields, "updatedAt": _now_iso()}},
    )


def _update_job(db_id: str, job_id: Optional[str], fields: Dict[str, Any]) -> None:
    if not job_id:
        return
    try:
        _appwrite_request(
            "PATCH",
            f"/tablesdb/{db_id}/tables/processing_jobs/rows/{job_id}",
            {"data": fields},
        )
    except Exception:
        pass


def _extract_pdf_pages(pdf_bytes: bytes) -> List[Tuple[int, str]]:
    reader = PdfReader(io.BytesIO(pdf_bytes))
    pages: List[Tuple[int, str]] = []
    for idx, page in enumerate(reader.pages, start=1):
        text = (page.extract_text() or "").strip()
        if text:
            pages.append((idx, text))
    return pages


def _pick_fallback_model(api_key: str, exclude_model: str) -> str:
    req = urllib.request.Request(
        GROQ_MODELS_URL,
        headers={
            "Authorization": f"Bearer {api_key}",
            "Accept": "application/json",
            "User-Agent": "gateprep-appwrite-function/1.0",
        },
        method="GET",
    )
    with urllib.request.urlopen(req, timeout=15) as resp:
        data = json.loads(resp.read().decode("utf-8"))
        available = [
            str(m["id"])
            for m in data.get("data", [])
            if isinstance(m, dict)
            and m.get("id")
            and m.get("active", True)
            and str(m["id"]) != exclude_model
            and not any(
                skip in str(m["id"]).lower()
                for skip in ("whisper", "tts", "guard", "safeguard", "orpheus")
            )
        ]
    if not available:
        raise RuntimeError("No active chat models available on Groq API key.")
    for preferred in _PREFERRED_MODEL_ORDER:
        if preferred in available:
            return preferred
    return available[0]


def _call_groq_extract(
    groq_api_key: str,
    model: str,
    page_num: int,
    page_text: str,
    answer_key_text: str,
) -> Tuple[List[Dict[str, Any]], str]:
    prompt = (
        "Extract all GATE CSE questions from this PDF page text into a JSON object with key 'questions'. "
        "Each item in 'questions' must have:\n"
        '- "questionNumber": integer\n'
        '- "subjectId": one of [os, algo, pds, dbms, cn, toc, cd, coa, dl, dm, em, ga]\n'
        '- "topicId": concise topic name\n'
        '- "subtopicId": concise subtopic name\n'
        '- "marks": 1 or 2\n'
        '- "questionType": "mcq", "msq", or "nat"\n'
        '- "questionText": full question statement\n'
        '- "options": [{"id": "A", "text": "..."}, ...] (empty list for nat)\n'
        '- "correctAnswer": {"optionIds": ["A"], "natAnswer": null, "natTolerance": 0.0} (only if clearly matched in answer key, else empty optionIds and null natAnswer)\n'
        '- "verificationStatus": "verified_official" if matched from answer key else "unmatched"\n'
        '- "classificationConfidence": float 0..1\n\n'
        f"Page {page_num} text:\n{page_text[:6000]}\n"
        + (f"\nAnswer key excerpt:\n{answer_key_text[:3000]}" if answer_key_text else "")
    )

    current_model = model
    for attempt in range(3):
        body = json.dumps(
            {
                "model": current_model,
                "temperature": 0.1,
                "response_format": {"type": "json_object"},
                "messages": [
                    {"role": "system", "content": "Return strictly valid JSON with a 'questions' list."},
                    {"role": "user", "content": prompt},
                ],
            }
        ).encode("utf-8")
        req = urllib.request.Request(
            GROQ_API_URL,
            data=body,
            headers={
                "Authorization": f"Bearer {groq_api_key}",
                "Content-Type": "application/json",
                "User-Agent": "gateprep-appwrite-function/1.0",
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=35) as resp:
                raw = json.loads(resp.read().decode("utf-8"))
                parsed = json.loads(raw["choices"][0]["message"]["content"])
                items = parsed.get("questions") or []
                return [q for q in items if isinstance(q, dict) and q.get("questionText")], current_model
        except urllib.error.HTTPError as err:
            err_body = err.read().decode("utf-8", errors="replace")
            if (err.code == 404 or "model_not_found" in err_body) and attempt == 0:
                current_model = _pick_fallback_model(groq_api_key, current_model)
                continue
            if err.code == 429 and attempt < 2:
                time.sleep(2.0 * (attempt + 1))
                continue
            raise RuntimeError(f"Groq HTTP {err.code}: {err_body[:300]}") from err
    return [], current_model


def main(context: Any) -> Any:
    db_id = os.environ.get("APPWRITE_DATABASE_ID", "gateprep_db")
    try:
        raw_body = context.req.body or "{}"
        payload = json.loads(raw_body) if isinstance(raw_body, str) else (raw_body or {})
    except Exception:
        return context.res.json({"error": "Invalid JSON body."}, 400)

    paper_id = str(payload.get("paperId", "")).strip()
    if not paper_id:
        return context.res.json({"error": "paperId is required."}, 400)

    if not os.environ.get("APPWRITE_API_KEY", "").strip():
        return context.res.json({"error": "APPWRITE_API_KEY is not configured."}, 503)

    paper = _appwrite_request("GET", f"/tablesdb/{db_id}/tables/uploaded_papers/rows/{paper_id}")
    owner_id = str(paper.get("ownerId", ""))
    job_id = paper.get("processingJobId")
    question_file_id = str(paper.get("questionPdfFileId", ""))
    answer_key_file_id = paper.get("answerKeyPdfFileId")

    try:
        _update_paper(
            db_id,
            paper_id,
            {
                "processingStatus": "extracting",
                "progress": 30,
                "statusMessage": "Extracting text from uploaded PDF",
                "errorMessage": None,
            },
        )
        _update_job(db_id, job_id, {"status": "extracting", "progress": 30, "startedAt": _now_iso()})

        pdf_bytes = _appwrite_request("GET", f"/storage/buckets/paper_pdfs/files/{question_file_id}/download")
        pages = _extract_pdf_pages(pdf_bytes)
        if not pages:
            raise RuntimeError("No selectable text found in PDF (scanned PDFs require OCR).")

        answer_key_text = ""
        if answer_key_file_id:
            key_bytes = _appwrite_request("GET", f"/storage/buckets/paper_pdfs/files/{answer_key_file_id}/download")
            key_pages = _extract_pdf_pages(key_bytes)
            answer_key_text = "\n".join(text for _, text in key_pages)

        groq_api_key = os.environ.get("GROQ_API_KEY", "").strip()
        if not groq_api_key:
            raise RuntimeError("GROQ_API_KEY is not configured on the process-paper Appwrite Function.")

        model = os.environ.get("GROQ_MODEL", DEFAULT_MODEL).strip() or DEFAULT_MODEL
        _update_paper(
            db_id,
            paper_id,
            {
                "processingStatus": "classifying",
                "progress": 60,
                "statusMessage": f"Classifying {len(pages)} pages via Groq",
            },
        )
        _update_job(db_id, job_id, {"status": "classifying", "progress": 60})

        saved_count = 0
        uncertain_count = 0
        branch = str(paper.get("branch", "GATE CSE"))
        year = int(paper.get("year", 2024))
        session = str(paper.get("session", ""))
        paper_title = f"{branch} {year}" + (f" · {session}" if session else "")
        perms = [
            f'read("user:{owner_id}")',
            f'update("user:{owner_id}")',
            f'delete("user:{owner_id}")',
        ]

        for page_num, page_text in pages:
            extracted, model = _call_groq_extract(
                groq_api_key,
                model,
                page_num,
                page_text,
                answer_key_text,
            )
            for item in extracted:
                q_num = int(item.get("questionNumber") or (saved_count + 1))
                row_id = re.sub(r"[^a-zA-Z0-9_-]", "", f"{paper_id}_q{q_num}")[:36]
                conf = float(item.get("classificationConfidence") or 0.85)
                verification = str(item.get("verificationStatus") or "unmatched")
                needs_review = conf < 0.75 or verification in ("unmatched", "needs_review", "provisional")
                if needs_review:
                    uncertain_count += 1

                _appwrite_request(
                    "PUT",
                    f"/tablesdb/{db_id}/tables/questions/rows/{row_id}",
                    {
                        "data": {
                            "ownerId": owner_id,
                            "paperId": paper_id,
                            "paperTitle": paper_title[:96],
                            "branch": branch[:32],
                            "year": year,
                            "questionNumber": q_num,
                            "sourcePage": page_num,
                            "subjectId": str(item.get("subjectId") or "os")[:32],
                            "topicId": str(item.get("topicId") or "General")[:96],
                            "subtopicId": str(item.get("subtopicId") or "General")[:96],
                            "marks": 2 if int(item.get("marks") or 1) == 2 else 1,
                            "questionType": str(item.get("questionType") or "mcq").lower()[:16],
                            "questionText": str(item.get("questionText", ""))[:4096],
                            "options": json.dumps(item.get("options") or [])[:2048],
                            "correctAnswer": json.dumps(item.get("correctAnswer") or {})[:512],
                            "verificationStatus": verification[:32],
                            "classificationConfidence": conf,
                            "needsClassificationReview": needs_review,
                            "createdAt": _now_iso(),
                            "updatedAt": _now_iso(),
                        },
                        "permissions": perms,
                    },
                )
                saved_count += 1
            time.sleep(0.2)

        final_status = "needs_review" if uncertain_count > 0 or not answer_key_file_id else "completed"
        _update_paper(
            db_id,
            paper_id,
            {
                "processingStatus": final_status,
                "progress": 100,
                "totalQuestions": saved_count,
                "uncertainCount": uncertain_count,
                "statusMessage": f"Extracted {saved_count} questions via Groq ({uncertain_count} flagged for review)",
            },
        )
        _update_job(db_id, job_id, {"status": final_status, "progress": 100, "completedAt": _now_iso()})
        return context.res.json({"paperId": paper_id, "totalQuestions": saved_count, "status": final_status, "model": model}, 200)
    except Exception as err:
        context.error(f"Paper processing failed: {err}")
        _update_paper(
            db_id,
            paper_id,
            {
                "processingStatus": "failed",
                "statusMessage": "PDF processing failed",
                "errorMessage": str(err)[:1024],
            },
        )
        _update_job(db_id, job_id, {"status": "failed", "errorMessage": str(err)[:1024]})
        return context.res.json({"error": str(err)}, 500)
