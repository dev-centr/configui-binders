import { mountUpdatesDiagnosticsPanel } from './dom.js';
/**
 * Create a React component wrapping the standardized Updates & Diagnostics layout
 * without requiring JSX compilation conflicts inside the Solid package.
 */
export function createReactUpdatesDiagnosticsPanel(React) {
    return function UpdatesDiagnosticsReactPanel(props) {
        const hostRef = React.useRef(null);
        React.useEffect(() => {
            const el = hostRef.current;
            if (!el)
                return;
            return mountUpdatesDiagnosticsPanel(el, {
                bridge: props.bridge,
                onOpenExternal: props.onOpenExternal,
            });
        }, [props.bridge]);
        return React.createElement('div', { ref: hostRef, className: props.className });
    };
}
