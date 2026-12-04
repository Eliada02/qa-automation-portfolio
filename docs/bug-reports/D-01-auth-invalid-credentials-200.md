# D-01: `POST /auth` returns `200 OK` for invalid credentials instead of `401`

| Field | Value |
|---|---|
| **ID** | D-01 |
| **Component** | Booking API: `/auth` |
| **Severity** | Major |
| **Priority** | P2 |
| **Status** | Open |
| **Reported by** | Eliada, 2026-12-04 |
| **Environment** | https://restful-booker.herokuapp.com (public demo), checked with curl and Python `requests` |
| **Reproducible** | Always (every run) |
| **Automated test** | `tests/api/booking_api.robot` → *Invalid Credentials Return 401 Unauthorized* (tag `known-defect`) |

## Summary

When the username or password is wrong, the API answers with HTTP **200 OK** and the body `{"reason":"Bad credentials"}`. A failed login should return **401 Unauthorized**.

## Steps to reproduce

1. Send this request:
   ```bash
   curl -i -X POST https://restful-booker.herokuapp.com/auth \
     -H "Content-Type: application/json" \
     -d '{"username":"admin","password":"wrong"}'
   ```
2. Look at the status code.

## Expected result

`HTTP/1.1 401 Unauthorized`, optionally with a JSON error body.

## Actual result

```
HTTP/1.1 200 OK
Content-Type: application/json; charset=utf-8

{"reason":"Bad credentials"}
```

## Impact

- Clients that check only the status code (a very common pattern, e.g. `if response.ok`) treat a failed login as a success and then fail later with confusing errors.
- Monitoring and security tools that count `401` responses to detect brute-force attacks will not see these failed attempts.

## Evidence

- Raw request and response: [`../evidence/D-01-auth-response.txt`](../evidence/D-01-auth-response.txt)
- How to see it in DevTools: open DevTools → **Network**, send the request (e.g. from the Console with `fetch`), select the `auth` request → **Headers** shows `Status Code: 200 OK`, **Response** shows `{"reason":"Bad credentials"}`.

## Suggested fix

Return `401 Unauthorized` when credentials are invalid. Keep the JSON body for the error reason.
