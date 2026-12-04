# D-02: `POST /booking` without `firstname` returns `500 Internal Server Error` instead of `400`

| Field | Value |
|---|---|
| **ID** | D-02 |
| **Component** | Booking API: `/booking` (create) |
| **Severity** | Major |
| **Priority** | P2 |
| **Status** | Open |
| **Reported by** | Eliada, 2026-12-04 |
| **Environment** | https://restful-booker.herokuapp.com (public demo), checked with curl and Python `requests` |
| **Reproducible** | Always |
| **Automated test** | `tests/api/booking_api.robot` → *Booking With Missing Required Field Returns 400* (tag `known-defect`) |

## Summary

If a required field (`firstname`) is missing from the request body, the server crashes and returns **500 Internal Server Error** with a plain-text body. It should reject the request with **400 Bad Request** and say which field is missing.

## Steps to reproduce

1. Send a valid booking body, but without `firstname`:
   ```bash
   curl -i -X POST https://restful-booker.herokuapp.com/booking \
     -H "Content-Type: application/json" -H "Accept: application/json" \
     -d '{"lastname":"QA","totalprice":150,"depositpaid":true,
          "bookingdates":{"checkin":"2027-01-10","checkout":"2027-01-15"},
          "additionalneeds":"Breakfast"}'
   ```
2. Look at the status code and body.

## Expected result

`HTTP/1.1 400 Bad Request` with a JSON message such as `{"error":"firstname is required"}`.

## Actual result

```
HTTP/1.1 500 Internal Server Error
Content-Type: text/plain; charset=utf-8

Internal Server Error
```

## Impact

- The client cannot tell what was wrong with its request.
- A `500` means unhandled input reaches the server logic. This is a robustness problem and usually also fills error logs and triggers alerts for a client mistake.
- Returning `text/plain` from a JSON API breaks clients that always parse JSON.

## Evidence

- Raw request and response: [`../evidence/D-02-booking-response.txt`](../evidence/D-02-booking-response.txt)
- How to see it in DevTools: **Network** tab → select the `booking` request → **Headers**: `Status Code: 500`, **Response**: `Internal Server Error`.

## Suggested fix

Validate the request body before processing it. Return `400` with a JSON body that names the missing or invalid fields. Add the same check for the other required fields (`lastname`, `totalprice`, `depositpaid`, `bookingdates`).
