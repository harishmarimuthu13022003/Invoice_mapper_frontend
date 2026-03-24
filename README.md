# Invoice Mapper - Frontend

A Flutter-based web and mobile application for processing invoices using AI-powered service code mapping.

## Overview

The frontend is built with Flutter and provides a responsive dashboard interface for different user roles:
- **Supplier**: Upload invoices and track status
- **Finance**: Approve/reject invoices
- **Administrator**: Manage service codes and sync AI vector store
- **Technical Monitor**: Monitor system logs and accuracy metrics

## Features

- Multi-role authentication system
- PDF invoice upload and processing
- AI-powered service code suggestions using RAG (Retrieval Augmented Generation)
- Real-time invoice tracking
- Live system monitoring with auto-refresh
- Responsive design (desktop and mobile)

## Project Structure

```
frontend/
├── lib/
│   ├── main.dart              # App entry point
│   ├── models/                # Data models
│   ├── screens/               # Dashboard screens
│   │   ├── admin_dashboard.dart
│   │   ├── finance_dashboard.dart
│   │   ├── monitor_dashboard.dart
│   │   └── supplier_dashboard.dart
│   ├── services/              # API services
│   │   └── api_service.dart
│   └── theme/                 # App theming
│       └── app_theme.dart
├── android/                   # Android build files
├── ios/                       # iOS build files
├── linux/                     # Linux build files
├── macos/                     # macOS build files
└── pubspec.yaml              # Flutter dependencies
```

## Getting Started

### Prerequisites

- Flutter SDK 3.x
- Dart SDK 3.x

### Installation

1. Clone the repository
2. Navigate to the frontend directory:
   ```bash
   cd frontend
   ```

3. Install dependencies:
   ```bash
   flutter pub get
   ```

4. Run the development server:
   ```bash
   flutter run
   ```

### Building for Web

```bash
flutter build web
```

### Building for Android

```bash
flutter build apk
```

### Building for iOS

```bash
flutter build ios
```

## API Configuration

The frontend connects to the backend API at `http://localhost:8001` by default. You can modify the base URL in:

[`lib/services/api_service.dart`](frontend/lib/services/api_service.dart:7)

```dart
final String baseUrl = 'http://localhost:8001';
```

## User Roles

| Role | Description |
|------|-------------|
| Supplier | Upload invoices, view own invoices |
| Finance | Approve/reject invoices |
| Administrator | Manage service codes, sync AI |
| Technical Monitor | View system logs and metrics |

## Screenshots

The app includes four main dashboards:
- **Supplier Dashboard**: Invoice upload and tracking
- **Finance Dashboard**: Invoice approval workflow
- **Admin Dashboard**: Service code management and invoice details
- **Monitor Dashboard**: Live system monitoring

## Technology Stack

- **Framework**: Flutter 3.x
- **State Management**: StatefulWidget
- **HTTP Client**: http package
- **UI**: Material Design 3

## License

MIT License
