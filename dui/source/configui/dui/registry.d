/**
 * Schema extension registry for custom UniConfig UI components (`x-uniconfig-widget`).
 *
 * Applications register custom DUI widget builders (e.g. `RenderingSettingsCard`,
 * live font installer, workspace root picker) so `buildConfigForm` renders them inline
 * while keeping unknown custom widget ids gracefully falling back to standard controls.
 */
module configui.dui.registry;

import dew : Widget;
import uniconfig.core.form_model : FormRow;

alias CustomWidgetFactory = Widget delegate(FormRow row, void delegate() @trusted onDirty) @trusted;

final class CustomWidgetRegistry
{
    private CustomWidgetFactory[string] _factories;

    void register(string widgetId, CustomWidgetFactory fn) @trusted
    {
        if (!widgetId.length || fn is null)
            return;
        _factories[widgetId] = fn;
    }

    void unregister(string widgetId) @trusted
    {
        _factories.remove(widgetId);
    }

    CustomWidgetFactory lookup(string widgetId) const @trusted
    {
        if (!widgetId.length)
            return null;
        if (auto p = widgetId in _factories)
            return *p;
        return null;
    }

    bool has(string widgetId) const @trusted
    {
        return lookup(widgetId) !is null;
    }
}
