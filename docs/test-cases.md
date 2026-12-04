# Test Cases

Each test case is linked to the automated test that implements it (**traceability**) and to the risk it covers in the [test plan](test-plan.md#3-risk-analysis).

**Priority:** P1 = must pass before release, P2 = important, P3 = nice to have.
**Status:** result of cycle 1 (2026-12-04), desktop and mobile. `SKIP` = known defect, see bug report.

Common precondition for UI cases: the browser is open on https://www.saucedemo.com. Password for all users: `secret_sauce`.

---

## Login and access control (UI): `tests/ui/login.robot`

| ID | Title | Steps | Expected result | Priority | Technique | Risk | Automated test | Status |
|---|---|---|---|---|---|---|---|---|
| TC-LOG-01 | Valid user can log in | 1. Enter `standard_user` and password 2. Click Login | Products page opens, title "Products" | P1 | Equivalence (valid) | R1 | Standard User Can Log In | PASS |
| TC-LOG-02 | Locked user is blocked | 1. Log in as `locked_out_user` | Error "Sorry, this user has been locked out." and user stays on login page | P1 | Equivalence (invalid) | R1 | Locked Out User Is Blocked With Clear Message | PASS |
| TC-LOG-03 | Username required | 1. Leave username empty 2. Enter password 3. Login | Error "Username is required" | P2 | Empty value | R1 | Invalid Login Attempts Show Correct Validation (row 1) | PASS |
| TC-LOG-04 | Password required | 1. Enter username 2. Leave password empty 3. Login | Error "Password is required" | P2 | Empty value | R1 | Invalid Login Attempts… (row 2) | PASS |
| TC-LOG-05 | Wrong password rejected | 1. `standard_user` + `wrong_pass` | Error "Username and password do not match…" | P1 | Equivalence (invalid) | R1 | Invalid Login Attempts… (row 3) | PASS |
| TC-LOG-06 | Username is case-sensitive | 1. `STANDARD_USER` + valid password | Login rejected with "do not match" error | P2 | Error guessing | R1 | Invalid Login Attempts… (row 4) | PASS |
| TC-LOG-07 | Injection-style input rejected | 1. Username `' OR 1=1 --` + valid password | Login rejected, no crash, no access | P1 | Error guessing (security) | R1 | Invalid Login Attempts… (row 5) | PASS |
| TC-LOG-08 | User can log out | 1. Log in 2. Open menu 3. Click Logout | Login page is shown | P1 | State transition | R1 | User Can Log Out | PASS |
| TC-LOG-09 | Protected page needs login | 1. Without logging in, open `/inventory.html` | Redirect to login with message "You can only access '/inventory.html' when you are logged in" | P1 | Security | R1 | Protected Page Cannot Be Opened Without Login | PASS |
| TC-LOG-10 | Back button after logout | 1. Log in 2. Log out 3. Press browser Back 4. Reload | Login page; session is not restored | P1 | State transition (security) | R1 | Back Button After Logout Does Not Restore Session | PASS |

## Cart and checkout (UI): `tests/ui/checkout.robot`

| ID | Title | Steps | Expected result | Priority | Technique | Risk | Automated test | Status |
|---|---|---|---|---|---|---|---|---|
| TC-CHK-01 | Complete purchase end to end | 1. Log in as `standard_user` 2. Add Backpack and Bike Light 3. Open cart 4. Checkout with Test / User / 1001 5. Check totals 6. Finish | Badge shows 2; both products in cart; overview opens; subtotal = sum of prices; total = subtotal + tax; "Thank you for your order!"; badge cleared | P1 | E2E / happy path | R2, R3 | Complete Purchase End To End | PASS |
| TC-CHK-02 | Cart badge follows add/remove | 1. Add 2 products 2. Remove both | Badge 1 → 2 → 1 → hidden | P2 | State transition | R7 | Adding And Removing Products Updates Cart Badge | PASS |
| TC-CHK-03 | Cart survives page reload | 1. Add Fleece Jacket 2. Reload page 3. Open cart | Badge still 1; product in cart | P2 | Edge case | R7 | Cart Keeps Products After Page Reload | PASS |
| TC-CHK-04 | First name required | 1. Open checkout form 2. Leave First Name empty 3. Continue | "Error: First Name is required"; stays on step one | P2 | Empty value | R2 | Checkout Form Validates Required Fields (row 1) | PASS |
| TC-CHK-05 | Last name required | Same, Last Name empty | "Error: Last Name is required" | P2 | Empty value | R2 | Checkout Form Validates… (row 2) | PASS |
| TC-CHK-06 | Postal code required | Same, Postal Code empty | "Error: Postal Code is required" | P2 | Empty value | R2 | Checkout Form Validates… (row 3) | PASS |
| TC-CHK-07 | Problem user can complete checkout form | 1. Log in as `problem_user` 2. Add a product 3. Checkout 4. Fill Test / User / 1001 5. Continue | Checkout overview opens | P1 | Equivalence (other user type) | R2 | Problem User Can Complete Checkout Information | SKIP → [D-03](bug-reports/D-03-problem-user-last-name.md) |

## Product sorting (UI): `tests/ui/checkout.robot`

| ID | Title | Steps | Expected result | Priority | Technique | Risk | Automated test | Status |
|---|---|---|---|---|---|---|---|---|
| TC-SRT-01 | All sort options work | 1. Log in as `standard_user` 2. Sort by price low→high, high→low, name Z→A, A→Z | After each sort, the list order matches the real values | P3 | Equivalence (each option) | R8 | Products Can Be Sorted By Price And Name | PASS |
| TC-SRT-02 | Problem user can sort by price | 1. Log in as `problem_user` 2. Sort price low→high | Prices in ascending order | P3 | Equivalence (other user type) | R8 | Problem User Can Sort Products By Price | SKIP → [D-04](bug-reports/D-04-problem-user-sorting.md) |

## Booking API: `tests/api/booking_api.robot`

Base URL: `https://restful-booker.herokuapp.com`. Admin credentials: `admin` / `password123` (public demo values).

| ID | Title | Request | Expected result | Priority | Technique | Risk | Automated test | Status |
|---|---|---|---|---|---|---|---|---|
| TC-API-01 | Health check | `GET /ping` | `201` | P1 | Smoke | – | Health Check Responds | PASS |
| TC-API-02 | Valid credentials return token | `POST /auth` with valid credentials | `200`, body has non-empty `token` | P1 | Equivalence (valid) | R4 | Valid Credentials Return Auth Token | PASS |
| TC-API-03 | Invalid credentials give no token | `POST /auth` with wrong password | Body has no `token` | P1 | Equivalence (invalid) | R4 | Invalid Credentials Do Not Return Token | PASS |
| TC-API-04 | Invalid credentials return 401 | `POST /auth` with wrong password | `401 Unauthorized` | P2 | Error handling | R5 | Invalid Credentials Return 401 Unauthorized | SKIP → [D-01](bug-reports/D-01-auth-invalid-credentials-200.md) |
| TC-API-05 | Created booking is stored correctly | `POST /booking`, then `GET /booking/{id}` | Every field returned equals what was sent | P1 | Data integrity | R6 | Created Booking Is Stored Correctly | PASS |
| TC-API-06 | Full lifecycle | Create → `PUT` with token → `GET` → `DELETE` with token → `GET` | Update `200` and data changed; delete `201`; then `404` | P1 | State transition | R6 | Booking Full Lifecycle Create Update Delete | PASS |
| TC-API-07 | Update without token is forbidden | `PUT /booking/{id}` without token | `403`; booking unchanged | P1 | Security | R4 | Update Without Token Is Forbidden | PASS |
| TC-API-08 | Delete with invalid token is forbidden | `DELETE /booking/{id}` with fake token | `403`; booking still exists | P1 | Security | R4 | Delete With Invalid Token Is Forbidden | PASS |
| TC-API-09 | Filter bookings by name | `GET /booking?firstname=…&lastname=…` | Result contains the new booking's id | P3 | Functional | R6 | Bookings Can Be Filtered By Name | PASS |
| TC-API-10 | Missing booking returns 404 | `GET /booking/999999999` | `404` | P2 | Error handling | R5 | Non Existing Booking Returns 404 | PASS |
| TC-API-11 | Missing required field returns 400 | `POST /booking` without `firstname` | `400` with a validation message | P2 | Error handling | R5 | Booking With Missing Required Field Returns 400 | SKIP → [D-02](bug-reports/D-02-booking-missing-field-500.md) |

---

## Summary

| Area | Cases | Pass | Skip (defect) | Fail |
|---|---|---|---|---|
| Login and access control | 10 | 10 | 0 | 0 |
| Cart and checkout | 7 | 6 | 1 | 0 |
| Sorting | 2 | 1 | 1 | 0 |
| Booking API | 11 | 9 | 2 | 0 |
| **Total** | **30** | **26** | **4** | **0** |

30 test cases are covered by 24 automated tests, because the data-driven tests run several cases each (login validation: 5, checkout validation: 3).
