# Test case generator (AI-assisted)

A small command-line tool that turns a user story with acceptance criteria into a **draft** set of test cases, using Claude (`claude-opus-5-5`) through the official Anthropic Python SDK.

It does **not** replace test design. It gives a QA engineer a fast first draft, and it checks that draft in code before anyone relies on it.

## What it produces

From a file like [`examples/checkout_information.md`](examples/checkout_information.md) it writes:

1. **A markdown report** with:
   - a test case table (ID, title, linked criteria, type, technique, priority, preconditions, steps, expected result), in the same format as [`docs/test-cases.md`](../../docs/test-cases.md)
   - a **traceability** table (criterion → test cases)
   - **open questions for the product owner**: ambiguities the model found instead of guessing
   - **review warnings** from automatic checks
2. **Optionally, a Robot Framework skeleton**: one test per case, with the steps as documentation and tags for priority, type and criteria. Each test calls `Skip    Not automated yet` until someone automates it, so the skeleton can sit in the suite without breaking the build.

## How it keeps the AI output honest

| Risk with AI-generated tests | What the tool does |
|---|---|
| Output in a random format | **Structured output**: the response must match a Pydantic schema (`TestDesign`), so every case has the same fields and allowed values (`P1`–`P3`, `positive`/`negative`/`boundary`/`edge`) |
| A criterion is silently skipped | The code checks that **every criterion is covered** by at least one test case |
| Invented requirements | The prompt tells the model to put assumptions in **open questions**, not into expected results |
| References to criteria that don't exist, duplicate IDs, cases without steps | Flagged as **review warnings** |
| The request is declined or cut off | `stop_reason` is checked (`refusal`, `max_tokens`) and the tool exits with a clear message instead of writing half a file |

The final decision stays with the person who reviews the draft.

## Setup

```powershell
pip install -r tools/testcase_generator/requirements.txt
$env:ANTHROPIC_API_KEY = "sk-ant-..."     # your key from https://console.anthropic.com
```

On macOS/Linux: `export ANTHROPIC_API_KEY=sk-ant-...`. Never commit the key.

## Usage

```powershell
python tools/testcase_generator/tcgen.py tools/testcase_generator/examples/checkout_information.md `
    --out generated/checkout_information.md `
    --robot generated/checkout_information.robot
```

Without `--out`, the report is printed to the console. Review warnings are printed as `REVIEW: ...` lines.

### Input format

Free text is treated as context (the user story). Acceptance criteria are lines that start with `AC1:`, `-`, `*` or `1.`. A bullet can also carry its own number (`- AC3: ...`). Criteria without a number are numbered in order.

## Cost

Each run is a single API request. Pricing for `claude-opus-5-5` is $4 per million input tokens and $20 per million output tokens; a story the size of the example is a small fraction of that. The tool uses `effort: high`, because test design benefits from careful reasoning.

## Tests

```powershell
python -m pytest tools/testcase_generator -v
```

The tests need **no API key and no network**:

- `tests/test_tcgen.py` replaces the Claude client with a fake, and covers input parsing, the request, error handling (refusal, cut-off output), the review checks, and both output formats.
- `tests/test_sdk_request.py` runs the **real SDK** against a mock HTTP transport. It checks that the SDK accepts the Pydantic schema, sends the expected request body, and parses a realistic response.

They run in CI on every push (job `tool-tests`).

## Limitations

- The model only knows what is in the story file. Expected results that depend on exact UI texts are only as good as the criteria.
- Generated cases are a draft: review them, merge duplicates, and add cases from your own domain knowledge.
- The Robot skeleton contains no keywords yet; implementing the steps is still manual work.
