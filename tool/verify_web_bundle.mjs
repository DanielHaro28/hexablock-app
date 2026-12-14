#!/usr/bin/env node
// Verifies the compiled Flutter Web bundle (`app/build/web`) under the
// `/hexablock-app/` subpath (WEB-03): checks required files, serves them
// strictly under `/hexablock-app/`, and (when Chrome/Chromium is available or
// `--require-browser` is passed) opens the app in headless Chrome, checks for
// 404s or uncaught runtime errors, and repeats after a page reload.

import { execFileSync, spawn } from 'node:child_process';
import { existsSync, mkdtempSync, readFileSync, rmSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { extname, join, resolve, sep } from 'node:path';

const BASE_PATH = '/hexablock-app';
const BUNDLE_DIR = resolve('app/build/web');
const REQUIRE_BROWSER = process.argv.includes('--require-browser');
const SETTLE_MS = 500;
const HOME_TIMEOUT_MS = 30000;
const DRIFT_FAILURE_TIMEOUT_MS = 15000;
const CHROME_START_TIMEOUT_MS = 30000;
const POLL_MS = 100;

/**
 * A failure to start, reach or stop the browser, as opposed to a failure of
 * the app under test. The controlled Drift failure only accepts the latter.
 */
class BrowserSetupError extends Error {}

const HOME_SHOP_LABELS = new Set(['Shop', 'Tienda']);
const HOME_SETTINGS_LABELS = new Set(['Settings', 'Ajustes']);
const HOME_LEADERBOARD_LABELS = new Set(['Leaderboard', 'Clasificación']);
const RECOVERY_ERROR_LABELS = new Set([
  'Play without saving',
  'Jugar sin guardar',
  'We couldn’t read your progress',
  'No pudimos leer tu progreso',
]);

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.wasm': 'application/wasm',
  '.css': 'text/css; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.webp': 'image/webp',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.ogg': 'audio/ogg',
  '.mp3': 'audio/mpeg',
  '.wav': 'audio/wav',
};

const REQUIRED_FILES = [
  'index.html',
  'flutter_bootstrap.js',
  'main.dart.js',
  'sqlite3.wasm',
  'drift_worker.js',
  'manifest.json',
];

function assertBundleFiles() {
  if (!existsSync(BUNDLE_DIR)) {
    throw new Error(`Web bundle directory not found: ${BUNDLE_DIR}`);
  }
  for (const rel of REQUIRED_FILES) {
    const full = join(BUNDLE_DIR, rel);
    if (!existsSync(full) || !statSync(full).isFile()) {
      throw new Error(`Missing required web bundle file: ${rel}`);
    }
  }
  const indexHtml = readFileSync(join(BUNDLE_DIR, 'index.html'), 'utf8');
  if (!indexHtml.includes(`<base href="${BASE_PATH}/">`)) {
    throw new Error(`index.html does not contain <base href="${BASE_PATH}/">`);
  }
}

function startStaticServer({ failDrift = false } = {}) {
  const server = createServer((req, res) => {
    const urlPath = (req.url ?? '/').split('?')[0];
    if (urlPath !== BASE_PATH && !urlPath.startsWith(`${BASE_PATH}/`)) {
      res.writeHead(404);
      res.end('Not Found');
      return;
    }
    let rel = urlPath.slice(BASE_PATH.length);
    if (rel === '' || rel === '/') rel = '/index.html';
    if (failDrift && rel === '/drift_worker.js') {
      res.writeHead(200, { 'content-type': 'application/javascript; charset=utf-8' });
      res.end('/* Simulated Drift worker failure */\nself.close();\n');
      return;
    }
    const filePath = resolve(BUNDLE_DIR, `.${rel}`);
    if (!filePath.startsWith(`${BUNDLE_DIR}${sep}`)) {
      res.writeHead(403);
      res.end('Forbidden');
      return;
    }
    if (!existsSync(filePath) || !statSync(filePath).isFile()) {
      res.writeHead(404);
      res.end('Not Found');
      return;
    }
    const ext = extname(filePath).toLowerCase();
    res.writeHead(200, {
      'content-type': MIME_TYPES[ext] ?? 'application/octet-stream',
    });
    res.end(readFileSync(filePath));
  });

  return new Promise((resolvePromise) => {
    server.listen(0, '127.0.0.1', () => {
      const address = server.address();
      resolvePromise({ server, port: address.port });
    });
  });
}

async function verifyHttpAssets(port) {
  const baseUrl = `http://127.0.0.1:${port}${BASE_PATH}`;
  for (const rel of REQUIRED_FILES) {
    const res = await fetch(`${baseUrl}/${rel}`);
    if (res.status !== 200) {
      throw new Error(`HTTP ${res.status} for ${BASE_PATH}/${rel}`);
    }
  }
  const rootRes = await fetch(`http://127.0.0.1:${port}/`);
  if (rootRes.status !== 404) {
    throw new Error(`Expected 404 outside ${BASE_PATH}, got ${rootRes.status}`);
  }
}

function findChromeBinary() {
  if (process.env.CHROME_BIN && existsSync(process.env.CHROME_BIN)) {
    return process.env.CHROME_BIN;
  }
  for (const candidate of ['google-chrome', 'chromium', 'chromium-browser']) {
    try {
      const path = execFileSync('which', [candidate], { encoding: 'utf8' }).trim();
      if (path) return path;
    } catch {
      // Try next candidate.
    }
  }
  return null;
}

class CdpClient {
  constructor(wsUrl) {
    this._ws = new WebSocket(wsUrl);
    this._nextId = 1;
    this._pending = new Map();
    this._listeners = new Map();
  }

  async connect() {
    await new Promise((resolvePromise, rejectPromise) => {
      this._ws.addEventListener('open', resolvePromise, { once: true });
      this._ws.addEventListener('error', rejectPromise, { once: true });
    });
    this._ws.addEventListener('message', (event) => {
      const msg = JSON.parse(String(event.data));
      if (msg.id !== undefined) {
        const pending = this._pending.get(msg.id);
        if (!pending) return;
        this._pending.delete(msg.id);
        if (msg.error) pending.reject(new Error(msg.error.message));
        else pending.resolve(msg.result);
      } else if (msg.method) {
        const handlers = this._listeners.get(msg.method) ?? [];
        for (const handler of handlers) handler(msg.params);
      }
    });
  }

  on(method, handler) {
    const list = this._listeners.get(method) ?? [];
    list.push(handler);
    this._listeners.set(method, list);
  }

  send(method, params = {}) {
    const id = this._nextId++;
    return new Promise((resolvePromise, rejectPromise) => {
      this._pending.set(id, { resolve: resolvePromise, reject: rejectPromise });
      this._ws.send(JSON.stringify({ id, method, params }));
    });
  }

  close() {
    this._ws.close();
  }
}

const READ_SEMANTICS_EXPR = `(() => {
  const roots = [
    document,
    document.querySelector('flutter-view')?.shadowRoot,
    document.querySelector('flt-glass-pane')?.shadowRoot,
  ].filter(Boolean);
  for (const root of roots) {
    const placeholder = root.querySelector('flt-semantics-placeholder');
    if (placeholder) placeholder.click();
  }
  const labels = [];
  for (const root of roots) {
    for (const el of root.querySelectorAll('flt-semantics, [aria-label]')) {
      const aria = el.getAttribute('aria-label');
      if (aria && aria.trim()) labels.push(aria.trim());
      const text = el.textContent;
      if (text && text.trim()) labels.push(text.trim());
    }
  }
  return labels;
})()`;

async function waitForHomeScreen(cdp, timeoutMs = HOME_TIMEOUT_MS) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    const evalRes = await cdp.send('Runtime.evaluate', {
      expression: READ_SEMANTICS_EXPR,
      returnByValue: true,
    });
    const labels = Array.isArray(evalRes?.result?.value)
      ? evalRes.result.value
      : [];
    if (labels.some((label) => RECOVERY_ERROR_LABELS.has(label))) {
      throw new Error('Boot failed: recovery screen shown instead of Home');
    }
    const hasShop = labels.some((label) => HOME_SHOP_LABELS.has(label));
    const hasSettings = labels.some((label) => HOME_SETTINGS_LABELS.has(label));
    const hasLeaderboard = labels.some((label) =>
      HOME_LEADERBOARD_LABELS.has(label),
    );
    if ((hasShop && hasSettings) || hasLeaderboard) {
      await new Promise((r) => setTimeout(r, SETTLE_MS));
      return;
    }
    await new Promise((r) => setTimeout(r, 250));
  }
  throw new Error('Timed out waiting for Home screen semantics');
}

async function waitForNewDocument(cdp, previousToken, timeoutMs = 15000) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    try {
      const evalRes = await cdp.send('Runtime.evaluate', {
        expression: `({ token: window.__hexablockVerifyToken ?? null, ready: document.readyState })`,
        returnByValue: true,
      });
      const val = evalRes?.result?.value;
      if (val && val.token !== previousToken) {
        return;
      }
    } catch {
      // Execution context destroyed during navigation; retry until new document is ready.
    }
    await new Promise((r) => setTimeout(r, 100));
  }
  throw new Error('Page.reload did not create a new document');
}

async function verifyInBrowser(
  chromePath,
  port,
  { homeTimeoutMs = HOME_TIMEOUT_MS } = {},
) {
  const userDataDir = mkdtempSync(join(tmpdir(), 'hexablock-chrome-'));
  const chrome = spawn(
    chromePath,
    [
      '--headless=new',
      '--no-sandbox',
      '--disable-gpu',
      '--remote-debugging-port=0',
      `--user-data-dir=${userDataDir}`,
      'about:blank',
    ],
    { stdio: ['ignore', 'ignore', 'pipe'] },
  );

  try {
    const cdp = await connectToPage(chrome, userDataDir);

    const badResponses = [];
    const runtimeErrors = [];
    const seenUrls = new Set();

    cdp.on('Network.responseReceived', (params) => {
      const { url, status } = params.response;
      seenUrls.add(url);
      if (status >= 400) badResponses.push(`${status} ${url}`);
    });
    cdp.on('Network.loadingFailed', (params) => {
      if (!params.canceled) {
        runtimeErrors.push(`Network failed: ${params.errorText} (${params.type})`);
      }
    });
    cdp.on('Runtime.exceptionThrown', (params) => {
      const details = params.exceptionDetails;
      runtimeErrors.push(details?.exception?.description ?? details?.text ?? 'Unknown JS error');
    });

    await cdp.send('Page.enable');
    await cdp.send('Network.enable');
    await cdp.send('Runtime.enable');
    await cdp.send('Accessibility.enable');

    const targetUrl = `http://127.0.0.1:${port}${BASE_PATH}/`;
    await cdp.send('Page.navigate', { url: targetUrl });
    await waitForHomeScreen(cdp, homeTimeoutMs);

    // Mark the current document so we can confirm Page.reload creates a new one.
    const reloadToken = `doc-${Date.now()}`;
    await cdp.send('Runtime.evaluate', {
      expression: `window.__hexablockVerifyToken = ${JSON.stringify(reloadToken)};`,
    });

    // Verify reload under the subpath creates a new document and reaches Home without errors.
    await cdp.send('Page.reload', { ignoreCache: false });
    await waitForNewDocument(cdp, reloadToken);
    await waitForHomeScreen(cdp, homeTimeoutMs);

    cdp.close();

    if (badResponses.length > 0) {
      throw new Error(`HTTP >= 400 responses:\n  ${badResponses.join('\n  ')}`);
    }
    if (runtimeErrors.length > 0) {
      throw new Error(`Runtime/network errors:\n  ${runtimeErrors.join('\n  ')}`);
    }
    const sawBootstrap = [...seenUrls].some((u) => u.includes('flutter_bootstrap.js'));
    if (!sawBootstrap) {
      throw new Error('Did not observe flutter_bootstrap.js over HTTP');
    }
    console.log(
      `OK: Browser verified ${BASE_PATH}/ + reload (${seenUrls.size} unique URLs, 0 errors)`,
    );
  } finally {
    await stopChrome(chrome, userDataDir);
  }
}

/**
 * The DevTools port Chrome reports, read from its whole stderr (a line can
 * arrive split in two chunks) or from the `DevToolsActivePort` file it writes
 * in its profile, whichever comes first.
 */
function waitForDevToolsPort(chrome, userDataDir) {
  return new Promise((resolvePromise, rejectPromise) => {
    let stderr = '';
    const portFile = join(userDataDir, 'DevToolsActivePort');
    const finish = (settle) => {
      clearTimeout(timer);
      clearInterval(poll);
      chrome.stderr.off('data', onData);
      chrome.off('exit', onExit);
      settle();
    };
    const onData = (chunk) => {
      stderr += String(chunk);
      const match = stderr.match(/ws:\/\/127\.0\.0\.1:(\d+)\//);
      if (match) finish(() => resolvePromise(Number(match[1])));
    };
    const onExit = (code, signal) =>
      finish(() =>
        rejectPromise(
          new BrowserSetupError(
            `Chrome exited early with code ${code ?? signal}`,
          ),
        ),
      );
    const timer = setTimeout(
      () =>
        finish(() =>
          rejectPromise(
            new BrowserSetupError('Timed out waiting for Chrome DevTools port'),
          ),
        ),
      CHROME_START_TIMEOUT_MS,
    );
    const poll = setInterval(() => {
      if (!existsSync(portFile)) return;
      const port = Number(readFileSync(portFile, 'utf8').split('\n')[0]);
      if (port > 0) finish(() => resolvePromise(port));
    }, POLL_MS);
    chrome.stderr.on('data', onData);
    chrome.on('exit', onExit);
  });
}

/** A DevTools connection to Chrome's page, or a {@link BrowserSetupError}. */
async function connectToPage(chrome, userDataDir) {
  const cdpPort = await waitForDevToolsPort(chrome, userDataDir);
  try {
    const targetsRes = await fetch(`http://127.0.0.1:${cdpPort}/json/list`);
    const targets = await targetsRes.json();
    const pageTarget = targets.find((t) => t.type === 'page') ?? targets[0];
    if (!pageTarget?.webSocketDebuggerUrl) {
      throw new Error('No Chrome page target found');
    }
    const cdp = new CdpClient(pageTarget.webSocketDebuggerUrl);
    await cdp.connect();
    return cdp;
  } catch (err) {
    throw new BrowserSetupError(`Could not connect to Chrome: ${err.message}`);
  }
}

/**
 * Stops Chrome and removes its profile. Chrome's helper processes can still
 * write to the profile for a moment after the browser process exits, so the
 * removal retries on ENOTEMPTY and EBUSY instead of failing a passing check.
 */
async function stopChrome(chrome, userDataDir) {
  if (chrome.exitCode === null && chrome.signalCode === null) {
    const exited = new Promise((r) => chrome.once('exit', r));
    chrome.kill('SIGKILL');
    await exited;
  }
  try {
    rmSync(userDataDir, {
      recursive: true,
      force: true,
      maxRetries: 10,
      retryDelay: 200,
    });
  } catch (err) {
    throw new BrowserSetupError(
      `Could not remove the Chrome profile: ${err.message}`,
    );
  }
}

async function verifyDriftFailureFailsCheck(chromePath) {
  const { server, port } = await startStaticServer({ failDrift: true });
  try {
    await verifyInBrowser(chromePath, port, {
      homeTimeoutMs: DRIFT_FAILURE_TIMEOUT_MS,
    });
  } catch (err) {
    // A browser that never started proves nothing about the app.
    if (err instanceof BrowserSetupError) throw err;
    console.log(`OK: Controlled Drift failure rejected (${err.message})`);
    return;
  } finally {
    server.close();
  }
  throw new Error(
    'Controlled Drift failure unexpectedly passed browser verification',
  );
}

async function main() {
  assertBundleFiles();
  const { server, port } = await startStaticServer();
  try {
    await verifyHttpAssets(port);
    console.log(`OK: Required web bundle assets served under ${BASE_PATH}/`);
    const chromePath = findChromeBinary();
    if (!chromePath) {
      if (REQUIRE_BROWSER) {
        throw new Error('No Chrome/Chromium binary found (--require-browser set)');
      }
      console.log('SKIP: Chrome/Chromium not found; skipped headless browser check');
      return;
    }
    await verifyInBrowser(chromePath, port);
    await verifyDriftFailureFailsCheck(chromePath);
  } finally {
    server.close();
  }
}

main().catch((err) => {
  console.error(`ERROR: ${err.message}`);
  process.exit(1);
});
