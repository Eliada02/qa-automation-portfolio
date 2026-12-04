# QA Automation Portfolio: Web UI and REST API

![QA Automation](https://github.com/Eliada02/qa-automation-portfolio/actions/workflows/tests.yml/badge.svg)

Automated test suite built with **Robot Framework** and **Python**. It covers:

- **Web UI** for an e-commerce demo app ([saucedemo.com](https://www.saucedemo.com)), run on **desktop and mobile viewports**
- **REST API** for a booking service ([restful-booker](https://restful-booker.herokuapp.com))
- **CI/CD** with GitHub Actions on every push, plus a nightly regression run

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
| D-01 | API /auth | Invalid credentials return `200 OK` instead of `401` | Major |
| D-02 | API /booking | Missing required field returns `500` instead of `400` | Major |
| D-03 | UI checkout | `problem_user` cannot fill Last Name, so checkout is blocked | Critical |
| D-04 | UI sorting | Sorting has no effect for `problem_user` | Minor |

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
tests/
  ui/login.robot
  ui/checkout.robot
  api/booking_api.robot
.github/workflows/tests.yml    # CI: API job + UI job (desktop and mobile matrix)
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
