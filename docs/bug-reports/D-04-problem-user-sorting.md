# D-04: Sorting products has no effect for `problem_user`

| Field | Value |
|---|---|
| **ID** | D-04 |
| **Component** | Web UI: Products page (`/inventory.html`), sort dropdown |
| **Severity** | Minor (products can still be found and bought) |
| **Priority** | P3 |
| **Status** | Open |
| **Reported by** | Eliada, 2026-12-04 |
| **Environment** | https://www.saucedemo.com, Chrome 158, Windows 11, desktop 1366×900 and mobile 390×844 |
| **User** | `problem_user` (does **not** happen for `standard_user`) |
| **Reproducible** | Always |
| **Automated test** | `tests/ui/checkout.robot` → *Problem User Can Sort Products By Price* (tag `known-defect`) |

## Summary

When `problem_user` chooses **Price (low to high)** in the sort dropdown, the product list does not change and the dropdown jumps back to **Name (A to Z)**.

## Steps to reproduce

1. Log in as `problem_user` / `secret_sauce`.
2. On the Products page, open the sort dropdown (top right).
3. Choose **Price (low to high)**.

## Expected result

Products are shown in ascending price order: 7.99, 9.99, 15.99, 15.99, 29.99, 49.99. The dropdown shows "Price (low to high)". This is what happens for `standard_user`.

## Actual result

- The order stays the same: 29.99, 9.99, 15.99, 49.99, 7.99, 15.99.
- The dropdown shows **"Name (A to Z)"** again.
- The automated test reports: `Index 0: 29.99 != 7.99`.

## Evidence

- Screenshot after choosing "Price (low to high)": [`../evidence/D-04-problem-user-sort.png`](../evidence/D-04-problem-user-sort.png)
- Price lists before and after, compared with `standard_user`: [`../evidence/D-04-sort-values.txt`](../evidence/D-04-sort-values.txt)
- How to check it in DevTools: **Elements** → `select.product_sort_container` → its `value` goes back to `az` right after choosing `lohi`. **Console**: no application errors.

## Impact

Users cannot find the cheapest or most expensive products quickly. It does not block buying, so severity is Minor.

## Notes

On the same page, `problem_user` sees the same product image for every product (visible in the screenshot). This is a separate issue and is not part of this report.
