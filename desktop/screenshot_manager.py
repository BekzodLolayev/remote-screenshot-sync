"""
Screenshot Manager for Remote Screenshot Sync.
Handles screenshot capture, storage, and cleanup.
"""

import logging
import platform
from datetime import datetime
from pathlib import Path
from typing import List, Optional

logger = logging.getLogger("ScreenshotSync.Screenshot")


class ScreenshotManager:
    """Manages screenshot capture and storage."""

    def __init__(
        self,
        output_dir: Path,
        quality: int = 85,
        max_screenshots: int = 50,
    ):
        self.output_dir = output_dir
        self.quality = quality
        self.max_screenshots = max_screenshots

        # Create output directory
        self.output_dir.mkdir(parents=True, exist_ok=True)
        logger.info(f"Screenshot output directory: {self.output_dir}")

    def capture(self) -> Optional[Path]:
        """Capture a screenshot and save it to the output directory."""
        try:
            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            filename = f"screenshot_{timestamp}.png"
            filepath = self.output_dir / filename

            # Use platform-appropriate screenshot method
            image = self._take_screenshot()
            if image is None:
                logger.error("Failed to capture screenshot")
                return None

            image.save(str(filepath), "PNG", optimize=True)
            logger.info(f"Screenshot saved: {filename}")

            # Cleanup old screenshots
            self._cleanup()

            return filepath

        except Exception as e:
            logger.error(f"Error capturing screenshot: {e}")
            return None

    def _take_screenshot(self):
        """Take a screenshot using the appropriate method for the platform."""
        try:
            # Try pyautogui first (works on Windows with display)
            import pyautogui

            return pyautogui.screenshot()
        except BaseException as e:
            logger.warning(f"pyautogui screenshot failed: {e}")

        try:
            # Fallback: use Pillow's ImageGrab (Windows/macOS)
            from PIL import ImageGrab

            return ImageGrab.grab()
        except BaseException as e:
            logger.warning(f"ImageGrab screenshot failed: {e}")

        try:
            # Fallback for Linux: use subprocess with scrot or xdg-screenshot
            if platform.system() == "Linux":
                return self._linux_screenshot()
        except Exception as e:
            logger.warning(f"Linux screenshot fallback failed: {e}")

        # Final fallback: create a placeholder image
        return self._create_placeholder()

    def _linux_screenshot(self):
        """Take a screenshot on Linux using available tools."""
        import subprocess
        import tempfile

        from PIL import Image

        # Try different screenshot tools
        tools = [
            ["scrot", "-o"],
            ["gnome-screenshot", "-f"],
            ["xfce4-screenshooter", "-f", "-s"],
        ]

        with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as tmp:
            tmp_path = tmp.name

        for tool_cmd in tools:
            try:
                cmd = tool_cmd + [tmp_path]
                subprocess.run(cmd, check=True, timeout=10)
                img = Image.open(tmp_path)
                return img
            except (subprocess.SubprocessError, FileNotFoundError):
                continue

        return None

    def _create_placeholder(self):
        """Create a placeholder image when screenshot capture is not available."""
        from PIL import Image, ImageDraw, ImageFont

        img = Image.new("RGB", (800, 600), color=(45, 45, 45))
        draw = ImageDraw.Draw(img)

        # Draw text
        text = "Remote Screenshot Sync"
        subtitle = "Screenshot capture requires a display"
        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

        try:
            font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 24)
            small_font = ImageFont.truetype(
                "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 16
            )
        except OSError:
            font = ImageFont.load_default()
            small_font = font

        # Center text
        bbox = draw.textbbox((0, 0), text, font=font)
        text_width = bbox[2] - bbox[0]
        draw.text(((800 - text_width) / 2, 250), text, fill=(200, 200, 200), font=font)

        bbox = draw.textbbox((0, 0), subtitle, font=small_font)
        text_width = bbox[2] - bbox[0]
        draw.text(
            ((800 - text_width) / 2, 290), subtitle, fill=(150, 150, 150), font=small_font
        )

        bbox = draw.textbbox((0, 0), timestamp, font=small_font)
        text_width = bbox[2] - bbox[0]
        draw.text(
            ((800 - text_width) / 2, 320), timestamp, fill=(100, 100, 100), font=small_font
        )

        return img

    def get_latest_screenshot(self) -> Optional[Path]:
        """Get the path to the most recent screenshot."""
        screenshots = sorted(
            self.output_dir.glob("screenshot_*.png"),
            key=lambda p: p.stat().st_mtime,
            reverse=True,
        )
        if screenshots:
            return screenshots[0]
        return None

    def get_screenshot_by_name(self, filename: str) -> Optional[Path]:
        """Get a specific screenshot by filename."""
        filepath = self.output_dir / filename
        if filepath.exists() and filepath.suffix == ".png":
            return filepath
        return None

    def list_screenshots(self) -> List[dict]:
        """List all available screenshots with metadata."""
        screenshots = sorted(
            self.output_dir.glob("screenshot_*.png"),
            key=lambda p: p.stat().st_mtime,
            reverse=True,
        )
        result = []
        for path in screenshots:
            stat = path.stat()
            result.append(
                {
                    "filename": path.name,
                    "size_bytes": stat.st_size,
                    "created_at": datetime.fromtimestamp(stat.st_mtime).isoformat(),
                    "url": f"/screenshots/{path.name}",
                }
            )
        return result

    def _cleanup(self) -> None:
        """Remove old screenshots exceeding the maximum count."""
        screenshots = sorted(
            self.output_dir.glob("screenshot_*.png"),
            key=lambda p: p.stat().st_mtime,
            reverse=True,
        )
        if len(screenshots) > self.max_screenshots:
            for old_screenshot in screenshots[self.max_screenshots :]:
                try:
                    old_screenshot.unlink()
                    logger.info(f"Removed old screenshot: {old_screenshot.name}")
                except OSError as e:
                    logger.error(f"Failed to remove {old_screenshot.name}: {e}")
