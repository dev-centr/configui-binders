/**
 * Framework-agnostic DOM renderer for plain Electron / Vite / HTML apps.
 * Automatically respects CSS custom properties (--card, --border, --foreground, --primary) and dark mode.
 */
export function mountUpdatesDiagnosticsPanel(container, options) {
    let disposed = false;
    let busy = false;
    let feedback = null;
    let snap = null;
    const escapeHtml = (s) => s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
    const render = () => {
        if (disposed)
            return;
        if (!snap) {
            container.innerHTML = '<p style="font-size:13px;opacity:0.75;">Loading version &amp; diagnostics…</p>';
            return;
        }
        container.innerHTML = `
      <div class="configui-updates-diagnostics" style="display:flex;flex-direction:column;gap:12px;color:var(--foreground,inherit);">
        ${feedback
            ? `<div style="padding:8px 12px;border-radius:8px;font-size:13px;border:1px solid var(--border,rgba(128,128,128,0.35));background:var(--muted,rgba(128,128,128,0.12));">${escapeHtml(feedback)}</div>`
            : ''}
        <section style="border:1px solid var(--border,rgba(128,128,128,0.28));border-radius:12px;padding:16px;background:var(--card,transparent);">
          <div style="display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin-bottom:8px;">
            <h3 style="margin:0;font-size:15px;font-weight:600;">Version &amp; Updates</h3>
            <span style="padding:2px 8px;border-radius:9999px;font-size:12px;font-weight:600;border:1px solid var(--border,rgba(128,128,128,0.3));">v${escapeHtml(snap.currentVersion)}</span>
            <span style="padding:2px 8px;border-radius:9999px;font-size:12px;font-weight:600;border:1px solid var(--border,rgba(128,128,128,0.3));">build ${escapeHtml(snap.buildId)}</span>
            <span style="padding:2px 8px;border-radius:9999px;font-size:12px;font-weight:600;border:1px solid var(--border,rgba(128,128,128,0.3));">${escapeHtml(String(snap.storefrontName || snap.installChannel))}</span>
          </div>
          <p style="margin:0 0 10px 0;font-size:13px;opacity:0.85;">${escapeHtml(snap.statusMessage)}</p>
          ${snap.storeManaged
            ? ''
            : `
          ${snap.managedCommand ? `<p style="font-family:monospace;font-size:12px;margin:0 0 10px 0;">Upgrade command: ${escapeHtml(snap.managedCommand)}</p>` : ''}
          <div style="display:flex;flex-wrap:wrap;gap:8px;margin-bottom:10px;">
            <button data-act="check" ${busy ? 'disabled' : ''} style="padding:6px 12px;border-radius:8px;font-size:13px;font-weight:600;cursor:pointer;background:var(--primary,#2563eb);color:#fff;border:none;">${busy ? 'Checking…' : 'Check for updates'}</button>
            ${snap.canApply ? `<button data-act="install" ${busy ? 'disabled' : ''} style="padding:6px 12px;border-radius:8px;font-size:13px;cursor:pointer;">Install update &amp; restart</button>` : ''}
            ${snap.releaseNotesUrl ? `<button data-act="notes" style="padding:6px 12px;border-radius:8px;font-size:13px;cursor:pointer;">View release</button>` : ''}
          </div>
          <label style="display:inline-flex;align-items:center;gap:8px;font-size:13px;cursor:pointer;">
            <input data-act="autocheck" type="checkbox" ${snap.autoCheckEnabled ? 'checked' : ''} />
            <span>Check for updates automatically on startup</span>
          </label>`}
        </section>

        <section style="border:1px solid var(--border,rgba(128,128,128,0.28));border-radius:12px;padding:16px;background:var(--card,transparent);">
          <h3 style="margin:0 0 10px 0;font-size:15px;font-weight:600;">Debug Information</h3>
          <div style="display:grid;grid-template-columns:150px 1fr;gap:4px 12px;font-size:13px;margin-bottom:12px;">
            <strong>OS / Arch</strong><span style="font-family:monospace;font-size:12px;">${escapeHtml(snap.osVersion)} (${escapeHtml(snap.triplet)})</span>
            <strong>Toolkit</strong><span style="font-family:monospace;font-size:12px;">${escapeHtml(snap.toolkit)}</span>
            <strong>Channel / Policy</strong><span style="font-family:monospace;font-size:12px;">${escapeHtml(String(snap.installChannel))} / ${escapeHtml(String(snap.updatePolicy))}</span>
            <strong>Companion Daemon</strong><span style="font-family:monospace;font-size:12px;">${escapeHtml(snap.daemonStatus)}</span>
            ${!snap.storeManaged && snap.watchStatus ? `<strong>Update Watch</strong><span style="font-family:monospace;font-size:12px;">${escapeHtml(snap.watchStatus)}</span>` : ''}
            ${!snap.storeManaged && snap.wingetPublishedVersion ? `<strong>WinGet Published</strong><span style="font-family:monospace;font-size:12px;">v${escapeHtml(snap.wingetPublishedVersion)}</span>` : ''}
            <strong>Config Dir</strong><span style="font-family:monospace;font-size:12px;word-break:break-all;">${escapeHtml(snap.configDir)}</span>
          </div>
          <div style="display:flex;flex-wrap:wrap;gap:8px;">
            <button data-act="copy" style="padding:6px 12px;border-radius:8px;font-size:13px;cursor:pointer;">Copy debug info</button>
            <button data-act="export" style="padding:6px 12px;border-radius:8px;font-size:13px;cursor:pointer;">Export debug dump…</button>
          </div>
        </section>

        <section style="border:1px solid var(--border,rgba(128,128,128,0.28));border-radius:12px;padding:16px;background:var(--card,transparent);">
          <h3 style="margin:0 0 10px 0;font-size:15px;font-weight:600;">Application Logs</h3>
          <div style="display:grid;grid-template-columns:150px 1fr;gap:4px 12px;font-size:13px;margin-bottom:12px;">
            <strong>Active Log File</strong><span style="font-family:monospace;font-size:12px;word-break:break-all;">${escapeHtml(snap.logFilePath)}</span>
            <strong>Logs Folder</strong><span style="font-family:monospace;font-size:12px;word-break:break-all;">${escapeHtml(snap.logsDir)}</span>
          </div>
          <div style="display:flex;flex-wrap:wrap;gap:8px;margin-bottom:10px;">
            <button data-act="open-log" style="padding:6px 12px;border-radius:8px;font-size:13px;cursor:pointer;">Open log file</button>
            <button data-act="open-folder" style="padding:6px 12px;border-radius:8px;font-size:13px;cursor:pointer;">Open logs folder</button>
          </div>
          <label style="display:inline-flex;align-items:center;gap:8px;font-size:13px;cursor:pointer;">
            <input data-act="verbose" type="checkbox" ${snap.verboseLogging ? 'checked' : ''} />
            <span>Debug logging (verbose)</span>
          </label>
        </section>
      </div>
    `;
        container.querySelector('[data-act="check"]')?.addEventListener('click', async () => {
            busy = true;
            render();
            try {
                snap = await options.bridge.checkForUpdates();
            }
            finally {
                busy = false;
                render();
            }
        });
        container.querySelector('[data-act="install"]')?.addEventListener('click', async () => {
            busy = true;
            render();
            try {
                snap = await options.bridge.installUpdate();
            }
            finally {
                busy = false;
                render();
            }
        });
        container.querySelector('[data-act="notes"]')?.addEventListener('click', () => {
            const url = snap?.releaseNotesUrl;
            if (!url)
                return;
            if (options.onOpenExternal)
                options.onOpenExternal(url);
            else if (options.bridge.openExternal)
                void options.bridge.openExternal(url);
            else
                window.open(url, '_blank');
        });
        container.querySelector('[data-act="copy"]')?.addEventListener('click', async () => {
            const res = await options.bridge.copyDebugInfo();
            if (!res.copied && navigator.clipboard?.writeText) {
                await navigator.clipboard.writeText(res.report);
            }
            feedback = 'Copied redacted debug information to clipboard.';
            render();
        });
        container.querySelector('[data-act="export"]')?.addEventListener('click', async () => {
            const res = await options.bridge.exportDebugDump();
            feedback = `Exported redacted debug dump to ${res.path}`;
            render();
        });
        container.querySelector('[data-act="open-log"]')?.addEventListener('click', () => {
            void options.bridge.openLogFile();
        });
        container.querySelector('[data-act="open-folder"]')?.addEventListener('click', () => {
            void options.bridge.openLogsFolder();
        });
        container.querySelector('[data-act="autocheck"]')?.addEventListener('change', async (e) => {
            const cb = e.currentTarget;
            snap = await options.bridge.setAutoCheck(cb.checked);
            render();
        });
        container.querySelector('[data-act="verbose"]')?.addEventListener('change', async (e) => {
            const cb = e.currentTarget;
            snap = await options.bridge.setVerboseLogging(cb.checked);
            render();
        });
    };
    render();
    void options.bridge.getSnapshot().then((next) => {
        snap = next;
        render();
    });
    return () => {
        disposed = true;
    };
}
