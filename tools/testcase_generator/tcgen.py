"""Generate test cases from acceptance criteria with Claude.

The model drafts test cases; this tool does not trust them blindly. Every
result is checked in code (each criterion covered, unique IDs, no unknown
criterion references) and the problems are printed as review warnings. The
output is a draft for a QA engineer to review, not a finished test suite.

Usage:
    python tcgen.py examples/login_acceptance_criteria.md
    python tcgen.py story.md --out generated/login.md --robot generated/login.robot
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path
from typing import List, Literal, Optional

import anthropic
from pydantic import BaseModel, Field

MODEL = "claude-opus-5-5"

SYSTEM_PROMPT = """You are a senior QA engineer. You design test cases from acceptance criteria.

Rules:
- Cover every acceptance criterion with at least one test case, and reference it by its ID (AC1, AC2, ...).
- Include positive, negative, boundary and edge cases where they make sense. Do not pad the list with near-duplicates.
- Name the test design technique you used for each case (equivalence partitioning, boundary value analysis,
  decision table, state transition, error guessing, or happy path).
- Steps must be concrete and executable by someone who has never seen the feature.
- Expected results must be observable and checkable (a message, a page, a value), never "works correctly".
- Priority: P1 = blocks the main user goal or security, P2 = important, P3 = minor.
- If a criterion is ambiguous or missing information (exact messages, limits, roles), do not invent the answer:
  write the assumption you made, or a question for the product owner, in open_questions.
"""


class TestCase(BaseModel):
    id: str = Field(description="TC-01, TC-02, ...")
    title: str
    criteria: List[str] = Field(description="IDs of the acceptance criteria this case covers, e.g. ['AC1']")
    type: Literal["positive", "negative", "boundary", "edge"]
    technique: str
    priority: Literal["P1", "P2", "P3"]
    preconditions: str
    steps: List[str]
    expected_result: str


class TestDesign(BaseModel):
    test_cases: List[TestCase]
    open_questions: List[str] = Field(description="Ambiguities or assumptions the product owner should confirm")


class GenerationError(Exception):
    """The model did not return a usable result."""


# --------------------------------------------------------------------------- input

_BULLET = re.compile(r"^\s*(?:[-*]|\d+[.)])\s+")
_AC_PREFIX = re.compile(r"^\s*AC\s*(\d+)\s*[:.)-]\s*", re.IGNORECASE)


def parse_criteria(text: str) -> tuple[str, list[tuple[str, str]]]:
    """Split a story file into free-text context and numbered acceptance criteria.

    A criterion is a line starting with "AC<n>:", "-", "*" or "1." (a bullet may also
    carry an AC number: "- AC3: ..."). Criteria without an explicit AC number are
    numbered in order. Everything else is context.
    """
    context_lines: list[str] = []
    criteria: list[tuple[str, str]] = []
    for line in text.splitlines():
        bullet = _BULLET.match(line)
        rest = line[bullet.end():] if bullet else line
        ac = _AC_PREFIX.match(rest)
        body = (rest[ac.end():] if ac else rest).strip()
        if (bullet or ac) and body:
            criteria.append((f"AC{ac.group(1)}" if ac else f"AC{len(criteria) + 1}", body))
        elif line.strip():
            context_lines.append(line.strip())
    ids = [cid for cid, _ in criteria]
    if len(set(ids)) != len(ids):
        raise ValueError(f"Duplicate acceptance criterion IDs: {ids}")
    return "\n".join(context_lines), criteria


def build_user_message(context: str, criteria: list[tuple[str, str]]) -> str:
    listed = "\n".join(f"{cid}: {body}" for cid, body in criteria)
    return f"Feature context:\n{context or '(none given)'}\n\nAcceptance criteria:\n{listed}"


# --------------------------------------------------------------------------- model call

def generate(client: anthropic.Anthropic, context: str, criteria: list[tuple[str, str]]) -> TestDesign:
    if not criteria:
        raise ValueError("No acceptance criteria found. Write them as lines starting with 'AC1:', '-' or '1.'.")
    response = client.beta.messages.parse(
        model=MODEL,
        max_tokens=16000,
        # If a safety classifier declines, the API retries on Anthropic's recommended fallback model.
        betas=["server-side-fallback-2026-07-01"],
        fallbacks="default",
        output_config={"effort": "high"},
        system=SYSTEM_PROMPT,
        messages=[{"role": "user", "content": build_user_message(context, criteria)}],
        output_format=TestDesign,
    )
    if response.stop_reason == "refusal":
        raise GenerationError("The model declined this request.")
    if response.stop_reason == "max_tokens":
        raise GenerationError("The answer was cut off (max_tokens). Split the story into smaller parts.")
    if response.parsed_output is None:
        raise GenerationError(f"No structured output returned (stop_reason={response.stop_reason}).")
    return response.parsed_output


# --------------------------------------------------------------------------- review checks

def review(design: TestDesign, criteria: list[tuple[str, str]]) -> list[str]:
    """Check the generated design in code. Returns human-readable warnings."""
    warnings: list[str] = []
    known = {cid for cid, _ in criteria}
    ids = [tc.id for tc in design.test_cases]

    duplicates = sorted({i for i in ids if ids.count(i) > 1})
    if duplicates:
        warnings.append(f"Duplicate test case IDs: {', '.join(duplicates)}")

    covered: set[str] = set()
    for tc in design.test_cases:
        unknown = [c for c in tc.criteria if c not in known]
        if unknown:
            warnings.append(f"{tc.id} references unknown criteria: {', '.join(unknown)}")
        if not tc.criteria:
            warnings.append(f"{tc.id} is not linked to any acceptance criterion")
        if not tc.steps:
            warnings.append(f"{tc.id} has no steps")
        covered.update(c for c in tc.criteria if c in known)

    for cid in sorted(known - covered, key=_ac_number):
        warnings.append(f"{cid} is not covered by any test case")
    return warnings


def _ac_number(cid: str) -> int:
    digits = re.sub(r"\D", "", cid)
    return int(digits) if digits else 0


# --------------------------------------------------------------------------- output

def _cell(text: str) -> str:
    return text.replace("|", "\\|").replace("\n", " ")


def render_markdown(design: TestDesign, criteria: list[tuple[str, str]], warnings: list[str], source: str) -> str:
    out = [
        f"# Generated test cases: {source}",
        "",
        f"> Draft generated with `{MODEL}` by `tools/testcase_generator`. Review before use.",
        "",
        "## Acceptance criteria",
        "",
        *[f"- **{cid}**: {body}" for cid, body in criteria],
        "",
        "## Test cases",
        "",
        "| ID | Title | Criteria | Type | Technique | Priority | Preconditions | Steps | Expected result |",
        "|---|---|---|---|---|---|---|---|---|",
    ]
    for tc in design.test_cases:
        steps = "<br>".join(f"{n}. {_cell(s)}" for n, s in enumerate(tc.steps, 1))
        out.append(
            f"| {tc.id} | {_cell(tc.title)} | {', '.join(tc.criteria)} | {tc.type} | {_cell(tc.technique)} "
            f"| {tc.priority} | {_cell(tc.preconditions)} | {steps} | {_cell(tc.expected_result)} |"
        )

    out += ["", "## Traceability", "", "| Criterion | Test cases |", "|---|---|"]
    for cid, _ in criteria:
        linked = [tc.id for tc in design.test_cases if cid in tc.criteria]
        out.append(f"| {cid} | {', '.join(linked) if linked else '**not covered**'} |")

    out += ["", "## Open questions for the product owner", ""]
    out += [f"- {q}" for q in design.open_questions] or ["- None"]
    out += ["", "## Review warnings (automatic checks)", ""]
    out += [f"- {w}" for w in warnings] or ["- None: every criterion is covered and all IDs are unique."]
    return "\n".join(out) + "\n"


def render_robot(design: TestDesign) -> str:
    """Robot Framework skeleton: one test per case, skipped until someone automates it."""
    out = [
        "*** Settings ***",
        "Documentation       Skeleton generated by tools/testcase_generator. Each test is skipped until automated.",
        "Test Tags           generated",
        "",
        "",
        "*** Test Cases ***",
    ]
    for tc in design.test_cases:
        name = re.sub(r"\s+", " ", f"{tc.id} {tc.title}").strip()
        out.append(name)
        doc = [f"{n}. {s}" for n, s in enumerate(tc.steps, 1)] + [f"Expected: {tc.expected_result}"]
        out.append(f"    [Documentation]    {doc[0]}")
        out += [f"    ...    {line}" for line in doc[1:]]
        out.append(f"    [Tags]    {tc.priority}    {tc.type}    {'    '.join(tc.criteria)}")
        out.append("    Skip    Not automated yet")
        out.append("")
    return "\n".join(out)


# --------------------------------------------------------------------------- CLI

def main(argv: Optional[list[str]] = None, client: Optional[anthropic.Anthropic] = None) -> int:
    parser = argparse.ArgumentParser(description="Generate test cases from acceptance criteria with Claude.")
    parser.add_argument("story", type=Path, help="Text/markdown file with the user story and acceptance criteria")
    parser.add_argument("--out", type=Path, help="Write the markdown report here (default: print it)")
    parser.add_argument("--robot", type=Path, help="Also write a Robot Framework skeleton here")
    args = parser.parse_args(argv)

    context, criteria = parse_criteria(args.story.read_text(encoding="utf-8"))
    try:
        design = generate(client or anthropic.Anthropic(), context, criteria)
    except anthropic.AuthenticationError:
        print("Authentication failed. Set ANTHROPIC_API_KEY (see tools/testcase_generator/README.md).", file=sys.stderr)
        return 2
    except anthropic.RateLimitError:
        print("Rate limited by the API. Try again in a minute.", file=sys.stderr)
        return 2
    except anthropic.APIConnectionError:
        print("Could not reach the API. Check your internet connection.", file=sys.stderr)
        return 2
    except anthropic.APIStatusError as error:
        print(f"API error {error.status_code}: {error.message}", file=sys.stderr)
        return 2
    except GenerationError as error:
        print(str(error), file=sys.stderr)
        return 2

    warnings = review(design, criteria)
    report = render_markdown(design, criteria, warnings, args.story.name)
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(report, encoding="utf-8")
        print(f"Wrote {len(design.test_cases)} test cases to {args.out}")
    else:
        print(report)
    if args.robot:
        args.robot.parent.mkdir(parents=True, exist_ok=True)
        args.robot.write_text(render_robot(design), encoding="utf-8")
        print(f"Wrote Robot Framework skeleton to {args.robot}")
    for warning in warnings:
        print(f"REVIEW: {warning}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
