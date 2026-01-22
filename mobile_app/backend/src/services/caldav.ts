import { createDAVClient, DAVClient } from '@tsed/tsdav';
import { logger } from '../utils/logger';

export interface CalDAVConfig {
  serverUrl: string;
  credentials: {
    username: string;
    password?: string;
    token?: string;
  };
}

export interface CalendarEvent {
  uid: string;
  title: string;
  description?: string;
  start: Date;
  end: Date;
  priority?: number; // 0-9, where 0 is undefined, 1 is highest
  etag?: string;
  href?: string;
}

export class CalDAVService {
  private client: DAVClient | null = null;

  /**
   * Initialize CalDAV client with credentials
   */
  async connect(config: CalDAVConfig): Promise<void> {
    try {
      this.client = await createDAVClient({
        serverUrl: config.serverUrl,
        credentials: config.credentials,
        authMethod: config.credentials.token ? 'OAuth' : 'Basic',
        defaultAccountType: 'caldav',
      });

      logger.info(`Connected to CalDAV server: ${config.serverUrl}`);
    } catch (error) {
      logger.error('Failed to connect to CalDAV server:', error);
      throw new Error(`CalDAV connection failed: ${error}`);
    }
  }

  /**
   * List all calendars from the connected account
   */
  async listCalendars(): Promise<any[]> {
    if (!this.client) {
      throw new Error('Not connected to CalDAV server');
    }

    try {
      const calendars = await this.client.fetchCalendars();
      logger.info(`Found ${calendars.length} calendars`);
      return calendars;
    } catch (error) {
      logger.error('Failed to fetch calendars:', error);
      throw error;
    }
  }

  /**
   * Fetch events from a specific calendar
   */
  async fetchEvents({
    calendarId,
    start,
    end,
  }: {
    calendarId: string;
    start: Date;
    end: Date;
  }): Promise<CalendarEvent[]> {
    if (!this.client) {
      throw new Error('Not connected to CalDAV server');
    }

    try {
      const objects = await this.client.listCalendarObjects({
        calendarId,
        filters: [
          {
            type: 'comp-filter',
            attrs: { name: 'VCALENDAR' },
            children: [
              {
                type: 'comp-filter',
                attrs: { name: 'VEVENT' },
                children: [
                  {
                    type: 'time-range',
                    attrs: {
                      start: start.toISOString(),
                      end: end.toISOString(),
                    },
                  },
                ],
              },
            ],
          },
        ],
      });

      const events: CalendarEvent[] = objects.map((obj: any) => ({
        uid: obj.data?.uid || '',
        title: obj.data?.summary || 'Untitled',
        description: obj.data?.description,
        start: new Date(obj.data?.start || ''),
        end: new Date(obj.data?.end || ''),
        priority: obj.data?.priority,
        etag: obj.etag,
        href: obj.href,
      }));

      logger.info(`Fetched ${events.length} events from calendar ${calendarId}`);
      return events;
    } catch (error) {
      logger.error('Failed to fetch events:', error);
      throw error;
    }
  }

  /**
   * Create a new event
   */
  async createEvent({
    calendarId,
    event,
  }: {
    calendarId: string;
    event: CalendarEvent;
  }): Promise<{ href: string; etag: string }> {
    if (!this.client) {
      throw new Error('Not connected to CalDAV server');
    }

    try {
      const result = await this.client.createCalendarObject({
        calendarId,
        iCalendar: this._buildICalendar(event),
        filename: `${event.uid}.ics`,
      });

      logger.info(`Created event: ${event.title}`);
      return result;
    } catch (error) {
      logger.error('Failed to create event:', error);
      throw error;
    }
  }

  /**
   * Update an existing event
   */
  async updateEvent({
    calendarId,
    event,
    etag,
  }: {
    calendarId: string;
    event: CalendarEvent;
    etag: string;
  }): Promise<void> {
    if (!this.client) {
      throw new Error('Not connected to CalDAV server');
    }

    try {
      await this.client.updateCalendarObject({
        calendarId,
        iCalendar: this._buildICalendar(event),
        filename: `${event.uid}.ics`,
        etag,
      });

      logger.info(`Updated event: ${event.title}`);
    } catch (error) {
      logger.error('Failed to update event:', error);
      throw error;
    }
  }

  /**
   * Delete an event
   */
  async deleteEvent({
    calendarId,
    eventUid,
    etag,
  }: {
    calendarId: string;
    eventUid: string;
    etag: string;
  }): Promise<void> {
    if (!this.client) {
      throw new Error('Not connected to CalDAV server');
    }

    try {
      await this.client.deleteCalendarObject({
        calendarId,
        objectUid: eventUid,
        etag,
      });

      logger.info(`Deleted event: ${eventUid}`);
    } catch (error) {
      logger.error('Failed to delete event:', error);
      throw error;
    }
  }

  /**
   * Build iCalendar format string (RFC5545)
   */
  private _buildICalendar(event: CalendarEvent): string {
    const now = new Date().toISOString().replace(/[-:]/g, '').split('.')[0] + 'Z';
    const start = this._formatICalDate(event.start);
    const end = this._formatICalDate(event.end);

    return `BEGIN:VCALENDAR
VERSION:2.0
PRODID:-//LifeOps//LifeOps Backend//EN
CALSCALE:GREGORIAN
METHOD:PUBLISH
BEGIN:VEVENT
UID:${event.uid}
DTSTAMP:${now}
DTSTART:${start}
DTEND:${end}
SUMMARY:${event.title}
${event.description ? `DESCRIPTION:${event.description}` : ''}
${event.priority !== undefined ? `PRIORITY:${event.priority}` : ''}
END:VEVENT
END:VCALENDAR`;
  }

  /**
   * Format date to iCalendar format
   */
  private _formatICalDate(date: Date): string {
    return date.toISOString().replace(/[-:]/g, '').split('.')[0] + 'Z';
  }

  /**
   * Map priority from LifeOps format (P0-P3) to iCalendar (1-9)
   */
  mapPriorityToICal(priority: string): number {
    switch (priority) {
      case 'P0':
        return 1; // Highest
      case 'P1':
        return 3;
      case 'P2':
        return 5;
      case 'P3':
        return 7; // Lowest
      default:
        return 5; // Medium
    }
  }

  /**
   * Map priority from iCalendar (1-9) to LifeOps format (P0-P3)
   */
  mapPriorityFromICal(priority: number): string {
    if (priority <= 2) return 'P0';
    if (priority <= 4) return 'P1';
    if (priority <= 6) return 'P2';
    return 'P3';
  }
}

// Conflict resolution based on Constitution
export function resolveConflict(
  local: CalendarEvent,
  remote: CalendarEvent,
): CalendarEvent {
  // Rule 1: P0 tasks are immutable
  if (local.priority === 1) {
    logger.info(`Conflict resolved: P0 task "${local.title}" is immutable, local wins`);
    return local;
  }

  // Rule 2: Check if P1 task would be fragmented
  // (Would need to check duration split in real implementation)
  if (local.priority === 3) {
    logger.info(`Conflict resolved: P1 task "${local.title}" preserved`);
    return local;
  }

  // Rule 3: For P2/P3, remote wins (most recent from server)
  logger.info(`Conflict resolved: Remote wins for "${remote.title}"`);
  return remote;
}
