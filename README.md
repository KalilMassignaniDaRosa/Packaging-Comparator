# Packaging Comparator

Packaging Comparator is an AI-powered Flutter application designed to analyze and compare packaging images.

This project was realized at **Polo Inovale**.

## Features

- Capture images using the device camera.
- Compare images using Generative AI.
- Local history and storage of comparisons.

## Getting Started

Follow these instructions to set up and run the project locally.

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (>=3.0.0 <4.0.0)
- Dart SDK
- Android Studio / Xcode (for device emulation/compilation)

### Environment Setup

The application uses Google Generative AI for image comparison, which requires an API key. 

1. Create a file named `.env` in the root directory of the project.
2. Add your API key to the `.env` file as follows:

```env
GEMINI_API_KEY=your_api_key_here
```

### Installation and Running

1. Install the Flutter dependencies:
   ```bash
   flutter pub get
   ```

2. Run the application on your connected device or emulator:
   ```bash
   flutter run
   ```

3. To build a release APK for Android:
   ```bash
   flutter build apk --release
   ```

## Credits

- **Developer**: [Kalil Massignani Da Rosa](https://github.com/KalilMassignaniDaRosa)
- **Tester**: [millerinds](https://github.com/millerinds)