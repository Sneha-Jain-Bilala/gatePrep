import json
import os
import time
import urllib.error
import urllib.request
from typing import Any, Dict, List, Optional


GROQ_API_URL = "https://api.groq.com/openai/v1/chat/completions"
GROQ_MODELS_URL = "https://api.groq.com/openai/v1/models"
DEFAULT_MODEL = "llama-3.3-70b-versatile"
PROMPT_VERSION = "v1"

_PREFERRED_MODEL_ORDER = [
    "llama-3.3-70b-versatile",
    "meta-llama/llama-4-maverick-17b-128e-instruct",
    "meta-llama/llama-4-scout-17b-16e-instruct",
    "openai/gpt-oss-120b",
    "openai/gpt-oss-20b",
    "qwen/qwen3-32b",
    "llama-3.1-8b-instant",
]


def _cors_headers() -> Dict[str, str]:
    return {"Content-Type": "application/json"}


def _json_response(context: Any, status_code: int, payload: Dict[str, Any]) -> Any:
    return context.res.json(payload, status_code, _cors_headers())


def _list_groq_models(api_key: str) -> List[str]:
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
        models = [
            str(m["id"])
            for m in data.get("data", [])
            if isinstance(m, dict) and m.get("id") and m.get("active", True)
        ]
        # Filter out audio/moderation-only models
        return [
            mid
            for mid in models
            if not any(
                skip in mid.lower()
                for skip in ("whisper", "tts", "guard", "safeguard", "orpheus")
            )
        ]


def _pick_fallback_model(api_key: str, exclude_model: str) -> str:
    available = [m for m in _list_groq_models(api_key) if m != exclude_model]
    if not available:
        raise RuntimeError("No active chat models available on this Groq API key.")
    for preferred in _PREFERRED_MODEL_ORDER:
        if preferred in available:
            return preferred
    return available[0]


def _build_prompt(question: Dict[str, Any]) -> str:
    q_type = str(question.get("questionType", "mcq")).upper()
    q_text = str(question.get("questionText", "")).strip()
    snippet = str(question.get("codeOrTableSnippet") or "").strip()
    options = question.get("options") or []
    subject = str(question.get("subjectId", ""))
    topic = str(question.get("topic", ""))
    subtopic = str(question.get("subtopic", ""))
    marks = question.get("marks", 1)
    verification = str(question.get("verificationStatus", "unmatched"))
    correct_answer = str(question.get("formattedCorrectAnswer") or "").strip()

    options_block = ""
    if isinstance(options, list) and options:
        lines = [f"  {o.get('id', '')}: {o.get('text', '')}" for o in options if isinstance(o, dict)]
        if lines:
            options_block = "\nOptions:\n" + "\n".join(lines)

    snippet_block = f"\nCode / Table:\n{snippet}" if snippet else ""
    answer_block = (
        f"\nVerified Answer ({verification}): {correct_answer}"
        if verification in ("verified_official", "verified_manual", "verifiedOfficial", "verifiedManual") and correct_answer
        else "\nAnswer Verification Status: Unverified (do not claim an unverified answer is official)."
    )

    return (
        "You are a GATE Computer Science & IT tutor. Generate a clear, concise, accurate explanation "
        "for the following GATE question. Respond ONLY with a valid JSON object matching this schema:\n"
        "{\n"
        '  "simple_explanation": "A concise explanation in easy language.",\n'
        '  "step_by_step_solution": ["Step 1 ...", "Step 2 ..."],\n'
        '  "formula_used": ["Relevant formula"],\n'
        '  "why_other_options_are_wrong": {"A": "Reason"},\n'
        '  "memory_tip": "A short trick to remember the concept.",\n'
        '  "common_mistake": "A common error students make.",\n'
        '  "related_concepts": ["Related concept 1"]\n'
        "}\n\n"
        f"Subject: {subject} | Topic: {topic} | Subtopic: {subtopic} | Marks: {marks} | Type: {q_type}\n"
        f"Question: {q_text}"
        f"{snippet_block}"
        f"{options_block}"
        f"{answer_block}"
    )


def _call_groq_once(api_key: str, model: str, prompt: str) -> Dict[str, Any]:
    body = json.dumps(
        {
            "model": model,
            "temperature": 0.2,
            "response_format": {"type": "json_object"},
            "messages": [
                {
                    "role": "system",
                    "content": "You return strictly valid JSON matching the requested schema.",
                },
                {"role": "user", "content": prompt},
            ],
        }
    ).encode("utf-8")

    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json",
        "User-Agent": "gateprep-appwrite-function/1.0",
    }

    last_err: Optional[Exception] = None
    for attempt in range(2):
        req = urllib.request.Request(GROQ_API_URL, data=body, headers=headers, method="POST")
        try:
            with urllib.request.urlopen(req, timeout=25) as resp:
                raw = json.loads(resp.read().decode("utf-8"))
                content = raw["choices"][0]["message"]["content"]
                parsed = json.loads(content)
                if not isinstance(parsed, dict) or not parsed.get("simple_explanation"):
                    raise ValueError("Groq returned incomplete explanation JSON.")
                return parsed
        except urllib.error.HTTPError as err:
            err_body = err.read().decode("utf-8", errors="replace")
            if err.code == 429:
                raise RuntimeError("Groq rate limit reached. Please retry shortly.") from err
            if err.code == 404 or "model_not_found" in err_body:
                raise LookupError(f"Model '{model}' unavailable: {err_body[:200]}") from err
            last_err = RuntimeError(f"Groq HTTP {err.code}: {err_body[:300]}")
            if err.code >= 500 and attempt == 0:
                time.sleep(0.8)
                continue
            raise last_err from err
        except Exception as err:
            last_err = err
            if attempt == 0:
                time.sleep(0.5)
                continue
            raise
    raise last_err or RuntimeError("Groq request failed.")


def _call_groq(api_key: str, model: str, prompt: str) -> tuple:
    try:
        return _call_groq_once(api_key, model, prompt), model
    except LookupError:
        fallback = _pick_fallback_model(api_key, model)
        return _call_groq_once(api_key, fallback, prompt), fallback


def _fetch_question_from_appwrite(question_id: str) -> Optional[Dict[str, Any]]:
    endpoint = os.environ.get("APPWRITE_ENDPOINT", "").rstrip("/")
    project_id = os.environ.get("APPWRITE_PROJECT_ID", "")
    api_key = os.environ.get("APPWRITE_API_KEY", "")
    db_id = os.environ.get("APPWRITE_DATABASE_ID", "gateprep_db")
    if not endpoint or not project_id or not api_key or not question_id:
        return None

    url = f"{endpoint}/tablesdb/{db_id}/tables/questions/rows/{question_id}"
    req = urllib.request.Request(
        url,
        headers={
            "X-Appwrite-Project": project_id,
            "X-Appwrite-Key": api_key,
            "Accept": "application/json",
            "User-Agent": "gateprep-appwrite-function/1.0",
        },
        method="GET",
    )
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except Exception:
        return None


def main(context: Any) -> Any:
    try:
        raw_body = context.req.body or "{}"
        payload = json.loads(raw_body) if isinstance(raw_body, str) else (raw_body or {})
    except Exception:
        return _json_response(context, 400, {"error": "Invalid JSON request body."})

    groq_api_key = os.environ.get("GROQ_API_KEY", "").strip()
    if not groq_api_key:
        return _json_response(
            context,
            503,
            {
                "error": "GROQ_API_KEY is not configured in Appwrite Function environment variables.",
                "generationStatus": "unavailable",
            },
        )

    if payload.get("action") == "list_models":
        try:
            return _json_response(context, 200, {"models": _list_groq_models(groq_api_key)})
        except Exception as err:
            return _json_response(context, 502, {"error": str(err)})

    question_id = str(payload.get("questionId", "")).strip()
    question_data = payload.get("question")
    if not isinstance(question_data, dict) or not question_data.get("questionText"):
        fetched = _fetch_question_from_appwrite(question_id)
        if fetched:
            question_data = fetched

    if not isinstance(question_data, dict) or not question_data.get("questionText"):
        return _json_response(
            context,
            400,
            {"error": "Missing question payload or questionText."},
        )

    model = os.environ.get("GROQ_MODEL", DEFAULT_MODEL).strip() or DEFAULT_MODEL

    try:
        parsed, used_model = _call_groq(groq_api_key, model, _build_prompt(question_data))
    except Exception as err:
        context.error(f"Groq generation failed: {err}")
        return _json_response(
            context,
            502,
            {
                "error": str(err),
                "generationStatus": "unavailable",
            },
        )

    response_payload = {
        "questionId": question_id,
        "simpleExplanation": str(parsed.get("simple_explanation", "")).strip(),
        "stepByStepSolution": [str(s) for s in (parsed.get("step_by_step_solution") or [])],
        "formulas": [str(f) for f in (parsed.get("formula_used") or [])],
        "optionExplanations": {
            str(k): str(v)
            for k, v in (parsed.get("why_other_options_are_wrong") or {}).items()
        }
        if isinstance(parsed.get("why_other_options_are_wrong"), dict)
        else {},
        "memoryTip": str(parsed.get("memory_tip", "")).strip(),
        "commonMistake": str(parsed.get("common_mistake", "")).strip(),
        "relatedConcepts": [str(c) for c in (parsed.get("related_concepts") or [])],
        "provider": "Groq",
        "model": used_model,
        "promptVersion": PROMPT_VERSION,
        "generationStatus": "completed",
    }
    return _json_response(context, 200, response_payload)
