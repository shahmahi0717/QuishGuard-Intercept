# QuishGuard Intercept — API Testing Checklist

**Scope:** This checklist reflects the current source code in the supplied repository ZIP. Only `GET /` is currently implemented. Future QR and URL analysis tests are marked pending.

## 1. Environment and startup

- [x] Python virtual environment created and activated.
- [x] Dependencies installed successfully.
- [ ] `.env` created from `.env.example` where required.
- [x] Flask starts using `python backend/app.py`.
- [x] Server is reachable at `http://127.0.0.1:5000/`.
- [x] No unexpected traceback appears in the terminal.

## 2. Implemented endpoint tests

| Test ID | Test case | Request | Expected result | Status |
|---|---|---|---|---|
| API-01 | Backend is running | `GET /` | `200 OK` | Passed |
| API-02 | Exact response text | `GET /` | `QuishGuard Intercept Backend is Running!` | Passed |
| API-03 | Unknown route | `GET /not-a-route` | `404 Not Found` | Passed |
| API-04 | Unsupported method | `POST /` | `405 Method Not Allowed` | Passed |
| API-05 | Server stopped | `GET /` | Client connection failure | Not run |
| API-06 | Wrong port | `GET` using incorrect port | Client connection failure | Not run |

## 3. Postman checks

## 3. Postman checks

- [x] Collection imports without errors.
- [x] `QuishGuard Local` environment is selected.
- [x] `base_url` is `http://127.0.0.1:5000`.
- [x] `GET {{base_url}}/` returns `200`.
- [x] Response body matches the exact expected plain-text string.
- [x] `GET {{base_url}}/not-a-route` returns `404`.
- [x] `POST {{base_url}}/` returns `405`.

## 4. Planned functionality — pending implementation

These checks cannot pass until the corresponding API endpoints and modules exist.

### URL analysis
- [ ] Submit a valid URL.
- [ ] Reject a missing URL.
- [ ] Reject malformed URLs.
- [ ] Reject unsupported schemes.
- [ ] Handle long URLs and unusual ports.
- [ ] Return a documented risk result and explanation.
- [ ] Handle unreachable destinations and timeouts.

### QR image processing
- [ ] Upload a valid PNG QR image.
- [ ] Upload a valid JPG/JPEG QR image.
- [ ] Reject missing or empty file.
- [ ] Reject unsupported file types.
- [ ] Reject oversized/corrupt images.
- [ ] Handle images with no QR code.
- [ ] Extract QR content without automatically opening the destination.

### Threat and network safety
- [ ] Block loopback/private/link-local targets if the server fetches URLs.
- [ ] Re-check redirect targets to prevent SSRF.
- [ ] Apply request timeouts and response-size limits.
- [ ] Restrict redirect count.
- [ ] Avoid exposing stack traces, secrets or local paths.
- [ ] Add rate limiting and access controls if needed.

### History/database (pending)
- [ ] Save successful scan records.
- [ ] Handle database failures safely.
- [ ] Verify record access control.
- [ ] Return 404 for unknown scan identifiers.

## 5. Test execution record

| Date | Tester | Environment | Passed | Failed | Notes |
|---|---|---|---:|---:|---|
|31-12-2026|Heer| Local | 4 | 0 | Tested GET home, response text, unknown route and unsupported method. |

**Important:** Do not mark a test as passed without executing it and recording the observed result.
