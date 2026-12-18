export type { ConfigDocumentJson, FormControlKind, FormRowJson } from './types.js';
export type {
  InstallChannel,
  UpdatePolicy,
  UpdateStatus,
  UpdatesDiagnosticsBridge,
  UpdatesDiagnosticsSnapshot,
} from './updatesTypes.js';

/**
 * Host apps fetch merged JSON from `uniconfig dump` or WASM uniconfig-core later.
 * Next.js: import from `@devcentr/configui-web/solid` inside a client component.
 */
export const PACKAGE = '@devcentr/configui-web';
