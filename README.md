# QA Automation Portfolio: Web UI and REST API

![QA Automation](https://github.com/Eliada02/qa-automation-portfolio/actions/workflows/tests.yml/badge.svg)

Automated test suite built with **Robot Framework** and **Python**. It covers:

- **Web UI** for an e-commerce demo app ([saucedemo.com](https://www.saucedemo.com)), run on **desktop and mobile viewports**
- **REST API** for a booking service ([restful-booker](https://restful-booker.herokuapp.com))
- **CI/CD** with GitHub Actions on every push, plus a nightly regression run

## QA documentation

| Document | What it contains |
|---|---|
| [Test plan](docs/test-plan.md) | Scope, risk analysis (likelihood × impact), approach, environment, entry/exit criteria, results |
| [Test cases](docs/test-cases.md) | 30 test cases with steps, expected results, priority, and traceability to the automated tests |
| [Bug reports](docs/bug-reports/) | 4 defect reports with evidence in [`docs/evidence`](docs/evidence/) |

## AI-assisted test design

[`tools/testcase_generator`](tools/testcase_generator/) turns a user story with acceptance criteria into a **draft** set of test cases using Claude, plus an optional Robot Framework skeleton. The output is a structured schema, and it is checked in code: every criterion must be covered, IDs must be unique, and ambiguities go to "open questions for the product owner" instead of being invented. A person still reviews the result. The tool has its own unit tests (no API key needed), which run in CI.

```bash
python tools/testcase_generator/tcgen.py tools/testcase_generator/examples/checkout_information.md --out generated/checkout.md --robot generated/checkout.robot
```

## Testing approach

Coverage is **risk-based**. The flows that would hurt the business most if they broke get the most tests:

| Area | Risk | Why | Coverage |
|---|---|---|---|
| Login and access control | High | Nobody can use the app if it fails, and it is a security boundary | Positive, data-driven negative, session/back-button and deep-link access checks |
| Cart and checkout | High | Directly blocks revenue | Full E2E purchase, totals calculation (subtotal + tax), form validation, cart persistence |
| Product sorting | Medium | Affects product discovery | All 4 sort options, verified against the real values |
| Booking API, auth and CRUD | High | Data integrity and authorization | Full lifecycle, 401/403/404 handling, filtering |
| API input validation | Medium | Bad input should fail cleanly | Missing required fields |

Test design techniques used: **equivalence partitioning** (valid and invalid credentials), **boundary and empty-value cases** (empty required fields), **state transitions** (login → logout → back button), and **data-driven templates** to keep the negative cases readable.

## Defects found

Tests for known defects are tagged `known-defect`. CI runs them with `--skiponfailure known-defect`, so they show up as **SKIP** while the bug exists and turn **PASS** automatically once it is fixed.

| ID | Area | Defect | Severity |
|---|---|---|---|
| [D-01](docs/bug-reports/D-01-auth-invalid-credentials-200.md) | API /auth | Invalid credentials return `200 OK` instead of `401` | Major |
| [D-02](docs/bug-reports/D-02-booking-missing-field-500.md) | API /booking | Missing required field returns `500` instead of `400` | Major |
| [D-03](docs/bug-reports/D-03-problem-user-last-name.md) | UI checkout | `problem_user` cannot fill Last Name, so checkout is blocked | Critical |
| [D-04](docs/bug-reports/D-04-problem-user-sorting.md) | UI sorting | Sorting has no effect for `problem_user` | Minor |

Each report has steps to reproduce, expected vs actual result, impact and evidence (raw HTTP responses, screenshots, DOM values).

## Project structure

```
resources/
  common.resource              # browser setup, viewport, shared variables
  pages/                       # Page Object pattern, one file per page
    login_page.resource
    inventory_page.resource
    cart_checkout_page.resource
  api/
    booking_api.resource       # reusable API client keywords
docs/
  test-plan.md                 # scope, risk analysis, approach, results
  test-cases.md                # test cases + traceability to automated tests
  bug-reports/                 # D-01 ... D-04
  evidence/                    # raw HTTP responses, screenshots, DOM values
tests/
  ui/login.robot
  ui/checkout.robot
  api/booking_api.robot
tools/
  testcase_generator/          # AI-assisted test case drafts from acceptance criteria (+ unit tests)
.github/workflows/tests.yml    # CI: API job, tool tests, UI job (desktop and mobile matrix)
```

## Run locally

```bash
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt

robot --outputdir results --skiponfailure known-defect tests          # everything
robot --outputdir results --include smoke tests                         # smoke only
robot --outputdir results tests/api                                     # API only
robot --outputdir results --variable BROWSER:headlesschrome tests/ui    # UI headless
robot --outputdir results --variable VIEWPORT:mobile tests/ui           # mobile viewport
```

Open `results/report.html` to see the results. If a UI test fails, a screenshot is saved automatically.

**Tags:** `smoke`, `critical`, `regression`, `negative`, `security`, `edge-case`, `e2e`, `known-defect`, `ui`, `api`
