# KadaiKural – Your Shop, Managed by Your Voice

**KadaiKural** is a voice-first shop management application designed to help small Indian shop owners manage everyday business activities through simple voice commands.

Meet **NIRA**, your voice assistant, helping shop owners interact with inventory, record sales, update stock, and view daily sales information.

> Your shop, managed by your voice.

## The Problem

Many small shop owners still manage inventory and sales manually. This can make everyday operations time-consuming and lead to stock management errors.

KadaiKural aims to make these activities simpler through a voice-first mobile experience.

## Our Solution

KadaiKural combines a Flutter mobile application with a FastAPI backend and PostgreSQL database.

Shop owners can use voice commands to initiate common shop-management tasks, review the details, and confirm transactions.

## Key Features

- **NIRA Voice Assistant:** Voice-based interaction for supported shop-management commands.
- **Inventory Management:** Create, update, and manage product information.
- **Stock Management:** Update product quantities and monitor low-stock items.
- **Voice-First Sales:** Initiate sales using voice commands and confirm transactions.
- **Automatic Stock Reduction:** Stock quantities are reduced when a sale is successfully recorded.
- **Sales History:** View recorded sales and their associated items.
- **Today's Sales Report:** View daily sales totals and transaction counts.
- **Tamil and English Support:** Designed around language options for Indian shop owners.

## Core User Journey

1. The shop owner gives NIRA a supported voice command, such as "Hey Nira, sell 2 Orange Juice."
2. NIRA captures and recognises the spoken command.
3. The owner reviews and confirms the sale.
4. The Flutter app sends the transaction to the FastAPI backend.
5. The backend records the sale and updates inventory in PostgreSQL.
6. The owner can view the updated stock and today's sales report.

## Technology Stack

| Component | Technology |
|---|---|
| Mobile Application | Flutter / Dart |
| Backend API | Python / FastAPI |
| Database | PostgreSQL |
| Database Hosting | Supabase |
| Database Driver | psycopg2 |
| Backend Deployment | Docker / Docker Compose |
| Voice Recognition | Speech-to-Text |
| Voice Output | Flutter TTS |

## System Architecture

```text
       SHOP OWNER
            |
            v
     FLUTTER MOBILE APP
            |
            v
       NIRA ASSISTANT
            |
            v
       FASTAPI BACKEND
            |
            v
       POSTGRESQL DB
            |
      +-----+------+
      |            |
   PRODUCTS      SALES
      |            |
      +-----+------+
            |
            v
      DAILY REPORTS
            |
            v
      FLUTTER APP
```

## Backend API

The backend exposes the following endpoints:

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/` | API welcome message |
| GET | `/health` | Database health check |
| GET | `/api/products` | Retrieve products |
| POST | `/api/products` | Create a product |
| PUT | `/api/products/{product_id}` | Update a product |
| PATCH | `/api/products/{product_id}/stock` | Update stock |
| POST | `/api/sales` | Record a sale |
| GET | `/api/sales` | Retrieve sales history |
| GET | `/api/reports/today` | Retrieve today's sales report |

## Project Structure

```text
kadaikural/
│
├── android/
├── ios/
├── lib/
│   ├── main.dart
│   └── services/
│       ├── api_service.dart
│       └── voice_service.dart
│
├── backend/
│   ├── app/
│   │   └── main.py
│   ├── routes/
│   ├── requirements.txt
│   ├── Dockerfile
│   └── .env.example
│
├── test/
├── docker-compose.yml
├── pubspec.yaml
└── README.md
```

## Getting Started

### Prerequisites

- Flutter SDK
- Python 3
- Docker Desktop
- A PostgreSQL database
- Android device or emulator

### 1. Clone the repository

```bash
git clone YOUR_GITHUB_REPOSITORY_URL
cd kadaikural
```

### 2. Configure the backend

Create your local environment file:

```powershell
Copy-Item backend/.env.example backend/.env
```

Open `backend/.env` and configure your own PostgreSQL connection details:

```env
DATABASE_URL=YOUR_POSTGRESQL_CONNECTION_STRING
SHOP_ID=YOUR_SHOP_ID
```

Never commit your actual `.env` file or database credentials.

### 3. Start the backend using Docker

```bash
docker compose up --build -d
```

The API will be available at:

```text
http://localhost:8000
```

Interactive API documentation:

```text
http://localhost:8000/docs
```

Check the backend:

```text
http://localhost:8000/health
```

### 4. Configure and run the Flutter application

Install Flutter dependencies:

```bash
flutter pub get
```

Configure the API base URL in `lib/services/api_service.dart` to point to the backend address reachable from your Android device or emulator.

Run the application:

```bash
flutter run
```

## Current Prototype Status

The current prototype has been tested for the following core capabilities:

- NIRA voice recognition
- Sale recording
- Automatic stock reduction
- Today's sales reporting

The application is a working prototype. Voice recognition and supported command patterns may depend on device, language, and network conditions.

## Future Roadmap

- More natural conversational interaction with NIRA.
- Improved support for regional Indian languages and accents.
- Proactive inventory and business insights.
- Improved low-stock alerts.
- Broader deployment and onboarding for small businesses.
- Enhanced multi-shop account management and security.

## Impact

KadaiKural aims to make digital shop management more accessible to small business owners by reducing dependence on manual data entry and making everyday operations easier through voice interaction.

## Demo Video

**YouTube Demo:** [Add the public or unlisted demo URL here]

## Hackathon

**Scaler × Wispr Flow – Build for Bharat**

**Theme:** Livelihoods and Small Business

**Project:** KadaiKural

---

Built with the goal of making technology accessible to every small shop owner.

**KadaiKural – The Voice of Every Shop.**