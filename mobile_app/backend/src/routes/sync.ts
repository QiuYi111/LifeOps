import { Router, Request, Response } from 'express';
import { CalDAVService } from '../services/caldav';
import { logger } from '../utils/logger';

const router = Router();

/**
 * POST /api/sync/perform
 * Perform two-way sync with CalDAV server
 */
router.post('/perform', async (req: Request, res: Response) => {
  try {
    const {
      serverUrl,
      username,
      password,
      token,
      calendarId,
      localChanges,
      lastSync,
    } = req.body;

    // Validate input
    if (!serverUrl || (!password && !token)) {
      return res.status(400).json({
        error: 'Missing required fields: serverUrl and (password or token)',
      });
    }

    // Initialize CalDAV service
    const caldav = new CalDAVService();
    await caldav.connect({
      serverUrl,
      credentials: {
        username,
        password,
        token,
      },
    });

    // Sync window: last 30 days to next 365 days
    const syncStart = lastSync
      ? new Date(lastSync)
      : new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);
    const syncEnd = new Date(Date.now() + 365 * 24 * 60 * 60 * 1000);

    // 1. Pull remote changes
    const remoteEvents = await caldav.fetchEvents({
      calendarId,
      start: syncStart,
      end: syncEnd,
    });

    // 2. Push local changes
    const pushResults = [];
    for (const change of localChanges || []) {
      try {
        if (change.deleted) {
          // Delete remote event
          if (change.caldavUri && change.caldavEtag) {
            await caldav.deleteEvent({
              calendarId,
              eventUid: change.uid,
              etag: change.caldavEtag,
            });
            pushResults.push({ uid: change.uid, status: 'deleted' });
          }
        } else if (!change.caldavUri) {
          // New local event, create on server
          const result = await caldav.createEvent({
            calendarId,
            event: {
              uid: change.uid,
              title: change.title,
              description: change.description,
              start: new Date(change.startTime),
              end: new Date(change.endTime),
              priority: change.priority
                ? caldav.mapPriorityToICal(change.priority)
                : undefined,
            },
          });
          pushResults.push({
            uid: change.uid,
            status: 'created',
            href: result.href,
            etag: result.etag,
          });
        } else if (change.lastModified > change.syncedAt) {
          // Modified local event, update on server
          await caldav.updateEvent({
            calendarId,
            event: {
              uid: change.uid,
              title: change.title,
              description: change.description,
              start: new Date(change.startTime),
              end: new Date(change.endTime),
              priority: change.priority
                ? caldav.mapPriorityToICal(change.priority)
                : undefined,
            },
            etag: change.caldavEtag,
          });
          pushResults.push({ uid: change.uid, status: 'updated' });
        }
      } catch (error) {
        logger.error(`Failed to sync event ${change.uid}:`, error);
        pushResults.push({ uid: change.uid, status: 'error', error });
      }
    }

    // 3. Detect and resolve conflicts
    const conflicts = [];
    // TODO: Implement conflict detection logic

    res.json({
      success: true,
      eventsProcessed: remoteEvents.length + pushResults.length,
      remoteEvents,
      pushResults,
      conflicts,
      lastSync: new Date().toISOString(),
    });
  } catch (error: any) {
    logger.error('Sync failed:', error);
    res.status(500).json({
      error: 'Sync failed',
      message: error.message,
    });
  }
});

/**
 * POST /api/sync/test-connection
 * Test connection to CalDAV server
 */
router.post('/test-connection', async (req: Request, res: Response) => {
  try {
    const { serverUrl, username, password, token } = req.body;

    if (!serverUrl || (!password && !token)) {
      return res.status(400).json({
        error: 'Missing required fields: serverUrl and (password or token)',
      });
    }

    const caldav = new CalDAVService();
    await caldav.connect({
      serverUrl,
      credentials: {
        username,
        password,
        token,
      },
    });

    // List calendars to verify connection
    const calendars = await caldav.listCalendars();

    res.json({
      success: true,
      calendars: calendars.map((cal: any) => ({
        id: cal.id,
        name: cal.description || cal.url.split('/').pop(),
        url: cal.url,
      })),
    });
  } catch (error: any) {
    logger.error('Connection test failed:', error);
    res.status(500).json({
      error: 'Connection failed',
      message: error.message,
    });
  }
});

/**
 * GET /api/sync/providers
 * Get list of supported CalDAV providers
 */
router.get('/providers', (_req: Request, res: Response) => {
  res.json({
    providers: [
      {
        id: 'google',
        name: 'Google Calendar',
        discoveryUrl: 'https://apidata.googleusercontent.com/caldav/v2/',
        authType: 'OAuth2',
        instructions: 'Use OAuth2 with Google Calendar API scope',
      },
      {
        id: 'apple',
        name: 'Apple iCloud',
        discoveryUrl: 'https://caldav.icloud.com/',
        authType: 'Basic',
        instructions: 'Use app-specific password from iCloud settings',
      },
      {
        id: 'outlook',
        name: 'Microsoft Outlook',
        discoveryUrl: 'https://outlook.office.com/api/v2.0/',
        authType: 'OAuth2',
        instructions: 'Use OAuth2 with Outlook Calendar API scope',
      },
      {
        id: 'nextcloud',
        name: 'Nextcloud',
        discoveryUrl: '/.well-known/caldav',
        authType: 'Basic',
        instructions: 'Use username and password',
      },
      {
        id: 'radicale',
        name: 'Radicale',
        discoveryUrl: '/.well-known/caldav',
        authType: 'Basic',
        instructions: 'Use username and password',
      },
    ],
  });
});

export default router;
