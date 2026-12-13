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
const SETTLE_MS = 2500;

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

function startStaticServer() {
  const server = createServer((req, res) => {
    const urlPath = (req.url ?? '/').split('?')[0];
    if (urlPath !== BASE_PATH && !urlPath.startsWith(`${BASE_PATH}/`)) {
      res.writeHead(404);
      res.end('Not Found');
      return;
    }
    let rel = urlPath.slice(BASE_PATH.length);
    if (rel === '' || rel === '/') rel = '/index.html';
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

async function waitForFlutterRender(cdp, timeoutMs = 30000) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    const evalRes = await cdp.send('Runtime.evaluate', {
      expression:
        'Boolean(document.querySelector("flutter-view, flt-glass-pane"))',
      returnByValue: true,
    });
    if (evalRes?.result?.value === true) {
      // Allow a brief settle window for initial asset/WASM/worker requests.
      await new Promise((r) => setTimeout(r, SETTLE_MS));
      return;
    }
    await new Promise((r) => setTimeout(r, 250));
  }
  throw new Error('Timed out waiting for Flutter Web root element to render');
}

async function verifyInBrowser(chromePath, port) {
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
    const cdpPort = await new Promise((resolvePromise, rejectPromise) => {
      const timer = setTimeout(
        () => rejectPromise(new Error('Timed out waiting for Chrome DevTools port')),
        15000,
      );
      chrome.stderr.on('data', (chunk) => {
        const match = String(chunk).match(/ws:\/\/127\.0\.0\.1:(\d+)\//);
        if (match) {
          clearTimeout(timer);
          resolvePromise(Number(match[1]));
        }
      });
      chrome.on('exit', (code) => {
        clearTimeout(timer);
        rejectPromise(new Error(`Chrome exited early with code ${code}`));
      });
    });

    const targetsRes = await fetch(`http://127.0.0.1:${cdpPort}/json/list`);
    const targets = await targetsRes.json();
    const pageTarget = targets.find((t) => t.type === 'page') ?? targets[0];
    if (!pageTarget?.webSocketDebuggerUrl) {
      throw new Error('No Chrome page target found');
    }

    const cdp = new CdpClient(pageTarget.webSocketDebuggerUrl);
    await cdp.connect();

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

    const targetUrl = `http://127.0.0.1:${port}${BASE_PATH}/`;
    await cdp.send('Page.navigate', { url: targetUrl });
    await waitForFlutterRender(cdp);

    // Verify reload under the subpath works without 404s or runtime errors.
    await cdp.send('Page.reload', { ignoreCache: false });
    await waitForFlutterRender(cdp);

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
    chrome.kill('SIGKILL');
    rmSync(userDataDir, { recursive: true, force: true });
  }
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
  } finally {
    server.close();
  }
}

main().catch((err) => {
  console.error(`ERROR: ${err.message}`);
  process.exit(1);
});
