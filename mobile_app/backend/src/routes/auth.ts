import { Router, Request, Response } from 'express';
import { logger } from '../utils/logger';

const router = Router();

/**
 * Google OAuth2 configuration
 */
const GOOGLE_OAUTH_CONFIG = {
  authUrl: 'https://accounts.google.com/o/oauth2/v2/auth',
  tokenUrl: 'https://oauth2.googleapis.com/token',
  scopes: ['https://www.googleapis.com/auth/calendar'],
  redirectUri: process.env.GOOGLE_REDIRECT_URI || 'http://localhost:3000/api/auth/google/callback',
};

/**
 * Microsoft Outlook OAuth2 configuration
 */
const OUTLOOK_OAUTH_CONFIG = {
  authUrl: 'https://login.microsoftonline.com/common/oauth2/v2.0/authorize',
  tokenUrl: 'https://login.microsoftonline.com/common/oauth2/v2.0/token',
  scopes: ['https://outlook.office.com/Calendars.ReadWrite'],
  redirectUri: process.env.OUTLOOK_REDIRECT_URI || 'http://localhost:3000/api/auth/outlook/callback',
};

/**
 * GET /api/auth/google/url
 * Get Google OAuth2 authorization URL
 */
router.get('/google/url', (req: Request, res: Response) => {
  const state = Math.random().toString(36).substring(2, 15);
  const authUrl = new URL(GOOGLE_OAUTH_CONFIG.authUrl);

  authUrl.searchParams.append('client_id', process.env.GOOGLE_CLIENT_ID || '');
  authUrl.searchParams.append('redirect_uri', GOOGLE_OAUTH_CONFIG.redirectUri);
  authUrl.searchParams.append('scope', GOOGLE_OAUTH_CONFIG.scopes.join(' '));
  authUrl.searchParams.append('response_type', 'code');
  authUrl.searchParams.append('state', state);
  authUrl.searchParams.append('access_type', 'offline');
  authUrl.searchParams.append('prompt', 'consent');

  logger.info('Generated Google OAuth URL');
  res.json({ authUrl: authUrl.toString(), state });
});

/**
 * GET /api/auth/google/callback
 * Handle Google OAuth2 callback
 */
router.get('/google/callback', async (req: Request, res: Response) => {
  const { code, state, error } = req.query;

  if (error) {
    logger.error('Google OAuth error:', error);
    return res.redirect('/login?error=oauth_failed');
  }

  if (!code) {
    return res.status(400).json({ error: 'Missing authorization code' });
  }

  try {
    // Exchange code for tokens
    const tokenResponse = await fetch(GOOGLE_OAUTH_CONFIG.tokenUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: new URLSearchParams({
        code: code as string,
        client_id: process.env.GOOGLE_CLIENT_ID || '',
        client_secret: process.env.GOOGLE_CLIENT_SECRET || '',
        redirect_uri: GOOGLE_OAUTH_CONFIG.redirectUri,
        grant_type: 'authorization_code',
      }),
    });

    if (!tokenResponse.ok) {
      throw new Error('Failed to exchange code for tokens');
    }

    const tokens = await tokenResponse.json();

    logger.info('Google OAuth successful');
    res.json({
      access_token: tokens.access_token,
      refresh_token: tokens.refresh_token,
      expires_in: tokens.expires_in,
    });
  } catch (error: any) {
    logger.error('Google OAuth token exchange failed:', error);
    res.status(500).json({ error: 'OAuth failed', message: error.message });
  }
});

/**
 * GET /api/auth/outlook/url
 * Get Outlook OAuth2 authorization URL
 */
router.get('/outlook/url', (req: Request, res: Response) => {
  const state = Math.random().toString(36).substring(2, 15);
  const authUrl = new URL(OUTLOOK_OAUTH_CONFIG.authUrl);

  authUrl.searchParams.append('client_id', process.env.OUTLOOK_CLIENT_ID || '');
  authUrl.searchParams.append('redirect_uri', OUTLOOK_OAUTH_CONFIG.redirectUri);
  authUrl.searchParams.append('scope', OUTLOOK_OAUTH_CONFIG.scopes.join(' '));
  authUrl.searchParams.append('response_type', 'code');
  authUrl.searchParams.append('state', state);
  authUrl.searchParams.append('response_mode', 'query');

  logger.info('Generated Outlook OAuth URL');
  res.json({ authUrl: authUrl.toString(), state });
});

/**
 * GET /api/auth/outlook/callback
 * Handle Outlook OAuth2 callback
 */
router.get('/outlook/callback', async (req: Request, res: Response) => {
  const { code, state, error } = req.query;

  if (error) {
    logger.error('Outlook OAuth error:', error);
    return res.redirect('/login?error=oauth_failed');
  }

  if (!code) {
    return res.status(400).json({ error: 'Missing authorization code' });
  }

  try {
    // Exchange code for tokens
    const tokenResponse = await fetch(OUTLOOK_OAUTH_CONFIG.tokenUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: new URLSearchParams({
        code: code as string,
        client_id: process.env.OUTLOOK_CLIENT_ID || '',
        client_secret: process.env.OUTLOOK_CLIENT_SECRET || '',
        redirect_uri: OUTLOOK_OAUTH_CONFIG.redirectUri,
        grant_type: 'authorization_code',
      }),
    });

    if (!tokenResponse.ok) {
      throw new Error('Failed to exchange code for tokens');
    }

    const tokens = await tokenResponse.json();

    logger.info('Outlook OAuth successful');
    res.json({
      access_token: tokens.access_token,
      refresh_token: tokens.refresh_token,
      expires_in: tokens.expires_in,
    });
  } catch (error: any) {
    logger.error('Outlook OAuth token exchange failed:', error);
    res.status(500).json({ error: 'OAuth failed', message: error.message });
  }
});

/**
 * POST /api/auth/refresh
 * Refresh access token using refresh token
 */
router.post('/refresh', async (req: Request, res: Response) => {
  const { provider, refresh_token } = req.body;

  if (!refresh_token) {
    return res.status(400).json({ error: 'Missing refresh token' });
  }

  try {
    let tokenUrl: string;
    let clientId: string;
    let clientSecret: string;

    if (provider === 'google') {
      tokenUrl = GOOGLE_OAUTH_CONFIG.tokenUrl;
      clientId = process.env.GOOGLE_CLIENT_ID || '';
      clientSecret = process.env.GOOGLE_CLIENT_SECRET || '';
    } else if (provider === 'outlook') {
      tokenUrl = OUTLOOK_OAUTH_CONFIG.tokenUrl;
      clientId = process.env.OUTLOOK_CLIENT_ID || '';
      clientSecret = process.env.OUTLOOK_CLIENT_SECRET || '';
    } else {
      return res.status(400).json({ error: 'Invalid provider' });
    }

    const tokenResponse = await fetch(tokenUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: new URLSearchParams({
        refresh_token,
        client_id: clientId,
        client_secret: clientSecret,
        grant_type: 'refresh_token',
      }),
    });

    if (!tokenResponse.ok) {
      throw new Error('Failed to refresh token');
    }

    const tokens = await tokenResponse.json();

    logger.info(`Token refreshed for ${provider}`);
    res.json({
      access_token: tokens.access_token,
      expires_in: tokens.expires_in,
      refresh_token: tokens.refresh_token || refresh_token,
    });
  } catch (error: any) {
    logger.error('Token refresh failed:', error);
    res.status(500).json({ error: 'Refresh failed', message: error.message });
  }
});

export default router;
