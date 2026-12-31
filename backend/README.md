
# QuishGuard Intercept - Backend

## Overview
The backend of QuishGuard Intercept is developed using Python and Flask. It provides the basic application structure and configuration for future security analysis modules.

## Technology Stack
- Python
- Flask
- python-dotenv
- Requests

## Folder Structure

backend/
├── app.py
├── config.py
├── routes/
│   └── __init__.py
└── modules/
    └── __init__.py

## Setup Instructions

1. Open the project root directory.
2. Activate the virtual environment:

   Windows PowerShell:
   .\venv\Scripts\Activate.ps1

3. Install dependencies:

   python -m pip install -r requirements.txt

4. Create a local .env file using .env.example as reference.

5. Start the Flask application:

   python .\backend\app.py

6. Open the following address in your browser:

   http://127.0.0.1:5000/

## Current Status

Basic Flask application setup completed. QR scanning, URL security analysis, machine learning and API integration will be developed in subsequent phases.
