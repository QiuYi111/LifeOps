#!/usr/bin/env python3
"""
Migration script to convert LifeOps schedule.json to iCalendar format
for import into any CalDAV server.

Usage:
    python migrate_to_caldav.py
    Output: lifeops_export.ics
"""

import json
from datetime import datetime, timedelta
from pathlib import Path

# Map priority to iCalendar format (1-9, where 1 is highest)
PRIORITY_MAP = {
    'P0': 1,  # Survival
    'P1': 3,  # Deep Work
    'P2': 5,  # Collaboration
    'P3': 7,  # Shallow Work
}

def format_ical_date(dt):
    """Format datetime to iCalendar format (YYYYMMDDTHHmmssZ)"""
    if isinstance(dt, str):
        dt = datetime.fromisoformat(dt.replace('Z', '+00:00'))
    return dt.strftime('%Y%m%dT%H%M%SZ')

def generate_uid(title, start_time):
    """Generate a unique ID for the event"""
    timestamp = int(datetime.now().timestamp())
    return f"lifeops_{timestamp}_{hash(title) % 10000}@lifeops.local"

def escape_text(text):
    """Escape special characters for iCalendar format"""
    if not text:
        return ''
    text = text.replace('\\', '\\\\')
    text = text.replace(';', '\\;')
    text = text.replace(',', '\\,')
    text = text.replace('\n', '\\n')
    return text

def convert_to_ical(tasks):
    """Convert tasks to iCalendar format"""
    lines = [
        'BEGIN:VCALENDAR',
        'VERSION:2.0',
        'PRODID:-//LifeOps//LifeOps Migration//EN',
        'CALSCALE:GREGORIAN',
        'METHOD:PUBLISH',
    ]

    for task in tasks:
        if task.get('deleted', False):
            continue

        uid = generate_uid(task['task'], task['time'])
        dtstamp = format_ical_date(datetime.now())
        start = format_ical_date(task['time'])

        # Parse duration (assuming format "HH:MM - HH:MM")
        time_range = task.get('time', '09:00 - 10:00')
        start_time, end_time = time_range.split(' - ')

        # Build datetime objects
        task_date = datetime.fromisoformat(task['time'].replace('Z', '+00:00'))
        start_hour, start_min = map(int, start_time.split(':'))
        end_hour, end_min = map(int, end_time.split(':'))

        dtstart = datetime(task_date.year, task_date.month, task_date.day,
                          start_hour, start_min)
        dtend = datetime(task_date.year, task_date.month, task_date.day,
                        end_hour, end_min)

        start_formatted = format_ical_date(dtstart)
        end_formatted = format_ical_date(dtend)

        # Get priority
        priority = task.get('priority', 'P2')
        priority_num = PRIORITY_MAP.get(priority, 5)

        # Add status
        status = 'CONFIRMED' if task.get('status') != 'cancelled' else 'CANCELLED'

        # Build event
        lines.extend([
            'BEGIN:VEVENT',
            f'UID:{uid}',
            f'DTSTAMP:{dtstamp}',
            f'DTSTART:{start_formatted}',
            f'DTEND:{end_formatted}',
            f'SUMMARY:{escape_text(task["task"])}',
            f'PRIORITY:{priority_num}',
            f'STATUS:{status}',
        ])

        # Add description if available
        if task.get('desc') and task['desc'].lower() != 'none':
            lines.append(f'DESCRIPTION:{escape_text(task["desc"])}')

        # Add custom priority field
        lines.append(f'X-LIFEOPS-PRIORITY:{priority}')

        lines.append('END:VEVENT')

    lines.append('END:VCALENDAR')
    return '\n'.join(lines)

def main():
    """Main migration function"""
    # Read schedule.json
    schedule_path = Path(__file__).parent.parent / 'data' / 'schedule.json'

    if not schedule_path.exists():
        print(f"❌ Error: {schedule_path} not found")
        print("   Run this script from the LifeOps root directory")
        return 1

    with open(schedule_path, 'r') as f:
        tasks = json.load(f)

    print(f"📅 Found {len(tasks)} tasks in schedule.json")

    # Convert to iCalendar format
    ical_data = convert_to_ical(tasks)

    # Write output
    output_path = Path(__file__).parent / 'lifeops_export.ics'
    with open(output_path, 'w') as f:
        f.write(ical_data)

    print(f"✅ Successfully exported to {output_path}")
    print()
    print("📤 Import instructions:")
    print("   1. Google Calendar: Settings > Import & Export > Import")
    print("   2. Apple Calendar: File > Import > Select .ics file")
    print("   3. Outlook: Calendar > Add calendar > Upload from file")
    print("   4. Nextcloud: Calendar > Settings > Import")
    print()
    print("🎯 Priority mapping:")
    print("   P0 (Survival)     → Priority 1 (Highest)")
    print("   P1 (Deep Work)    → Priority 3")
    print("   P2 (Collaboration)→ Priority 5")
    print("   P3 (Shallow Work) → Priority 7 (Lowest)")

    return 0

if __name__ == '__main__':
    exit(main())
