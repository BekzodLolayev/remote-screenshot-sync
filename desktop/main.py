"""
Remote Screenshot Sync - Desktop Application
Captures screenshots and serves them over a local network via FastAPI.
"""

import asyncio
import json
import logging
import os
import platform
import socket
import sys
import threading
import time
from datetime import datetime
from pathlib import Path
from typing import Optional

import uvicorn
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse
from pydantic import BaseModel

from screenshot_manager import ScreenshotManager
from config_manager import ConfigManager, AppConfig

# Setup logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s",
    handlers=[
        logging.StreamHandler(sys.stdout),
        logging.FileHandler("screenshot_sync.log", encoding="utf-8"),
    ],
)
logger = logging.getLogger("ScreenshotSync")

# Determine base directory (for PyInstaller compatibility)
if getattr(sys, "frozen", False):
    BASE_DIR = Path(sys.executable).parent
else:
    BASE_DIR = Path(__file__).parent

# Initialize managers
config_manager = ConfigManager(BASE_DIR / "config.json")
screenshot_manager = ScreenshotManager(
    output_dir=BASE_DIR / "screenshots",
    quality=config_manager.config.image_quality,
    max_screenshots=config_manager.config.max_screenshots,
)

# Create FastAPI app
app = FastAPI(
    title="Remote Screenshot Sync",
    description="Local network screenshot sharing server",
    version="1.0.0",
)

# Enable CORS for mobile app access
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


class ConfigUpdate(BaseModel):
    screenshot_interval: Optional[int] = None
    image_quality: Optional[int] = None
    max_screenshots: Optional[int] = None


def get_local_ip() -> str:
    """Get the local IP address of this machine."""
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:
        return "127.0.0.1"


@app.get("/")
async def root():
    """Root endpoint with server info."""
    return {
        "service": "Remote Screenshot Sync",
        "version": "1.0.0",
        "status": "running",
        "ip": get_local_ip(),
        "port": config_manager.config.server_port,
    }


@app.get("/status")
async def status():
    """Get server status and device information."""
    screenshots = screenshot_manager.list_screenshots()
    return {
        "status": "running",
        "hostname": platform.node(),
        "platform": platform.system(),
        "ip_address": get_local_ip(),
        "port": config_manager.config.server_port,
        "screenshot_interval": config_manager.config.screenshot_interval,
        "total_screenshots": len(screenshots),
        "latest_screenshot": screenshots[0] if screenshots else None,
        "uptime_seconds": int(time.time() - app.state.start_time)
        if hasattr(app.state, "start_time")
        else 0,
    }


@app.get("/latest-screenshot")
async def latest_screenshot():
    """Get the most recent screenshot."""
    latest = screenshot_manager.get_latest_screenshot()
    if latest is None:
        raise HTTPException(status_code=404, detail="No screenshots available")
    return FileResponse(
        latest,
        media_type="image/png",
        headers={"Cache-Control": "no-cache, no-store, must-revalidate"},
    )


@app.get("/screenshots")
async def list_screenshots():
    """List all available screenshots."""
    screenshots = screenshot_manager.list_screenshots()
    return {
        "count": len(screenshots),
        "screenshots": screenshots,
    }


@app.get("/screenshots/{filename}")
async def get_screenshot(filename: str):
    """Get a specific screenshot by filename."""
    filepath = screenshot_manager.get_screenshot_by_name(filename)
    if filepath is None:
        raise HTTPException(status_code=404, detail="Screenshot not found")
    return FileResponse(
        filepath,
        media_type="image/png",
        headers={"Cache-Control": "no-cache, no-store, must-revalidate"},
    )


@app.get("/config")
async def get_config():
    """Get current configuration."""
    return config_manager.config.model_dump()


@app.post("/config")
async def update_config(config_update: ConfigUpdate):
    """Update configuration."""
    updates = config_update.model_dump(exclude_none=True)
    if not updates:
        raise HTTPException(status_code=400, detail="No configuration values provided")

    config_manager.update(updates)

    # Apply changes to screenshot manager
    if "image_quality" in updates:
        screenshot_manager.quality = updates["image_quality"]
    if "max_screenshots" in updates:
        screenshot_manager.max_screenshots = updates["max_screenshots"]

    logger.info(f"Configuration updated: {updates}")
    return {"message": "Configuration updated", "config": config_manager.config.model_dump()}


@app.get("/take-screenshot")
async def take_screenshot_now():
    """Manually trigger a screenshot capture."""
    filepath = screenshot_manager.capture()
    if filepath is None:
        raise HTTPException(status_code=500, detail="Failed to capture screenshot")
    return {
        "message": "Screenshot captured",
        "filename": filepath.name,
        "timestamp": datetime.now().isoformat(),
    }


@app.get("/discover")
async def discover():
    """Discovery endpoint for mobile app to find this server."""
    return {
        "service": "remote-screenshot-sync",
        "version": "1.0.0",
        "hostname": platform.node(),
        "ip": get_local_ip(),
        "port": config_manager.config.server_port,
    }


def screenshot_loop(interval_getter, manager: ScreenshotManager):
    """Background thread that captures screenshots at regular intervals."""
    logger.info("Screenshot capture loop started")
    while True:
        try:
            interval = interval_getter()
            logger.info(f"Capturing screenshot (interval: {interval}s)")
            manager.capture()
            time.sleep(interval)
        except Exception as e:
            logger.error(f"Error in screenshot loop: {e}")
            time.sleep(10)


@app.on_event("startup")
async def startup_event():
    """Start the screenshot capture loop on server startup."""
    app.state.start_time = time.time()
    logger.info(f"Server starting on {get_local_ip()}:{config_manager.config.server_port}")

    # Take an initial screenshot
    screenshot_manager.capture()

    # Start background screenshot loop
    thread = threading.Thread(
        target=screenshot_loop,
        args=(lambda: config_manager.config.screenshot_interval, screenshot_manager),
        daemon=True,
    )
    thread.start()
    logger.info("Background screenshot capture started")


def main():
    """Main entry point."""
    config = config_manager.config
    local_ip = get_local_ip()

    print("=" * 50)
    print("  Remote Screenshot Sync - Desktop Server")
    print("=" * 50)
    print(f"  Local IP: {local_ip}")
    print(f"  Port: {config.server_port}")
    print(f"  Screenshot Interval: {config.screenshot_interval}s")
    print(f"  URL: http://{local_ip}:{config.server_port}")
    print("=" * 50)
    print()
    print("  Enter this address in the mobile app to connect.")
    print("  Press Ctrl+C to stop the server.")
    print()

    uvicorn.run(
        app,
        host="0.0.0.0",
        port=config.server_port,
        log_level="info",
    )


if __name__ == "__main__":
    main()
