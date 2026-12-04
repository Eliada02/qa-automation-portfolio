# Test Plan: Swag Labs Web Shop and Restful-Booker API

| | |
|---|---|
| **Version** | 1.0 |
| **Author** | Eliada |
| **Date** | 2026-12-04 |
| **Status** | Executed, results below |

## 1. Purpose

This plan describes what is tested, how, and why, for two systems:

- **Swag Labs** ([saucedemo.com](https://www.saucedemo.com)), an e-commerce web app (UI)
- **Restful-Booker** ([restful-booker.herokuapp.com](https://restful-booker.herokuapp.com)), a hotel booking REST API

The goal is to give confidence that the business-critical flows work: logging in, buying products, and creating and managing bookings. Defects in these flows must be found and reported with enough evidence for a developer to fix them.

## 2. Scope

### In scope

| Area | Features |
|---|---|
| Login and access control (UI) | Valid login, locked-out user, field validation, logout, deep links to protected pages, back button after logout |
| Cart and checkout (UI) | Add/remove products, cart badge, cart persistence on reload, checkout form validation, order totals (subtotal + tax = total), order completion |
| Product sorting (UI) | Price low→high, high→low, name A→Z, Z→A |
| Booking API | Health check, authentication, create / read / update / delete, filtering, authorization (403), not found (404), input validation |
| Viewports | Desktop (1366×900) and mobile (390×844) |

### Out of scope (and why)

| Item | Reason |
|---|---|
| Payment processing | The demo app has no real payment step |
| Performance and load testing | Public demo servers; load testing them would be abusive and results not meaningful |
| Cross-browser (Firefox, Safari, Edge) | Chrome only in this cycle; the suite supports `--variable BROWSER:firefox` for a later cycle |
| Accessibility (WCAG) audit | Planned as a separate manual activity |
| `performance_glitch_user`, `error_user`, `visual_user` | Lower risk for this cycle; candidates for the next one |

## 3. Risk analysis

Risk = **Likelihood** of failure × **Impact** if it fails (1 = low, 3 = high). Higher score means more and deeper tests.

| ID | Risk | Likelihood | Impact | Score | Mitigation (tests) |
|---|---|---|---|---|---|
| R1 | Users cannot log in, or the wrong users get in | 2 | 3 | **6** | Positive + 5 data-driven negative login cases, locked user, deep-link and back-button checks |
| R2 | Checkout broken, so no sales | 2 | 3 | **6** | Full E2E purchase on desktop and mobile, form validation, `problem_user` checkout |
| R3 | Order total calculated wrong | 2 | 3 | **6** | Subtotal checked against item prices, total = subtotal + tax |
| R4 | API accepts changes without a valid token | 2 | 3 | **6** | Update without token → 403, delete with invalid token → 403, data unchanged afterwards |
| R5 | API returns wrong status codes, so clients mishandle errors | 3 | 2 | **6** | 401 on bad credentials, 404 on missing booking, 400 on invalid input |
| R6 | Booking data saved incorrectly | 1 | 3 | 3 | Create then read back and compare every field; full CRUD lifecycle |
| R7 | Cart loses items | 1 | 2 | 2 | Cart persists after page reload |
| R8 | Sorting shows wrong order | 2 | 1 | 2 | All 4 sort options checked against the real values |
| R9 | Layout breaks on mobile | 2 | 2 | 4 | Whole UI suite runs again at 390×844 in CI |

## 4. Test approach

- **Automation first** for regression: Robot Framework + SeleniumLibrary (UI) and RequestsLibrary (API), with the Page Object pattern.
- **Test design techniques:**
  - *Equivalence partitioning*: valid vs invalid credentials, valid vs invalid tokens
  - *Boundary / empty values*: each required checkout field left empty
  - *State transitions*: login → logout → back button; create → update → delete → 404
  - *Error guessing*: case-sensitive usernames, SQL-injection style input
  - *Data-driven templates*: negative cases kept in readable tables
- **Known defects** stay in the suite tagged `known-defect`. They are reported as SKIP while the bug exists and turn PASS by themselves once it is fixed, so a fix is detected automatically.
- **Evidence:** screenshot on every UI failure (automatic), raw HTTP request/response for API defects, DOM values and console output from the browser (DevTools).

## 5. Test environment

| Item | Value |
|---|---|
| OS | Windows 11 (local), Ubuntu latest (CI) |
| Browser | Google Chrome 158 (headed and headless) |
| Python | 3.12 |
| Tools | Robot Framework 7.5, SeleniumLibrary 6.9, RequestsLibrary 0.9.7, Selenium 4.54 |
| CI | GitHub Actions: API job + UI job (desktop and mobile matrix), on every push and nightly on weekdays |
| Test data | Public demo users (`standard_user`, `locked_out_user`, `problem_user`); API bookings created by the tests themselves, unique names where needed |

## 6. Entry and exit criteria

**Entry:** both systems reachable; dependencies installed; smoke tests (`--include smoke`) pass.

**Exit:**
- 100% of planned test cases executed
- 0 failing tests outside the `known-defect` tag
- Every defect found has a bug report with steps, expected vs actual result, and evidence
- No open Critical defect on the main path (`standard_user`) of login or checkout

## 7. Deliverables

| Deliverable | Location |
|---|---|
| Test plan (this document) | `docs/test-plan.md` |
| Test cases with traceability to automated tests | `docs/test-cases.md` |
| Bug reports | `docs/bug-reports/` |
| Raw evidence | `docs/evidence/` |
| Automated test reports | `results/` locally, "Artifacts" in GitHub Actions |

## 8. Results (cycle 1, 2026-12-04)

| Suite | Total | Pass | Skip (known defect) | Fail |
|---|---|---|---|---|
| API | 11 | 9 | 2 | 0 |
| UI desktop | 13 | 11 | 2 | 0 |
| UI mobile | 13 | 11 | 2 | 0 |

**Defects reported:** 4 ([D-01](bug-reports/D-01-auth-invalid-credentials-200.md), [D-02](bug-reports/D-02-booking-missing-field-500.md), [D-03](bug-reports/D-03-problem-user-last-name.md), [D-04](bug-reports/D-04-problem-user-sorting.md)).

**Exit criteria:** met. The Critical defect D-03 affects only `problem_user`; the main checkout path for `standard_user` passes on desktop and mobile.

**Other observations (not yet reported, need more investigation):**
- `problem_user` sees the same image for every product on the inventory page.
- For `problem_user`, the "Add to cart", cart and "Checkout" buttons sometimes do not respond. This could not be reproduced every time, so it needs more runs before it is reported.
- A test-automation issue was found and fixed during the first run: locator variables were being overwritten by keyword arguments with the same name (Robot Framework variable names are case-insensitive).
