# QuishGuard Intercept — API Endpoint Specification

**Document status:** Source-verified for the supplied repository ZIP. Future endpoints are not included as implemented APIs.

## 1. API overview

The supplied Flask backend currently exposes exactly one route.

| Property | Value |
|---|---|
| Local base URL | `http://127.0.0.1:5000` |
| Implemented route | `GET /` |
| Request body | None |
| Authentication | None in the current route |
| Response content | Plain text |
| Database access | None in the current route |

## 2. Implemented endpoint: backend status

### `GET /`

**Purpose:** Confirms that the Flask backend is running.

**Request**
- Method: `GET`
- URL: `http://127.0.0.1:5000/`
- Headers: no special headers required.
- Body: none.

**Success response**
- Status: `200 OK`
- Body (plain text):

```text
QuishGuard Intercept Backend is Running!
```

**Errors**
- `404 Not Found`: path does not match a registered route.
- `405 Method Not Allowed`: HTTP method is not supported for the requested route.
- Connection error: Flask server is not running or the host/port is incorrect.

## 3. Routes not yet implemented

The following are project capabilities or possible future APIs, not routes in the supplied source:

| Possible future method/path | Intended purpose | Current status |
|---|---|---|
| `POST /api/scan/url` | Analyse a submitted URL | Not implemented |
| `POST /api/scan/qr` | Upload and decode a QR image | Not implemented |
| `GET /api/history` | List scan history | Not implemented |
| `GET /api/history/<scan_id>` | Read one scan record | Not implemented |
| `POST /api/auth/login` | User login | Not implemented |
| `POST /api/auth/register` | User registration | Not implemented |

Do not send requests to these paths expecting successful responses until the backend implements them.

## 4. Backend configuration

The current `backend/config.py` reads the following environment variables:

| Variable | Purpose |
|---|---|
| `SECRET_KEY` | Flask secret key configuration |
| `FLASK_DEBUG` | Enables/disables Flask debug mode |
| `VIRUSTOTAL_API_KEY` | Reserved configuration for a future VirusTotal integration |

The presence of `VIRUSTOTAL_API_KEY` in configuration does not mean an API integration exists.

## 5. Implementation references

- `backend/app.py`: creates the Flask app and registers `GET /`.
- `backend/config.py`: loads environment configuration.
- `backend/routes/__init__.py`: currently empty.
- `backend/modules/__init__.py`: currently empty.

When new routes are added, update this specification with their exact methods, paths, request formats, validation rules, response schemas and error codes.
