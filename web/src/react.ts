import type { UpdatesDiagnosticsBridge } from './updatesTypes.js';
import { mountUpdatesDiagnosticsPanel } from './dom.js';

export interface ReactLike {
  createElement(type: unknown, props?: Record<string, unknown> | null, ...children: unknown[]): unknown;
  useEffect(effect: () => void | (() => void), deps?: unknown[]): void;
  useRef<T>(initial: T): { current: T };
}

export interface ReactUpdatesDiagnosticsProps {
  bridge: UpdatesDiagnosticsBridge;
  onOpenExternal?: (url: string) => void;
  className?: string;
}

/**
 * Create a React component wrapping the standardized Updates & Diagnostics layout
 * without requiring JSX compilation conflicts inside the Solid package.
 */
export function createReactUpdatesDiagnosticsPanel(React: ReactLike) {
  return function UpdatesDiagnosticsReactPanel(props: ReactUpdatesDiagnosticsProps) {
    const hostRef = React.useRef<HTMLElement | null>(null);
    React.useEffect(() => {
      const el = hostRef.current;
      if (!el) return;
      return mountUpdatesDiagnosticsPanel(el, {
        bridge: props.bridge,
        onOpenExternal: props.onOpenExternal,
      });
    }, [props.bridge]);
    return React.createElement('div', { ref: hostRef, className: props.className });
  };
}
