import http from 'node:http';
import { SESv2Client, SendEmailCommand } from '@aws-sdk/client-sesv2';

const PORT = Number(process.env.API_PORT || 3000);
const HOST = process.env.API_HOST || '127.0.0.1';
const AWS_REGION = process.env.AWS_REGION || 'us-west-2';
const EMAIL_TRANSPORT = (process.env.EMAIL_TRANSPORT || 'log').toLowerCase(); // 'ses' | 'log'
const CONTACT_TO_EMAIL = process.env.CONTACT_TO_EMAIL || 'info@stratovector52.com';
const CONTACT_FROM_EMAIL = process.env.CONTACT_FROM_EMAIL || CONTACT_TO_EMAIL;
const MAX_BODY_BYTES = 16 * 1024; // 16 KiB cap

// Simple in-memory per-IP rate limiter (5 requests / 10 minutes per task)
const RATE_WINDOW_MS = 10 * 60 * 1000;
const RATE_MAX_REQUESTS = 5;
const rateStore = new Map();

const sesClient = EMAIL_TRANSPORT === 'ses' ? new SESv2Client({ region: AWS_REGION }) : null;

function sendJson(res, statusCode, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    'Content-Length': Buffer.byteLength(body),
  });
  res.end(body);
}

function getClientIp(req) {
  const forwarded = req.headers['x-forwarded-for'];
  if (typeof forwarded === 'string' && forwarded.length > 0) {
    return forwarded.split(',')[0].trim();
  }
  return req.socket.remoteAddress || 'unknown';
}

function isRateLimited(ip) {
  const now = Date.now();
  const recent = (rateStore.get(ip) || []).filter((ts) => now - ts < RATE_WINDOW_MS);
  if (recent.length >= RATE_MAX_REQUESTS) {
    rateStore.set(ip, recent);
    return true;
  }
  recent.push(now);
  rateStore.set(ip, recent);
  if (rateStore.size > 2000) {
    for (const [key, timestamps] of rateStore.entries()) {
      if (timestamps.every((ts) => now - ts >= RATE_WINDOW_MS)) {
        rateStore.delete(key);
      }
    }
  }
  return false;
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    let size = 0;
    const chunks = [];

    req.on('data', (chunk) => {
      size += chunk.length;
      if (size > MAX_BODY_BYTES) {
        reject(Object.assign(new Error('Request payload too large'), { statusCode: 413 }));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });

    req.on('end', () => {
      try {
        const raw = Buffer.concat(chunks).toString('utf8');
        resolve(raw ? JSON.parse(raw) : {});
      } catch {
        reject(Object.assign(new Error('Invalid JSON payload'), { statusCode: 400 }));
      }
    });

    req.on('error', (err) => reject(err));
  });
}

function sanitizeText(value, maxLength) {
  if (typeof value !== 'string') return '';
  return value.replace(/[\r\n\t]+/g, ' ').trim().slice(0, maxLength);
}

function sanitizeMultiline(value, maxLength) {
  if (typeof value !== 'string') return '';
  return value.replace(/\r\n/g, '\n').trim().slice(0, maxLength);
}

function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email) && email.length <= 254;
}

async function forwardInquiry({ name, email, company, engagement, focusAreas, notes, clientIp }) {
  const focusLine = focusAreas.length > 0 ? focusAreas.join(', ') : 'Full build-chain assessment';
  const subject = `[Website Inquiry] ${engagement} — ${name}${company ? ` (${company})` : ''}`;
  const textBody = [
    'New consultation inquiry submitted via website contact form:',
    '',
    `Name:            ${name}`,
    `Reply-To Email:  ${email}`,
    `Company / Role:  ${company || 'Not specified'}`,
    `Engagement:      ${engagement}`,
    `Focus Areas:     ${focusLine}`,
    `Submitted At:    ${new Date().toISOString()}`,
    `Source IP:       ${clientIp}`,
    '',
    'Project Context & Timeline:',
    '----------------------------------------------------------------',
    notes,
    '----------------------------------------------------------------',
  ].join('\n');

  if (EMAIL_TRANSPORT === 'ses' && sesClient) {
    const command = new SendEmailCommand({
      FromEmailAddress: CONTACT_FROM_EMAIL,
      Destination: {
        ToAddresses: [CONTACT_TO_EMAIL],
      },
      ReplyToAddresses: [email],
      Content: {
        Simple: {
          Subject: { Data: subject, Charset: 'UTF-8' },
          Body: { Text: { Data: textBody, Charset: 'UTF-8' } },
        },
      },
    });
    const result = await sesClient.send(command);
    console.log(JSON.stringify({
      level: 'info',
      event: 'contact_forwarded_ses',
      messageId: result.MessageId,
      to: CONTACT_TO_EMAIL,
      engagement,
    }));
    return { delivered: true, transport: 'ses', messageId: result.MessageId };
  }

  // Local / CI dev mode: emit structured log entry without external AWS calls
  console.log(JSON.stringify({
    level: 'info',
    event: 'contact_received_log_mode',
    to: CONTACT_TO_EMAIL,
    replyTo: email,
    subject,
    engagement,
    focusAreas,
  }));
  return { delivered: true, transport: 'log' };
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url || '/', `http://${HOST}:${PORT}`);

  if (req.method === 'GET' && url.pathname === '/api/health') {
    return sendJson(res, 200, {
      status: 'ready',
      service: 'contact-api',
      transport: EMAIL_TRANSPORT,
    });
  }

  if (req.method === 'POST' && url.pathname === '/api/contact') {
    const clientIp = getClientIp(req);
    if (isRateLimited(clientIp)) {
      return sendJson(res, 429, {
        error: 'Too many requests. Please wait a few minutes before submitting again.',
      });
    }

    let body;
    try {
      body = await readJsonBody(req);
    } catch (err) {
      return sendJson(res, err.statusCode || 400, { error: err.message });
    }

    // Silent honeypot check for automated bots
    if (typeof body.website === 'string' && body.website.trim().length > 0) {
      return sendJson(res, 200, { ok: true, message: 'Inquiry received.' });
    }

    const name = sanitizeText(body.name, 120);
    const email = sanitizeText(body.email, 254);
    const company = sanitizeText(body.company, 160);
    const engagement = sanitizeText(body.engagement, 120) || 'General Consulting Inquiry';
    const notes = sanitizeMultiline(body.notes, 4000);
    const focusAreas = Array.isArray(body.focusAreas)
      ? body.focusAreas.map((item) => sanitizeText(item, 80)).filter(Boolean).slice(0, 10)
      : [];

    if (!name || name.length < 2) {
      return sendJson(res, 400, { error: 'Please provide your name.' });
    }
    if (!isValidEmail(email)) {
      return sendJson(res, 400, { error: 'Please provide a valid email address so we can reply.' });
    }
    if (!notes || notes.length < 10) {
      return sendJson(res, 400, { error: 'Please share a brief description of your project or timeline.' });
    }

    try {
      await forwardInquiry({ name, email, company, engagement, focusAreas, notes, clientIp });
      return sendJson(res, 200, {
        ok: true,
        message: 'Mission brief received. We will follow up shortly.',
      });
    } catch (err) {
      console.error(JSON.stringify({
        level: 'error',
        event: 'contact_forward_failed',
        error: err?.message || String(err),
      }));
      return sendJson(res, 502, {
        error: 'Unable to deliver your request right now. Please try again in a moment.',
      });
    }
  }

  return sendJson(res, 404, { error: 'Not found' });
});

server.listen(PORT, HOST, () => {
  console.log(JSON.stringify({
    level: 'info',
    event: 'contact_api_listening',
    host: HOST,
    port: PORT,
    transport: EMAIL_TRANSPORT,
    target: CONTACT_TO_EMAIL,
  }));
});

function shutdown(signal) {
  console.log(JSON.stringify({ level: 'info', event: 'contact_api_shutdown', signal }));
  server.close(() => process.exit(0));
  setTimeout(() => process.exit(1), 5000).unref();
}

process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
