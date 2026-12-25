# Hentory

A multi-organisation management platform that covers three types of organisation: **estates**, **schools** and **events**.

Flutter client for Hentory, backed by a Node.js / PostgreSQL REST API.

## Features

- Three organisation types in one platform: estate management, school management and event management
- Role-scoped access across 9 permission levels
- QR check-in with HMAC-signed, single-use codes and atomic check-ins, so one code can never admit two people
- Attendance logs by date, with date-filtered dashboards
- Period logs, events and analytics views
- Super admin tools
- Profile and notification screens
- Auth layer with refresh-token reuse detection

## Structure

```
lib/
  core/        API client, token store, models, services, config
  features/    screens and widgets by feature
test/          12 test files: auth flows, API client, school, estate, events, analytics
```

The API base URL is configured in `lib/core/config/api_config.dart`.

## Backend

Express + TypeScript REST API on PostgreSQL (Prisma), with a Vitest suite covering auth, accounts, estate, school and event flows, plus rate limiting and security hardening.

- Source: https://github.com/hayatullahi67/passpoint-backend
- Live API: https://passport-backend.vercel.app

## Run

```bash
flutter pub get
flutter test
flutter run
```
