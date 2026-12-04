"""Unit tests for tcgen. No API key needed: the Claude client is replaced by a fake."""

import sys
from pathlib import Path
from types import SimpleNamespace

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import tcgen  # noqa: E402

EXAMPLE = Path(__file__).resolve().parents[1] / "examples" / "checkout_information.md"


def make_case(case_id, criteria, **overrides):
    data = dict(
        id=case_id, title=f"Case {case_id}", criteria=criteria, type="positive",
        technique="equivalence partitioning", priority="P1",
        preconditions="User is logged in", steps=["Open the page", "Click Continue"],
        expected_result="Overview page opens",
    )
    data.update(overrides)
    return tcgen.TestCase(**data)


class FakeClient:
    """Mimics client.beta.messages.parse and records the request."""

    def __init__(self, design=None, stop_reason="end_turn"):
        self.calls = []
        self._response = SimpleNamespace(parsed_output=design, stop_reason=stop_reason)
        self.beta = SimpleNamespace(messages=SimpleNamespace(parse=self._parse))

    def _parse(self, **kwargs):
        self.calls.append(kwargs)
        return self._response


# ------------------------------------------------------------------ parse_criteria

def test_parse_criteria_reads_explicit_ac_ids_and_context():
    context, criteria = tcgen.parse_criteria(EXAMPLE.read_text(encoding="utf-8"))
    assert [cid for cid, _ in criteria] == ["AC1", "AC2", "AC3", "AC4", "AC5"]
    assert criteria[0][1].startswith('The "Your Information" page')
    assert "As a logged-in customer" in context


@pytest.mark.parametrize("line, expected", [
    ("- Users can log out", ("AC1", "Users can log out")),
    ("* Users can log out", ("AC1", "Users can log out")),
    ("1. Users can log out", ("AC1", "Users can log out")),
    ("- AC7: Users can log out", ("AC7", "Users can log out")),
    ("ac3) Users can log out", ("AC3", "Users can log out")),
])
def test_parse_criteria_accepts_common_formats(line, expected):
    _, criteria = tcgen.parse_criteria(line)
    assert criteria == [expected]


def test_parse_criteria_numbers_plain_bullets_in_order():
    _, criteria = tcgen.parse_criteria("Story text\n- first\n- second\n")
    assert criteria == [("AC1", "first"), ("AC2", "second")]


def test_parse_criteria_rejects_duplicate_ids():
    with pytest.raises(ValueError, match="Duplicate"):
        tcgen.parse_criteria("AC1: one\nAC1: again")


# ------------------------------------------------------------------ generate

def test_generate_sends_criteria_and_uses_structured_output():
    design = tcgen.TestDesign(test_cases=[make_case("TC-01", ["AC1"])], open_questions=[])
    client = FakeClient(design)
    result = tcgen.generate(client, "Context", [("AC1", "Login works")])

    assert result is design
    call = client.calls[0]
    assert call["model"] == "claude-opus-5-5"
    assert call["output_format"] is tcgen.TestDesign
    assert call["fallbacks"] == "default"
    assert "AC1: Login works" in call["messages"][0]["content"]


@pytest.mark.parametrize("stop_reason, message", [
    ("refusal", "declined"),
    ("max_tokens", "cut off"),
])
def test_generate_raises_on_unusable_stop_reason(stop_reason, message):
    client = FakeClient(design=None, stop_reason=stop_reason)
    with pytest.raises(tcgen.GenerationError, match=message):
        tcgen.generate(client, "", [("AC1", "x")])


def test_generate_requires_criteria():
    with pytest.raises(ValueError, match="No acceptance criteria"):
        tcgen.generate(FakeClient(), "", [])


# ------------------------------------------------------------------ review

CRITERIA = [("AC1", "a"), ("AC2", "b"), ("AC3", "c")]


def test_review_passes_when_everything_is_covered():
    design = tcgen.TestDesign(
        test_cases=[make_case("TC-01", ["AC1", "AC2"]), make_case("TC-02", ["AC3"])],
        open_questions=[],
    )
    assert tcgen.review(design, CRITERIA) == []


def test_review_flags_missing_coverage_unknown_criteria_and_duplicates():
    design = tcgen.TestDesign(
        test_cases=[
            make_case("TC-01", ["AC1", "AC9"]),
            make_case("TC-01", []),
            make_case("TC-03", ["AC2"], steps=[]),
        ],
        open_questions=[],
    )
    warnings = tcgen.review(design, CRITERIA)
    assert "Duplicate test case IDs: TC-01" in warnings
    assert "TC-01 references unknown criteria: AC9" in warnings
    assert "TC-01 is not linked to any acceptance criterion" in warnings
    assert "TC-03 has no steps" in warnings
    assert "AC3 is not covered by any test case" in warnings


# ------------------------------------------------------------------ rendering + CLI

def test_render_markdown_has_table_traceability_and_escaped_pipes():
    design = tcgen.TestDesign(
        test_cases=[make_case("TC-01", ["AC1"], title="Empty | first name")],
        open_questions=["Max length of the postal code?"],
    )
    md = tcgen.render_markdown(design, [("AC1", "a"), ("AC2", "b")], ["AC2 is not covered by any test case"], "x.md")
    assert "| TC-01 | Empty \\| first name | AC1 |" in md
    assert "| AC2 | **not covered** |" in md
    assert "- Max length of the postal code?" in md
    assert "- AC2 is not covered by any test case" in md


def test_render_robot_creates_skipped_test_per_case():
    design = tcgen.TestDesign(test_cases=[make_case("TC-01", ["AC1"]), make_case("TC-02", ["AC2"])], open_questions=[])
    robot = tcgen.render_robot(design)
    assert robot.count("    Skip    Not automated yet") == 2
    assert "TC-02 Case TC-02" in robot
    assert "    [Tags]    P1    positive    AC1" in robot


def test_main_writes_markdown_and_robot_files(tmp_path, capsys):
    design = tcgen.TestDesign(
        test_cases=[make_case(f"TC-0{i}", [f"AC{i}"]) for i in range(1, 6)],
        open_questions=[],
    )
    out, robot = tmp_path / "cases.md", tmp_path / "cases.robot"
    code = tcgen.main([str(EXAMPLE), "--out", str(out), "--robot", str(robot)], client=FakeClient(design))

    assert code == 0
    assert "| AC5 | TC-05 |" in out.read_text(encoding="utf-8")
    assert "*** Test Cases ***" in robot.read_text(encoding="utf-8")
    assert "REVIEW:" not in capsys.readouterr().err


def test_main_returns_error_code_when_generation_fails(capsys):
    code = tcgen.main([str(EXAMPLE)], client=FakeClient(design=None, stop_reason="refusal"))
    assert code == 2
    assert "declined" in capsys.readouterr().err
