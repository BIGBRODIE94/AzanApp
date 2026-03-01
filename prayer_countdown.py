#!/usr/bin/env python3
"""
Prayer Countdown Timer - ADAMS Ramadan 2026
Terminal display showing countdown until each prayer.
Uses adams_ramadan_2026.json for exact times.
"""

import json
import os
import sys
import time
from datetime import datetime
from pathlib import Path

from zoneinfo import ZoneInfo

TIMEZONE = ZoneInfo("America/New_York")
JSON_PATH = Path(__file__).resolve().parent / "adams_ramadan_2026.json"

# ANSI codes for solid/bold display
BOLD = "\033[1m"
DIM = "\033[2m"
RESET = "\033[0m"
CLEAR = "\033[2J\033[H"  # Clear screen, cursor home
GREEN = "\033[92m"
CYAN = "\033[96m"
YELLOW = "\033[93m"


def load_schedule():
    """Load ADAMS Ramadan 2026 prayer schedule."""
    if not JSON_PATH.exists():
        print(f"Error: Schedule file not found: {JSON_PATH}")
        sys.exit(1)
    with open(JSON_PATH) as f:
        return json.load(f)


def parse_time(hhmm: str, date, tz) -> datetime:
    """Parse 'H:MM' or 'HH:MM' into datetime for given date."""
    parts = hhmm.split(":")
    hour = int(parts[0])
    minute = int(parts[1]) if len(parts) > 1 else 0
    return datetime(date.year, date.month, date.day, hour, minute, tzinfo=tz)


def get_today_prayers():
    """Get today's prayer times from schedule."""
    schedule = load_schedule()
    dates = schedule.get("dates", {})
    today = datetime.now(TIMEZONE).date()
    date_str = today.strftime("%Y-%m-%d")

    if date_str not in dates:
        print(f"No schedule for {date_str}. Ramadan 2026: Feb 18 - Mar 19.")
        return None

    day = dates[date_str]
    return {
        "Fajr": parse_time(day["fajr"], today, TIMEZONE),
        "Dhuhr": parse_time(day["dhuhr"], today, TIMEZONE),
        "Asr": parse_time(day["asr"], today, TIMEZONE),
        "Maghrib": parse_time(day["maghrib"], today, TIMEZONE),
        "Isha": parse_time(day["isha"], today, TIMEZONE),
    }


def get_next_prayer(prayers):
    """Return (name, datetime) for next prayer or None."""
    now = datetime.now(TIMEZONE)
    for name, pt in prayers.items():
        if pt > now:
            return (name, pt)
    return None


def format_countdown(seconds: float) -> str:
    """Format seconds as HH:MM:SS."""
    if seconds <= 0:
        return "00:00:00"
    h = int(seconds // 3600)
    m = int((seconds % 3600) // 60)
    s = int(seconds % 60)
    return f"{h:02d}:{m:02d}:{s:02d}"


# Fullwidth digits - render ~2x larger in terminals (regular glyphs, not ASCII art)
_FULLWIDTH_DIGITS = "０１２３４５６７８９"
_FULLWIDTH_COLON = "："


def format_time_display(h, m, s) -> str:
    """Large solid countdown - fullwidth characters for bigger display."""
    s_str = f"{h:02d}:{m:02d}:{s:02d}"
    return "".join(
        _FULLWIDTH_DIGITS[int(c)] if c.isdigit() else _FULLWIDTH_COLON if c == ":" else c
        for c in s_str
    )


def bold(s: str) -> str:
    return f"{BOLD}{s}{RESET}"


def render(prayers, next_prayer, countdown_sec: float):
    """Render full terminal display."""
    now = datetime.now(TIMEZONE)
    h = int(countdown_sec // 3600)
    m = int((countdown_sec % 3600) // 60)
    s = int(countdown_sec % 60)

    lines = []
    lines.append("")
    lines.append(bold("  ═══════════════════════════════════════════════"))
    lines.append(bold("       ADAMS RAMADAN 2026 — PRAYER COUNTDOWN"))
    lines.append(bold("  ═══════════════════════════════════════════════"))
    lines.append("")
    lines.append(f"  {DIM}Current: {now.strftime('%I:%M:%S %p')}  {now.strftime('%A, %B %d')}{RESET}")
    lines.append("")

    if next_prayer:
        name, pt = next_prayer
        lines.append(bold(f"  NEXT PRAYER: {name}"))
        lines.append(bold(f"  AT:          {pt.strftime('%I:%M %p')}"))
        lines.append("")
        cd_str = format_time_display(h, m, s)
        lines.append(f"  {GREEN}{BOLD}  +----------------------+{RESET}")
        lines.append(f"  {GREEN}{BOLD}  |      {cd_str}         |{RESET}")
        lines.append(f"  {GREEN}{BOLD}  +----------------------+{RESET}")
        lines.append(f"  {DIM}  (HH:MM:SS until {name}){RESET}")
    else:
        lines.append(bold("  All prayers for today have passed."))
        lines.append(f"  {DIM}Next: Fajr tomorrow{RESET}")

    lines.append("")
    lines.append(bold("  ─────────────────────────────────────────────"))
    lines.append(f"  {DIM}Today's times:{RESET}")
    for n, t in prayers.items():
        marker = "  ← next" if next_prayer and next_prayer[0] == n else ""
        lines.append(f"    {n:7}  {t.strftime('%I:%M %p')}{marker}")
    lines.append(bold("  ─────────────────────────────────────────────"))
    lines.append("")
    lines.append(f"  {DIM}Ctrl+C to exit{RESET}")
    lines.append("")

    return "\n".join(lines)


def main():
    prayers = get_today_prayers()
    if not prayers:
        sys.exit(1)

    print(CLEAR, end="", flush=True)
    try:
        while True:
            now = datetime.now(TIMEZONE)
            next_p = get_next_prayer(prayers)

            if next_p:
                _, pt = next_p
                countdown = (pt - now).total_seconds()
                if countdown < 0:
                    countdown = 0
            else:
                countdown = 0

            output = render(prayers, next_p, countdown)
            print(CLEAR + output, end="", flush=True)
            time.sleep(1)
    except KeyboardInterrupt:
        print("\n")
        sys.exit(0)


if __name__ == "__main__":
    main()
