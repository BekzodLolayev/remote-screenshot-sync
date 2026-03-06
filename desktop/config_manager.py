"""
Configuration Manager for Remote Screenshot Sync.
Handles loading, saving, and updating the config.json file.
"""

import json
import logging
from pathlib import Path
from typing import Any, Dict

from pydantic import BaseModel, Field

logger = logging.getLogger("ScreenshotSync.Config")


class AppConfig(BaseModel):
    """Application configuration model."""

    screenshot_interval: int = Field(
        default=600,
        ge=5,
        le=86400,
        description="Screenshot capture interval in seconds (default: 600 = 10 minutes)",
    )
    server_port: int = Field(
        default=8765,
        ge=1024,
        le=65535,
        description="Server port number",
    )
    image_quality: int = Field(
        default=85,
        ge=1,
        le=100,
        description="JPEG/PNG image quality (1-100)",
    )
    max_screenshots: int = Field(
        default=50,
        ge=1,
        le=1000,
        description="Maximum number of screenshots to keep",
    )
    auto_start: bool = Field(
        default=False,
        description="Whether to start on system boot",
    )


class ConfigManager:
    """Manages application configuration with file persistence."""

    def __init__(self, config_path: Path):
        self.config_path = config_path
        self.config = self._load_config()

    def _load_config(self) -> AppConfig:
        """Load configuration from file, or create default if not exists."""
        if self.config_path.exists():
            try:
                with open(self.config_path, "r", encoding="utf-8") as f:
                    data = json.load(f)
                config = AppConfig(**data)
                logger.info(f"Configuration loaded from {self.config_path}")
                return config
            except (json.JSONDecodeError, ValueError) as e:
                logger.warning(f"Invalid config file, using defaults: {e}")
                return AppConfig()
        else:
            logger.info("No config file found, creating default")
            config = AppConfig()
            self._save_config(config)
            return config

    def _save_config(self, config: AppConfig) -> None:
        """Save configuration to file."""
        try:
            self.config_path.parent.mkdir(parents=True, exist_ok=True)
            with open(self.config_path, "w", encoding="utf-8") as f:
                json.dump(config.model_dump(), f, indent=2)
            logger.info(f"Configuration saved to {self.config_path}")
        except OSError as e:
            logger.error(f"Failed to save configuration: {e}")

    def update(self, updates: Dict[str, Any]) -> AppConfig:
        """Update configuration with new values and save."""
        current = self.config.model_dump()
        current.update(updates)
        self.config = AppConfig(**current)
        self._save_config(self.config)
        return self.config

    def reset(self) -> AppConfig:
        """Reset configuration to defaults."""
        self.config = AppConfig()
        self._save_config(self.config)
        return self.config
