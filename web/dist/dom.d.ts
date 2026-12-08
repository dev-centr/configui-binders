import type { UpdatesDiagnosticsBridge } from './updatesTypes.js';
export interface MountUpdatesDiagnosticsOptions {
    bridge: UpdatesDiagnosticsBridge;
    onOpenExternal?: (url: string) => void;
}
/**
 * Framework-agnostic DOM renderer for plain Electron / Vite / HTML apps.
 * Automatically respects CSS custom properties (--card, --border, --foreground, --primary) and dark mode.
 */
export declare function mountUpdatesDiagnosticsPanel(container: HTMLElement, options: MountUpdatesDiagnosticsOptions): () => void;
