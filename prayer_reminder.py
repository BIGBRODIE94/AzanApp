"""
Islamic Prayer Time Reminder for Herndon, VA / ADAMS
Plays azan at each prayer time. Uses ADAMS Ramadan 2026 schedule when available.

Sleep resilience:
- Uses caffeinate (-d -i -s) only within 20 min before each prayer call (so Mac can sleep otherwise).
- If the Mac does sleep (e.g. lid closed), the process suspends. When it wakes,
  the script resumes, and if current time is within 8 minutes after a prayer, it still plays.
"""

import json
import os
import platform
import subprocess
import time
from datetime import datetime
from pathlib import Path
from urllib.request import urlopen

from zoneinfo import ZoneInfo

from adhanpy.PrayerTimes import PrayerTimes
from adhanpy.calculation import CalculationMethod

# Free Adhan MP3 from abodehq/Athan-MP3 (GitHub)
ADHAN_AUDIO_URL = "https://raw.githubusercontent.com/abodehq/Athan-MP3/master/Sounds/Athan%20Makkah.mp3"

# Herndon, VA Coordinates (lat, lon)
HERNDON_COORDS = (38.9696, -77.3861)
# NORTH_AMERICA (ISNA) / Fiqh Council of North America
PARAMS = CalculationMethod.NORTH_AMERICA
TIMEZONE = ZoneInfo("America/New_York")

# Caffeinate only within this many minutes before each prayer
MINUTES_BEFORE_PRAYER = 20
# Start playing Adhan this many seconds before each prayer (Fajr, Dhuhr, Asr, Maghrib, Isha)
SECONDS_BEFORE_PRAYER = 5

# ADAMS Ramadan 2026 schedule (Fiqh Council of North America)
ADAMS_SCHEDULE = None

# ADAMS schedule path: adams_ramadan_2026.json in the same directory
def _adams_schedule_path():
    base = Path(__file__).resolve().parent
    return base / "adams_ramadan_2026.json"


def _load_adams_schedule():
    global ADAMS_SCHEDULE
    if ADAMS_SCHEDULE is not None:
        return ADAMS_SCHEDULE
    schedule_path = _adams_schedule_path()
    if schedule_path.exists():
        with open(schedule_path) as f:
            ADAMS_SCHEDULE = json.load(f)
    return ADAMS_SCHEDULE


def _parse_time(hhmm: str, date, tz) -> datetime:
    """Parse 'HH:MM' or 'H:MM' into datetime for given date."""
    parts = hhmm.split(":")
    hour, minute = int(parts[0]), int(parts[1]) if len(parts) > 1 else 0
    return datetime(date.year, date.month, date.day, hour, minute, tzinfo=tz)

# Track which prayers we've already played today (to avoid replaying)
_played_today = set()
_last_date = None


def get_prayer_times(date=None):
    """Get prayer times for a given date. Uses ADAMS schedule during Ramadan 2026."""
    if date is None:
        date = datetime.now(TIMEZONE).date()
    date_str = date.strftime("%Y-%m-%d")
    schedule = _load_adams_schedule()
    if schedule and "dates" in schedule and date_str in schedule["dates"]:
        day_times = schedule["dates"][date_str]
        return {
            "Fajr": _parse_time(day_times["fajr"], date, TIMEZONE),
            "Dhuhr": _parse_time(day_times["dhuhr"], date, TIMEZONE),
            "Asr": _parse_time(day_times["asr"], date, TIMEZONE),
            "Maghrib": _parse_time(day_times["maghrib"], date, TIMEZONE),
            "Isha": _parse_time(day_times["isha"], date, TIMEZONE),
        }
    dt = datetime.combine(date, datetime.min.time(), tzinfo=TIMEZONE)
    pt = PrayerTimes(HERNDON_COORDS, dt, calculation_method=PARAMS, time_zone=TIMEZONE)
    return {
        "Fajr": pt.fajr,
        "Dhuhr": pt.dhuhr,
        "Asr": pt.asr,
        "Maghrib": pt.maghrib,
        "Isha": pt.isha,
    }


def get_next_prayer():
    """Find the next prayer time after the current time. Returns (prayer_name, datetime) or None."""
    now = datetime.now(TIMEZONE)
    times = get_prayer_times()
    for name, pt_time in times.items():
        if pt_time > now:
            return (name, pt_time)
    return None  # All prayers passed for today


def ensure_azan_audio():
    """Download Adhan MP3 if not present."""
    azan_file = os.path.join(os.path.dirname(os.path.abspath(__file__)), "loud_azan.mp3")
    if os.path.exists(azan_file):
        return azan_file
    print("Downloading Adhan audio (Athan Makkah)...")
    try:
        with urlopen(ADHAN_AUDIO_URL, timeout=30) as resp:
            with open(azan_file, "wb") as f:
                f.write(resp.read())
        print(f"Saved to {azan_file}")
        return azan_file
    except Exception as e:
        print(f"[ERROR] Could not download Adhan audio: {e}")
        print(f"Put loud_azan.mp3 in: {os.path.dirname(azan_file)}")
        return None


def _play_voice_fallback(prayer_name: str) -> None:
    """Play spoken alert via osascript (reliable when script runs in background)."""
    if platform.system() != "Darwin":
        return
    msg = f"Allahu Akbar. Time for {prayer_name} prayer."
    escaped = msg.replace('"', '\\"')
    script = f'do shell script "say -v Samantha \\"{escaped}\\""'
    subprocess.run(["osascript", "-e", script], capture_output=True, timeout=15)


def play_loud_azan(prayer_name=""):
    """Play the azan audio file. Always plays voice fallback first so you hear something."""
    azan_file = ensure_azan_audio()
    print(f"Playing Azan for {prayer_name} at {datetime.now(TIMEZONE).strftime('%H:%M')}", flush=True)

    if platform.system() == "Darwin":
        # 1) Always play voice first so you hear something even if afplay fails
        try:
            _play_voice_fallback(prayer_name)
            print("Played voice alert.", flush=True)
        except Exception as e:
            print(f"Voice fallback error: {e}", flush=True)
        # 2) Then try full Adhan (non-blocking so we don't hang the loop)
        if azan_file:
            azan_path = os.path.abspath(azan_file)
            script = f'do shell script "afplay \\"{azan_path}\\""'
            try:
                subprocess.Popen(["osascript", "-e", script], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            except Exception as e:
                print(f"Adhan play error: {e}", flush=True)
        return

    if not azan_file:
        return
    azan_path = os.path.abspath(azan_file)
    if os.name == "nt":
        import winsound
        winsound.PlaySound(azan_path, winsound.SND_FILENAME | winsound.SND_ASYNC)
    else:
        subprocess.run(["aplay", "-q", azan_path], capture_output=True)


def should_use_caffeinate() -> bool:
    """True if we're within 20 min before a prayer or 8 min after (wake-from-sleep catch)."""
    next_p = get_next_prayer()
    if not next_p:
        return False  # All prayers done for today
    now = datetime.now(TIMEZONE)
    _, pt = next_p
    sec_until = (pt - now).total_seconds()
    sec_after = (now - pt).total_seconds()
    # Within 20 min before prayer, or within 8 min after (in case we woke from sleep)
    return (0 <= sec_until <= MINUTES_BEFORE_PRAYER * 60) or (0 <= sec_after < 480)


def start_caffeinate():
    """Start caffeinate -d -i -s -t 1200 (20 min). Auto-exits so no orphan if script is killed."""
    if os.name != "posix" or platform.system() != "Darwin":
        return None
    try:
        # -t 1200 = exit after 20 min so leftover caffeinate doesn't keep Mac awake forever
        return subprocess.Popen(["caffeinate", "-d", "-i", "-s", "-t", str(MINUTES_BEFORE_PRAYER * 60)])
    except Exception as e:
        print(f"Warning: Could not start caffeinate: {e}", flush=True)
        return None


def should_play_now():
    """Check if we're at a prayer time (within 1 minute) and haven't played yet."""
    global _played_today, _last_date
    now = datetime.now(TIMEZONE)
    today = now.date()

    # Reset tracking at midnight
    if _last_date != today:
        _played_today = set()
        _last_date = today

    times = get_prayer_times()
    for name, pt_time in times.items():
        if name in _played_today:
            continue
        # Within 8 minutes AFTER prayer time (not before)
        diff_seconds = (now - pt_time).total_seconds()
        if 0 <= diff_seconds < 480:
            _played_today.add(name)
            return name
    return None


if __name__ == "__main__":
    print("Prayer Time Reminder - Herndon, VA / ADAMS")
    print("=" * 40)
    schedule = _load_adams_schedule()
    today_str = datetime.now(TIMEZONE).date().strftime("%Y-%m-%d")
    if schedule and today_str in (schedule.get("dates") or {}):
        print("Using ADAMS Ramadan 2026 schedule (Fiqh Council of North America)")
    ensure_azan_audio()
    times = get_prayer_times()
    for name, t in times.items():
        print(f"  {name}: {t.strftime('%H:%M')}")

    next_prayer = get_next_prayer()
    if next_prayer:
        print(f"\nNext prayer: {next_prayer[0]} at {next_prayer[1].strftime('%H:%M')}")
    else:
        print("\nAll prayers for today have passed.")

    print("\nPolling every minute for prayer times... (Ctrl+C to stop)")
    print(f"Sleep prevention: caffeinate only within {MINUTES_BEFORE_PRAYER} min before each prayer.\n")

    caf = None
    try:
        while True:
            # Play if we're within 8 min after a prayer (e.g. just woke from sleep)
            prayer = should_play_now()
            if prayer:
                play_loud_azan(prayer)

            # Start/stop caffeinate based on proximity to next prayer
            if should_use_caffeinate():
                if caf is None:
                    caf = start_caffeinate()
                    if caf:
                        print("Caffeinate on (keeping Mac awake until prayer).", flush=True)
            else:
                if caf is not None:
                    caf.terminate()
                    caf = None
                    print("Caffeinate off (Mac can sleep).", flush=True)

            # Sleep until exactly at prayer time when close; otherwise poll every minute
            next_p = get_next_prayer()
            now = datetime.now(TIMEZONE)
            if next_p:
                name, pt = next_p
                sec_until = (pt - now).total_seconds()
                if 0 < sec_until <= 120 and name not in _played_today:
                    # Sleep until SECONDS_BEFORE_PRAYER before time so playback starts then (all prayers)
                    sec_until_play = max(0, sec_until - SECONDS_BEFORE_PRAYER)
                    print(f"Playing in {int(sec_until_play)}s ({SECONDS_BEFORE_PRAYER} sec before {name} at {pt.strftime('%H:%M')})...", flush=True)
                    time.sleep(sec_until_play)
                    if name in _played_today:
                        continue  # Another path played it while we slept
                    _played_today.add(name)
                    play_loud_azan(name)
                    continue
            time.sleep(60)
    finally:
        if caf is not None:
            caf.terminate()
            print("Caffeinate stopped.", flush=True)
