# Remote Screenshot Sync System

A cross-platform system that captures screenshots from a Windows PC and sends them to an Android/iOS device over a local network (Wi-Fi).

## Architecture

- **Desktop Client (Sender)**: Python background service with FastAPI server
- **Mobile Client (Receiver)**: Flutter app that fetches and displays screenshots

## Desktop Application (`desktop/`)

### Features
- Full-screen screenshot capture at configurable intervals
- FastAPI-based local web server exposing screenshot endpoints
- Configurable via `config.json`
- Packaged as standalone `.exe` using PyInstaller

### Endpoints
- `GET /latest-screenshot` - Returns the most recent screenshot
- `GET /screenshots` - Lists all available screenshots
- `GET /screenshots/{filename}` - Returns a specific screenshot
- `GET /config` - Returns current configuration
- `POST /config` - Updates configuration
- `GET /status` - Server status and device info

### Setup
```bash
cd desktop
pip install -r requirements.txt
python main.py
```

### Build .exe
```bash
cd desktop
pip install pyinstaller
pyinstaller screenshot_sync.spec
```

## Mobile Application (`mobile/`)

### Features
- Connect to PC via local IP address
- Auto-discovery of desktop server on local network
- Manual IP address input
- Image viewer with pinch-to-zoom
- Configurable fetch interval
- Background fetch support
- Settings page for IP address and interval configuration

### Setup
```bash
cd mobile/screenshot_sync_mobile
flutter pub get
flutter run
```

## Communication

Both devices communicate over the same Wi-Fi network using HTTP. No cloud server is required.

The desktop app hosts a FastAPI server (default port: 8765) that the mobile app connects to.

## Configuration

### Desktop (`desktop/config.json`)
```json
{
  "screenshot_interval": 600,
  "server_port": 8765,
  "image_quality": 85,
  "max_screenshots": 50,
  "auto_start": false
}
```
