# D-03: `problem_user` cannot enter a Last Name, so checkout is blocked

| Field | Value |
|---|---|
| **ID** | D-03 |
| **Component** | Web UI: Checkout → "Your Information" (`/checkout-step-one.html`) |
| **Severity** | Critical (the user cannot complete a purchase) |
| **Priority** | P1 |
| **Status** | Open |
| **Reported by** | Eliada, 2026-12-04 |
| **Environment** | https://www.saucedemo.com, Chrome 158, Windows 11, desktop 1366×900 and mobile 390×844 |
| **User** | `problem_user` (does **not** happen for `standard_user`) |
| **Reproducible** | Every time the checkout form is reached (4 of 4 automated runs that reached the form, desktop and mobile, + a scripted check of the DOM values) |
| **Automated test** | `tests/ui/checkout.robot` → *Problem User Can Complete Checkout Information* (tag `known-defect`) |

## Summary

On the checkout form, text typed into **Last Name** is not kept. Instead, the **First Name** field changes, and Last Name stays empty. The user cannot get past this step, and no error message explains why.

## Preconditions

Logged in as `problem_user` / `secret_sauce`, with at least one product in the cart.

## Steps to reproduce

1. Log in as `problem_user`.
2. Click **Add to cart** on "Sauce Labs Backpack".
3. Open the cart and click **Checkout**.
4. Type `Test` in **First Name**.
5. Type `User` in **Last Name**.
6. Type `1001` in **Zip/Postal Code**.
7. Click **Continue**.

## Expected result

All three fields keep the typed values, and the **Checkout: Overview** page (`/checkout-step-two.html`) opens. The same steps work for `standard_user`.

## Actual result

- After step 5, **Last Name is empty**, and First Name has changed (in the scripted DOM check it became `r`, the last typed letter).
- After step 7, the user **stays on** `/checkout-step-one.html`. No error message is shown.

## Evidence

- Screenshot from the automated run (taken by the test on failure): [`../evidence/D-03-problem-user-checkout.png`](../evidence/D-03-problem-user-checkout.png). Last Name is empty after Continue.
- Field values read from the DOM, compared with `standard_user`: [`../evidence/D-03-dom-values.txt`](../evidence/D-03-dom-values.txt)
- How to check it in DevTools: **Elements** → select `<input id="last-name">` → **Properties** → `value` is `""` after typing. The same check on `#first-name` shows that its value changed.
- Console: no application errors are logged (only unrelated third-party telemetry `4xx`), so the bug fails silently.

## Impact

Any customer affected by this cannot buy anything: the checkout is fully blocked, with no message telling them why.

## Notes

- During testing, buttons sometimes did not respond. Further investigation showed this happened for all users during certain periods, so it is an environment issue and not part of this defect (see [test plan, section 9](../test-plan.md#9-investigation-intermittent-ui-failures-in-ci)).
