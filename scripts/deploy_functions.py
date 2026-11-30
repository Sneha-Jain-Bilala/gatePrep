#!/usr/bin/env python3
"""Create, configure, and deploy Appwrite Functions (`groq-explain`, `process-paper`).

Usage:
  export APPWRITE_ENDPOINT="https://prod-backend.sgsitsconnect.com/v1"
  export APPWRITE_PROJECT_ID="gateprep"
  export APPWRITE_API_KEY="standard_..."
  export GROQ_API_KEY="gsk_..."   # optional, can also be set in Appwrite Console
  python scripts/deploy_functions.py
"""

from __future__ import annotations

import io
import json
import os
import sys
import tarfile
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path
from typing import Any


FUNCTIONS = [
    {
        "functionId": "groq-explain",
        "name": "Groq Question Explainer",
        "runtime": "python-3.9",
        "execute": ["users"],
        "entrypoint": "src/main.py",
        "commands": "pip install -r requirements.txt",
        "timeout": 30,
        "dir": Path("functions/groq-explain"),
    },
    {
        "functionId": "process-paper",
        "name": "GATE Paper Extractor & Classifier",
        "runtime": "python-3.9",
        "execute": ["users"],
        "entrypoint": "src/main.py",
        "commands": "pip install -r requirements.txt",
        "timeout": 120,
        "dir": Path("functions/process-paper"),
    },
]


def api_json(
    endpoint: str,
    headers: dict[str, str],
    method: str,
    path: str,
    payload: dict[str, Any] | None = None,
    allow_conflict: bool = True,
) -> dict[str, Any] | None:
    req_headers = {**headers, "Accept": "application/json"}
    data = None
    if payload is not None:
        req_headers["Content-Type"] = "application/json"
        data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(f"{endpoint}{path}", data=data, headers=req_headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            raw = resp.read().decode("utf-8")
            return json.loads(raw) if raw else None
    except urllib.error.HTTPError as err:
        body = err.read().decode("utf-8", errors="replace")
        if allow_conflict and err.code == 409:
            return None
        raise RuntimeError(f"{method} {path} -> HTTP {err.code}: {body}") from err


def upsert_variable(
    endpoint: str,
    headers: dict[str, str],
    function_id: str,
    key: str,
    value: str,
    secret: bool,
) -> None:
    existing = api_json(
        endpoint,
        headers,
        "GET",
        f"/functions/{function_id}/variables",
        allow_conflict=False,
    ) or {}
    for var in existing.get("variables", []):
        if var.get("key") == key:
            api_json(
                endpoint,
                headers,
                "PUT",
                f"/functions/{function_id}/variables/{var['$id']}",
                {"key": key, "value": value, "secret": secret},
                allow_conflict=False,
            )
            return
    var_id = f"{function_id[:12]}-{key.lower().replace('_', '-')}"[:36].strip("-")
    api_json(
        endpoint,
        headers,
        "POST",
        f"/functions/{function_id}/variables",
        {
            "variableId": var_id,
            "key": key,
            "value": value,
            "secret": secret,
        },
        allow_conflict=False,
    )


def build_tar_gz(source_dir: Path) -> bytes:
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w:gz") as tar:
        for item in sorted(source_dir.rglob("*")):
            if item.is_file() and "__pycache__" not in item.parts and item.suffix != ".pyc":
                arcname = item.relative_to(source_dir).as_posix()
                tar.add(item, arcname=arcname)
    return buf.getvalue()


def upload_deployment(
    endpoint: str,
    headers: dict[str, str],
    function_id: str,
    entrypoint: str,
    commands: str,
    archive_bytes: bytes,
) -> dict[str, Any]:
    boundary = f"----gateprep-{uuid.uuid4().hex}"
    parts: list[bytes] = []

    def add_field(name: str, val: str) -> None:
        parts.append(
            f"--{boundary}\r\n"
            f'Content-Disposition: form-data; name="{name}"\r\n\r\n'
            f"{val}\r\n".encode("utf-8")
        )

    add_field("entrypoint", entrypoint)
    add_field("commands", commands)
    add_field("activate", "true")

    parts.append(
        f"--{boundary}\r\n"
        f'Content-Disposition: form-data; name="code"; filename="code.tar.gz"\r\n'
        f"Content-Type: application/gzip\r\n\r\n".encode("utf-8")
    )
    parts.append(archive_bytes)
    parts.append(f"\r\n--{boundary}--\r\n".encode("utf-8"))

    body = b"".join(parts)
    req_headers = {
        **headers,
        "Content-Type": f"multipart/form-data; boundary={boundary}",
        "Accept": "application/json",
    }
    req = urllib.request.Request(
        f"{endpoint}/functions/{function_id}/deployments",
        data=body,
        headers=req_headers,
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as err:
        raise RuntimeError(
            f"POST /functions/{function_id}/deployments -> HTTP {err.code}: {err.read().decode('utf-8', errors='replace')}"
        ) from err


def wait_for_deployment(
    endpoint: str,
    headers: dict[str, str],
    function_id: str,
    deployment_id: str,
) -> str:
    for _ in range(60):
        dep = api_json(
            endpoint,
            headers,
            "GET",
            f"/functions/{function_id}/deployments/{deployment_id}",
            allow_conflict=False,
        ) or {}
        status = str(dep.get("status", ""))
        if status in ("ready", "failed"):
            return status
        time.sleep(2)
    return "timeout"


def main() -> int:
    endpoint = os.environ.get("APPWRITE_ENDPOINT", "").rstrip("/")
    project_id = os.environ.get("APPWRITE_PROJECT_ID", "").strip()
    api_key = os.environ.get("APPWRITE_API_KEY", "").strip()
    groq_api_key = os.environ.get("GROQ_API_KEY", "").strip()
    groq_model = os.environ.get("GROQ_MODEL", "llama-3.3-70b-versatile").strip()
    db_id = os.environ.get("APPWRITE_DATABASE_ID", "gateprep_db").strip()

    if not endpoint or not project_id or not api_key:
        print("APPWRITE_ENDPOINT, APPWRITE_PROJECT_ID, and APPWRITE_API_KEY are required.", file=sys.stderr)
        return 1

    headers = {
        "X-Appwrite-Project": project_id,
        "X-Appwrite-Key": api_key,
        "User-Agent": "gateprep-appwrite-setup/1.0",
    }

    for fn in FUNCTIONS:
        fid = fn["functionId"]
        print(f"Ensuring function '{fid}'...")
        created = api_json(
            endpoint,
            headers,
            "POST",
            "/functions",
            {
                "functionId": fid,
                "name": fn["name"],
                "runtime": fn["runtime"],
                "execute": fn["execute"],
                "entrypoint": fn["entrypoint"],
                "commands": fn["commands"],
                "timeout": fn["timeout"],
                "enabled": True,
                "logging": True,
            },
        )
        print(f"  Function '{fid}': {'created' if created else 'exists'}")

        upsert_variable(endpoint, headers, fid, "APPWRITE_ENDPOINT", endpoint, False)
        upsert_variable(endpoint, headers, fid, "APPWRITE_PROJECT_ID", project_id, False)
        upsert_variable(endpoint, headers, fid, "APPWRITE_DATABASE_ID", db_id, False)
        upsert_variable(endpoint, headers, fid, "GROQ_MODEL", groq_model, False)
        upsert_variable(endpoint, headers, fid, "APPWRITE_API_KEY", api_key, True)
        if groq_api_key:
            upsert_variable(endpoint, headers, fid, "GROQ_API_KEY", groq_api_key, True)

        archive = build_tar_gz(fn["dir"])
        print(f"  Uploading deployment ({len(archive)} bytes)...")
        dep = upload_deployment(
            endpoint,
            headers,
            fid,
            fn["entrypoint"],
            fn["commands"],
            archive,
        )
        dep_id = dep["$id"]
        status = wait_for_deployment(endpoint, headers, fid, dep_id)
        print(f"  Deployment '{dep_id}' status: {status}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
