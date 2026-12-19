# PharmaFinder – Customer App

A Flutter-based medicine discovery and pharmacy reservation application designed to help customers search for medicines, explore pharmacies, check medicine availability, and manage reservations through a unified mobile experience.

## Overview

PharmaFinder aims to simplify the process of finding medicines and connecting customers with nearby pharmacies.

The Customer App provides an intuitive interface for medicine discovery, pharmacy browsing, availability exploration, customer authentication, and reservation management.

The application is built using Flutter and follows Clean Architecture principles with a feature-first project structure.

## Features

### Authentication & Customer Profile
- Customer registration and sign-in.
- Password reset flow.
- Session management.
- Customer profile.
- Guest browsing with protected customer operations.

### Medicine Discovery
- Browse the medicine catalog.
- Search medicines.
- View medicine details.
- Navigate from medicine details to pharmacy availability.

### Pharmacy Discovery
- Browse available pharmacies.
- Explore pharmacy details and branches.
- View branch information.
- Explore medicine availability at pharmacy branches.

### Reservations
- Create medicine reservations.
- View reservation details.
- Access reservation history.
- Cancel eligible reservations.
- Session-based reservation ownership and authorization.

### AI Health Assistant
Planned integration of a Gemini-powered conversational assistant to support:
- General health information.
- Symptom-related educational conversations.
- Medicine discovery assistance.
- Pharmacy and availability discovery.
- Reservation assistance through controlled application tools.

The AI assistant is subject to medical safety limitations and is not intended to replace professional medical diagnosis or treatment.

## Technology Stack

| Technology | Purpose |
|---|---|
| Flutter & Dart | Cross-platform application development |
| flutter_bloc / Cubit | State management |
| GetIt | Dependency injection |
| GoRouter | Application navigation |
| Clean Architecture | Separation of concerns |
| Material 3 | UI design system |
| Git & GitHub | Version control and collaboration |

## Architecture

The project follows a feature-first Clean Architecture approach.

Each feature is organized into three primary layers:

- **Presentation:** Pages, widgets, Cubits, and UI state.
- **Domain:** Business entities, repository contracts, and use cases.
- **Data:** Data sources, models, and repository implementations.

### Project Structure

```text
lib/
├── core/
│   ├── di/
│   ├── error/
│   └── routing/
│
├── features/
│   ├── auth/
│   ├── medicine_search/
│   ├── pharmacies/
│   ├── reservations/
│   └── ai_assistant/
│
├── shared/
│   ├── models/
│   └── widgets/
│
└── main.dart

test/
├── features/
├── integration/
└── fixtures/
```

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio or Visual Studio Code
- Android Emulator or a physical Android device

### Installation

Clone the repository:

```bash
git clone <REPOSITORY_URL>
```

Navigate to the project directory:

```bash
cd pharma_finder
```

Install dependencies:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

## Demo Account

The current mock authentication environment includes a demo customer account:

| Field | Value |
|---|---|
| Email | existing@example.com |
| Password | correct-password |

These credentials are intended for local demonstration only.

## Data & Backend Integration

The current customer application uses deterministic mock data sources for local development and feature testing.

Backend integration is intended to connect the customer application with the shared Team 1 services and APIs.

The integration phase will cover:
- Authentication and customer identity.
- Medicine catalog.
- Pharmacy and branch information.
- Medicine availability.
- Reservation operations.

Mock implementations are not intended for production use.

## Testing & Code Quality

Run static analysis:

```bash
flutter analyze
```

Run the complete test suite:

```bash
flutter test
```

The project includes unit, widget, and integration tests for its customer features and application workflows.

## Project Status

The Customer App has completed its main feature development and global application integration.

Current development focus:
- Final integration validation.
- Backend API integration with Team 1.
- Gemini-powered AI assistant integration.
- End-to-end customer journey testing.

## Team Development

This application is part of the PharmaFinder collaborative project.

The Customer App is maintained by Team 2 and is designed to integrate with the shared backend and services developed by Team 1.

## Disclaimer

PharmaFinder is an academic software project. Medicine availability and reservation functionality currently rely on mock data until backend integration is completed.
