import type { UpdatesDiagnosticsBridge } from './updatesTypes.js';
export interface ReactLike {
    createElement(type: unknown, props?: Record<string, unknown> | null, ...children: unknown[]): unknown;
    useEffect(effect: () => void | (() => void), deps?: unknown[]): void;
    useRef<T>(initial: T): {
        current: T;
    };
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
export declare function createReactUpdatesDiagnosticsPanel(React: ReactLike): (props: ReactUpdatesDiagnosticsProps) => unknown;
