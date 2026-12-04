"""Runs the real Anthropic SDK against a mock HTTP transport (no network, no API key).

This checks what the unit tests with a fake client cannot: that the SDK accepts our
Pydantic model as a structured-output schema, sends the expected request body, and
parses a realistic API response back into a TestDesign.
"""

import json
import sys
from pathlib import Path

import anthropic
import httpx2

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import tcgen  # noqa: E402

DESIGN_JSON = {
    "test_cases": [{
        "id": "TC-01", "title": "Continue with all fields filled", "criteria": ["AC1"],
        "type": "positive", "technique": "happy path", "priority": "P1",
        "preconditions": "Logged in, one product in cart",
        "steps": ["Fill all fields", "Click Continue"], "expected_result": "Overview page opens",
    }],
    "open_questions": ["Is there a maximum length for the postal code?"],
}


def test_real_sdk_builds_request_and_parses_response():
    captured = {}

    def handler(request: httpx2.Request) -> httpx2.Response:
        captured["url"] = str(request.url)
        captured["headers"] = dict(request.headers)
        captured["body"] = json.loads(request.content)
        return httpx2.Response(200, json={
            "id": "msg_test", "type": "message", "role": "assistant", "model": tcgen.MODEL,
            "content": [{"type": "text", "text": json.dumps(DESIGN_JSON)}],
            "stop_reason": "end_turn", "stop_sequence": None,
            "usage": {"input_tokens": 10, "output_tokens": 10},
        })

    client = anthropic.Anthropic(
        api_key="test-key", max_retries=0,
        http_client=anthropic.DefaultHttpxClient(transport=httpx2.MockTransport(handler)),
    )
    design = tcgen.generate(client, "Context", [("AC1", "Fields are required")])

    body = captured["body"]
    assert captured["url"] == "https://api.anthropic.com/v1/messages"
    assert "server-side-fallback-2026-07-01" in captured["headers"]["anthropic-beta"]
    assert body["model"] == "claude-opus-5-5"
    assert body["fallbacks"] == "default"
    assert body["output_config"]["effort"] == "high"
    schema = body["output_config"]["format"]["schema"]
    assert body["output_config"]["format"]["type"] == "json_schema"
    assert set(schema["required"]) == {"test_cases", "open_questions"}
    assert schema["additionalProperties"] is False

    assert design.test_cases[0].id == "TC-01"
    assert design.open_questions == ["Is there a maximum length for the postal code?"]
