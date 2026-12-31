import { createSignal, Show, type Component } from 'solid-js';
import type { UpdatesDiagnosticsBridge, UpdatesDiagnosticsSnapshot } from './updatesTypes.js';

export interface UpdatesDiagnosticsPanelProps {
  bridge: UpdatesDiagnosticsBridge;
  initialSnapshot?: UpdatesDiagnosticsSnapshot | null;
  onOpenExternal?: (url: string) => void;
  class?: string;
}

/**
 * Standardized 3-card Settings -> Updates & Diagnostics panel.
 * Compatible with both Solid 1.9 and Solid 2.0 (avoids version-specific lifecycle hooks).
 */
export const UpdatesDiagnosticsPanel: Component<UpdatesDiagnosticsPanelProps> = (props) => {
  const [snap, setSnap] = createSignal<UpdatesDiagnosticsSnapshot | null>(
    props.initialSnapshot ?? null,
  );
  const [busy, setBusy] = createSignal(false);
  const [feedback, setFeedback] = createSignal<string | null>(null);
  const [loadedOnce, setLoadedOnce] = createSignal(false);

  const flash = (msg: string) => {
    setFeedback(msg);
    setTimeout(() => {
      if (feedback() === msg) setFeedback(null);
    }, 3500);
  };

  const refresh = async () => {
    try {
      const next = await props.bridge.getSnapshot();
      setSnap(next);
    } catch (err) {
      flash(`Failed to load diagnostics: ${err instanceof Error ? err.message : String(err)}`);
    }
  };

  if (!loadedOnce()) {
    setLoadedOnce(true);
    void refresh();
  }

  const handleCheck = async () => {
    setBusy(true);
    try {
      setSnap(await props.bridge.checkForUpdates());
    } finally {
      setBusy(false);
    }
  };

  const handleInstall = async () => {
    setBusy(true);
    try {
      setSnap(await props.bridge.installUpdate());
    } finally {
      setBusy(false);
    }
  };

  const handleCopy = async () => {
    const res = await props.bridge.copyDebugInfo();
    if (!res.copied && typeof navigator !== 'undefined' && navigator.clipboard?.writeText) {
      await navigator.clipboard.writeText(res.report);
    }
    flash('Copied redacted debug information to clipboard.');
  };

  const handleExport = async () => {
    const res = await props.bridge.exportDebugDump();
    flash(`Exported redacted debug dump to ${res.path}`);
  };

  const cardStyle =
    'border:1px solid var(--border,rgba(128,128,128,0.28));border-radius:12px;padding:16px;background:var(--card,transparent);';
  const badgeStyle =
    'display:inline-flex;align-items:center;padding:2px 8px;border-radius:9999px;font-size:12px;font-weight:600;border:1px solid var(--border,rgba(128,128,128,0.3));';
  const btnPrimary =
    'padding:6px 12px;border-radius:8px;font-size:13px;font-weight:600;cursor:pointer;background:var(--primary,#2563eb);color:var(--primary-foreground,#ffffff);border:none;';
  const btnSecondary =
    'padding:6px 12px;border-radius:8px;font-size:13px;font-weight:500;cursor:pointer;background:var(--secondary,rgba(128,128,128,0.14));color:var(--foreground,inherit);border:1px solid var(--border,rgba(128,128,128,0.28));';
  const monoStyle =
    'font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;font-size:12px;word-break:break-all;';

  return (
    <div
      class={props.class ?? 'configui-updates-diagnostics'}
      style="display:flex;flex-direction:column;gap:12px;color:var(--foreground,inherit);"
    >
      <Show when={feedback()}>
        {(msg) => (
          <div style="padding:8px 12px;border-radius:8px;font-size:13px;border:1px solid var(--border,rgba(128,128,128,0.35));background:var(--muted,rgba(128,128,128,0.12));">
            {msg()}
          </div>
        )}
      </Show>

      <Show
        when={snap()}
        fallback={<p style="font-size:13px;opacity:0.75;">Loading version &amp; diagnostics…</p>}
      >
        {(s) => (
          <>
            {/* Card 1: Version & Updates */}
            <section style={cardStyle} data-section="version-updates">
              <div style="display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin-bottom:8px;">
                <h3 style="margin:0;font-size:15px;font-weight:600;">Version &amp; Updates</h3>
                <span style={badgeStyle}>v{s().currentVersion}</span>
                <span style={badgeStyle}>build {s().buildId}</span>
                <span style={badgeStyle}>{s().storefrontName || s().installChannel}</span>
              </div>
              <p style="margin:0 0 10px 0;font-size:13px;opacity:0.85;">{s().statusMessage}</p>
              <Show when={!s().storeManaged}>
                <Show when={s().managedCommand}>
                  {(cmd) => (
                    <p style={`${monoStyle}margin:0 0 10px 0;opacity:0.8;`}>
                      Upgrade command: {cmd()}
                    </p>
                  )}
                </Show>
                <div style="display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin-bottom:10px;">
                  <button
                    type="button"
                    style={btnPrimary}
                    disabled={busy()}
                    onClick={() => void handleCheck()}
                  >
                    {busy() ? 'Checking…' : 'Check for updates'}
                  </button>
                  <Show when={s().canApply}>
                    <button
                      type="button"
                      style={btnSecondary}
                      disabled={busy()}
                      onClick={() => void handleInstall()}
                    >
                      Install update &amp; restart
                    </button>
                  </Show>
                  <Show when={s().releaseNotesUrl}>
                    {(url) => (
                      <button
                        type="button"
                        style={btnSecondary}
                        onClick={() => {
                          if (props.onOpenExternal) props.onOpenExternal(url());
                          else if (props.bridge.openExternal) void props.bridge.openExternal(url());
                          else if (typeof window !== 'undefined') window.open(url(), '_blank');
                        }}
                      >
                        View release
                      </button>
                    )}
                  </Show>
                </div>
                <label style="display:inline-flex;align-items:center;gap:8px;font-size:13px;cursor:pointer;">
                  <input
                    type="checkbox"
                    checked={s().autoCheckEnabled}
                    onChange={async (e) => {
                      setSnap(await props.bridge.setAutoCheck(e.currentTarget.checked));
                    }}
                  />
                  <span>Check for updates automatically on startup</span>
                </label>
              </Show>
            </section>

            {/* Card 2: Debug Information */}
            <section style={cardStyle} data-section="debug-information">
              <h3 style="margin:0 0 10px 0;font-size:15px;font-weight:600;">Debug Information</h3>
              <div style="display:grid;grid-template-columns:150px 1fr;gap:4px 12px;font-size:13px;margin-bottom:12px;">
                <strong>OS / Arch</strong>
                <span style={monoStyle}>{s().osVersion} ({s().triplet})</span>
                <strong>Toolkit</strong>
                <span style={monoStyle}>{s().toolkit}</span>
                <strong>Channel / Policy</strong>
                <span style={monoStyle}>{s().installChannel} / {s().updatePolicy}</span>
                <strong>Companion Daemon</strong>
                <span style={monoStyle}>{s().daemonStatus}</span>
                <Show when={!s().storeManaged && s().watchStatus}>
                  {(ws) => (
                    <>
                      <strong>Update Watch</strong>
                      <span style={monoStyle}>{ws()}</span>
                    </>
                  )}
                </Show>
                <Show when={!s().storeManaged && s().wingetPublishedVersion}>
                  {(wv) => (
                    <>
                      <strong>WinGet Published</strong>
                      <span style={monoStyle}>v{wv()}</span>
                    </>
                  )}
                </Show>
                <strong>Config Dir</strong>
                <span style={monoStyle}>{s().configDir}</span>
              </div>
              <div style="display:flex;flex-wrap:wrap;gap:8px;">
                <button type="button" style={btnSecondary} onClick={() => void handleCopy()}>
                  Copy debug info
                </button>
                <button type="button" style={btnSecondary} onClick={() => void handleExport()}>
                  Export debug dump…
                </button>
              </div>
            </section>

            {/* Card 3: Application Logs */}
            <section style={cardStyle} data-section="application-logs">
              <h3 style="margin:0 0 10px 0;font-size:15px;font-weight:600;">Application Logs</h3>
              <div style="display:grid;grid-template-columns:150px 1fr;gap:4px 12px;font-size:13px;margin-bottom:12px;">
                <strong>Active Log File</strong>
                <span style={monoStyle}>{s().logFilePath}</span>
                <strong>Logs Folder</strong>
                <span style={monoStyle}>{s().logsDir}</span>
              </div>
              <div style="display:flex;flex-wrap:wrap;gap:8px;margin-bottom:10px;">
                <button
                  type="button"
                  style={btnSecondary}
                  onClick={() => void props.bridge.openLogFile()}
                >
                  Open log file
                </button>
                <button
                  type="button"
                  style={btnSecondary}
                  onClick={() => void props.bridge.openLogsFolder()}
                >
                  Open logs folder
                </button>
              </div>
              <label style="display:inline-flex;align-items:center;gap:8px;font-size:13px;cursor:pointer;">
                <input
                  type="checkbox"
                  checked={s().verboseLogging}
                  onChange={async (e) => {
                    setSnap(await props.bridge.setVerboseLogging(e.currentTarget.checked));
                  }}
                />
                <span>Debug logging (verbose)</span>
              </label>
            </section>
          </>
        )}
      </Show>
    </div>
  );
};
