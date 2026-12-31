# QuishGuard Intercept

**AI-Assisted Zero-Exposure QR Security and Multi-Layered Web Threat Intelligence System**

## 1. Project overview

QuishGuard Intercept is a project intended to inspect QR-code destinations and URLs before users visit them. Its planned security workflow includes QR content extraction, URL inspection, redirect analysis and risk assessment.

**Current repository status (based on the supplied ZIP):** the backend is currently a basic Flask application. It exposes only a home/status route (`GET /`). QR scanning, URL analysis, threat detection, machine-learning analysis, database operations, authentication and scan-history APIs are not implemented in the supplied source. The frontend HTML describes an initial demonstration and explicitly says that actual security analysis is not yet connected to Flask.

This distinction is important: planned features below are project goals, not completed backend capabilities.

## 2. Current implementation

### Backend
- Python with Flask 3.1.3.
- Application factory function: `create_app()` in `backend/app.py`.
- Configuration loaded from `backend/config.py`.
- Environment variables loaded with `python-dotenv`.
- Existing route: `GET /`, which returns the plain-text message `QuishGuard Intercept Backend is Running!`.
- `backend/routes/` and `backend/modules/` currently contain only empty package initialisation files.

### Frontend
- `frontend/html/index.html` contains the landing page and a visual quick-scan section.
- The page describes QR image upload and URL submission controls, but the supplied ZIP does not contain the referenced `css/style.css` or `js/script.js`.
- The HTML states that the current scan experience is an initial frontend demonstration and is not connected to the Flask backend.

### Configuration
The `.env.example` file lists:
- `FLASK_DEBUG`
- `SECRET_KEY`
- `VIRUSTOTAL_API_KEY`

The VirusTotal key is configured as an environment setting only; no VirusTotal integration is implemented in the supplied backend.

## 3. Project structure

```text
QuishGuard-Intercept/
├── .env.example
├── .gitignore
├── requirements.txt
├── backend/
│   ├── README.md
│   ├── app.py
│   ├── config.py
│   ├── modules/
│   │   └── __init__.py
│   └── routes/
│       └── __init__.py
├── database/
├── datasets/
├── docs/
├── frontend/
│   └── html/
│       └── index.html
├── models/
├── postman/
└── uploads/
```

Several folders currently contain only `.gitkeep` placeholders.

## 4. Technology stack

| Technology | Current role |
|---|---|
| Python | Backend programming language |
| Flask 3.1.3 | Web application framework |
| python-dotenv | Loads environment variables from `.env` |
| Requests 2.34.2 | Installed HTTP client dependency; not currently used by the supplied backend |
| HTML | Frontend landing page |
| VirusTotal | API key setting prepared in configuration; integration not implemented |

The dependency list is in `requirements.txt`. The supplied file appears to be UTF-16 encoded; if pip reports an invalid requirement or encoding error, convert it to UTF-8 plain text before installing.

## 5. Setup instructions

### Prerequisites
- Python installed.
- Git (optional if the repository ZIP has already been downloaded).
- Terminal / PowerShell.

### Clone the repository

```bash
git clone https://github.com/shahmahi0717/QuishGuard-Intercept.git
cd QuishGuard-Intercept
```

### Create and activate a virtual environment

Windows PowerShell:

```powershell
python -m venv venv
.\venv\Scripts\Activate.ps1
```

Windows Command Prompt:

```cmd
python -m venv venv
venv\Scripts\activate
```

Linux/macOS:

```bash
python3 -m venv venv
source venv/bin/activate
```

### Install dependencies

```bash
python -m pip install -r requirements.txt
```

If the supplied `requirements.txt` encoding causes pip errors, save its listed requirements as UTF-8 text and retry.

### Configure environment

Copy `.env.example` to `.env` and set a unique local `SECRET_KEY`. Keep `.env` private and never commit real API keys.

### Start the backend

From the project root:

```bash
python backend/app.py
```

The Flask development server uses port 5000 by default. With the default configuration, the debug flag is false unless `FLASK_DEBUG` is set to a truthy value.

Open:

```text
http://127.0.0.1:5000/
```

Expected response:

```text
QuishGuard Intercept Backend is Running!
```

## 6. Current API

| Method | Endpoint | Description | Implemented |
|---|---|---|---|
| GET | `/` | Backend status text | Yes |

There are currently no implemented endpoints for URL scanning, QR upload, scan history, authentication or admin operations.

See [`docs/API_ENDPOINT_SPECIFICATION.md`](docs/API_ENDPOINT_SPECIFICATION.md) for the exact current contract and future endpoint planning notes.

## 7. Planned project capabilities

The frontend and project concept describe the following intended capabilities. They should be marked complete only after implementation and testing:
- QR image processing and destination extraction.
- URL submission and normalization.
- Redirect inspection (the landing page mentions up to five redirect levels).
- SQL injection (SQLi) and cross-site scripting (XSS) pattern checks.
- Machine-learning and anomaly detection.
- Domain and page-content analysis.
- Risk classification: Allow, Warn, Quarantine and Block.
- Security explanations and scan results.

## 8. Testing

Import `postman/QuishGuard_API_Collection.json` into Postman and select the included local environment. The Postman collection contains three requests:

- `GET /` – Tests whether the backend is running.
- `GET /not-a-route` – Tests how the backend handles an unknown route.
- `POST /` – Tests whether the backend rejects an unsupported HTTP method.

Only `GET /` is an implemented application endpoint. The other two requests test expected HTTP error handling.

Use [`docs/API_TESTING_CHECKLIST.md`](docs/API_TESTING_CHECKLIST.md) to record actual test results. Future scan tests are listed as pending until those endpoints exist.

## 9. Security notes for future implementation

When URL fetching and QR upload are implemented:
- Validate URL schemes and reject unsupported schemes.
- Prevent SSRF by blocking loopback, private, link-local and cloud metadata addresses.
- Revalidate every redirect destination.
- Set network timeouts, response-size limits and redirect limits.
- Validate uploaded image contents and file size; generate server-side filenames.
- Do not automatically open scanned destinations.
- Do not expose stack traces, secrets or local filesystem paths.
- Apply authentication, authorisation and rate limits where required.
- Keep API keys in environment variables.

## 10. Repository

[GitHub – QuishGuard-Intercept](https://github.com/shahmahi0717/QuishGuard-Intercept)
