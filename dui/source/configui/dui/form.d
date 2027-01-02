module configui.dui.form;

import configui.dui.registry : CustomWidgetRegistry;
import dew;
import dui.controls.button : StyledButton;
import dui.controls.text : boundTextField;
import dui.controls.toggle : SwitchControl;
import dui.display.badge : Badge, BadgeVariant;
import dui.display.text : Label;
import dui.theme : ButtonVariant, LabelStyle;
import dui.state : State;
import dui.theme_paint : hintSurface, SurfaceRole;
import std.algorithm : canFind, clamp;
import std.conv : to;
import std.format : format;
import std.math : isNaN;
import std.string : strip, toLower;
import uniconfig.core;

/// Invalid-config notice shown inline beneath a setting row (mirrors `ConfigFieldIssue` / `ConfigFieldError`).
struct ConfigFormFieldError
{
    string filePath;
    string fieldPath;
    uint lineNumber;
    uint columnNumber;
    string code;
    string message;
    string rawLine;
    string severity = "error";
}

/// Options controlling `buildConfigForm` layout, filtering, validation errors, and custom widget extensions.
struct ConfigFormOptions
{
    /// Optional case-insensitive filter matching field label, key, description, or group.
    string filterQuery;
    /// Optional group filter matching `x-uniconfig-group` (case-insensitive).
    string groupFilter;
    /// Optional registry mapping `x-uniconfig-widget` ids to custom DUI builders.
    CustomWidgetRegistry customWidgets;
    /// Optional folder/file picker hook for `FormControlKind.path` rows.
    string delegate(string currentPath, string title) @trusted onBrowsePath;
    /// When true, omits the outer `ScrollView` so callers can embed inside their own ScrollArea.
    bool embedInScrollView = true;
    /// Logical width hint used for wrapping description copy.
    float contentWidth = 560.0f;
    /// Optional per-field invalid-config notices pushed by UniConfig daemon.
    ConfigFormFieldError[][string] fieldErrors;
    /// Optional hook to open a flagged config line in the user's default editor.
    void delegate(const ref ConfigFormFieldError issue) @trusted onOpenErrorLine;
}

/// Persistent per-node text edit states so typing survives immediate rebuilds cleanly.
private __gshared State!string[string] gTextStates;

/// Clear cached text-edit bindings (call when closing/reloading a document).
void resetConfigFormStates() @trusted
{
    gTextStates = null;
}

private State!string* textStateFor(ConfigNode n) @trusted
{
    const key = n.path.length ? n.path : n.key;
    const cur = displayValue(n);
    if (auto p = key in gTextStates)
    {
        if (p.value != cur)
            *p = cur;
        return p;
    }
    gTextStates[key] = State!string(cur);
    return key in gTextStates;
}

/// Schema-aware form as a dew widget tree (backward-compatible 2-arg overload).
@trusted
Widget buildConfigForm(ConfigNode root, void delegate() onDirty)
{
    return buildConfigForm(root, cast(void delegate() @trusted) onDirty, ConfigFormOptions.init);
}

/// Schema-aware themed DUI config form supporting filtering, grouping, and custom widget extensions.
@trusted
Widget buildConfigForm(ConfigNode root, void delegate() @trusted onDirty, ConfigFormOptions opts)
{
    if (root is null)
        return Label("Open a config file or choose an app from Home.", LabelStyle.secondary);

    const q = opts.filterQuery.strip.toLower;
    const gf = opts.groupFilter.strip.toLower;
    auto allRows = flattenFormRows(root);

    string[] groupOrder;
    FormRow[][string] byGroup;
    string activeSection;

    foreach (row; allRows)
    {
        if (row.kind == FormControlKind.sectionHeader)
        {
            if (gf.length || q.length)
                continue;
            activeSection = row.label;
            continue;
        }
        if (gf.length && row.group.strip.toLower != gf)
            continue;
        if (q.length && !rowMatchesQuery(row, q))
            continue;

        const grp = row.group.length ? row.group : activeSection;
        if (grp !in byGroup)
            groupOrder ~= grp;
        byGroup[grp] ~= row;
    }

    Widget[] kids;
    foreach (grp; groupOrder)
    {
        Widget[] cardKids;
        if (grp.length)
            cardKids ~= Label(grp, LabelStyle.title3);
        foreach (row; byGroup[grp])
            cardKids ~= buildFieldRow(row, onDirty, opts);
        kids ~= hintSurface(
            VStack(cardKids).spacing(10).padding(16)
                .width(Length.percent(100)).alignItems(AlignItems.Stretch),
            SurfaceRole.card, true);
    }

    if (!kids.length)
    {
        kids ~= hintSurface(
            VStack(
                Label("No matching settings", LabelStyle.headline),
                Label("Try clearing the search filter.", LabelStyle.secondary)
            ).spacing(4).padding(16).width(Length.percent(100)),
            SurfaceRole.muted, false);
    }

    auto bodyStack = VStack(kids).spacing(12).padding(opts.embedInScrollView ? 12 : 0)
        .width(Length.percent(100)).alignItems(AlignItems.Stretch);
    if (!opts.embedInScrollView)
        return bodyStack;
    return ScrollView(bodyStack)
        .width(Length.percent(100))
        .height(Length.percent(100))
        .clipContent(true)
        .alignItems(AlignItems.Start);
}

private bool rowMatchesQuery(const ref FormRow row, string lowerQ) @safe pure nothrow
{
    import std.algorithm : canFind;
    try
    {
        if (row.label.toLower.canFind(lowerQ)) return true;
        if (row.node !is null)
        {
            if (row.node.key.toLower.canFind(lowerQ)) return true;
            if (row.node.path.toLower.canFind(lowerQ)) return true;
            if (row.node.description.toLower.canFind(lowerQ)) return true;
        }
        if (row.group.toLower.canFind(lowerQ)) return true;
    }
    catch (Exception)
    {
    }
    return false;
}

@trusted
private Widget buildFieldRow(FormRow row, void delegate() @trusted onDirty, ref ConfigFormOptions opts)
{
    ConfigNode n = row.node;

    // Dispatch custom extension widget if registered for `x-uniconfig-widget`.
    if (opts.customWidgets !is null && row.widgetKind.length)
    {
        if (auto factory = opts.customWidgets.lookup(row.widgetKind))
            return factory(row, onDirty);
    }

    Widget[] headerKids;
    if (row.showIncludeToggle)
    {
        headerKids ~= CheckBox("Include", n.included)
            .touchFriendly()
            .onClick(asSafeClick({
                n.included = !n.included;
                if (onDirty !is null) onDirty();
            }));
    }
    headerKids ~= Label(row.label, LabelStyle.headline);
    if (row.restartRequired)
        headerKids ~= Badge("Restart required", BadgeVariant.outline);
    auto life = lifecycleCaption(n);
    if (life.length)
        headerKids ~= Badge(life, BadgeVariant.outline);
    headerKids ~= Spacer();

    Widget control;
    final switch (row.kind)
    {
    case FormControlKind.boolean_:
        {
            const curBool = displayValue(n) == "true";
            control = CheckBox(curBool ? "On" : "Off", curBool)
                .touchFriendly()
                .onClick(asSafeClick({
                    n.included = true;
                    n.fromFile = true;
                    setDisplayValue(n, curBool ? "false" : "true");
                    if (onDirty !is null) onDirty();
                }));
            headerKids ~= control;
            control = Container().height(0);
        }
        break;
    case FormControlKind.choice:
        if (n.enumValues.length <= 5)
        {
            const cur = displayValue(n);
            Widget[] chips;
            foreach (optVal; n.enumValues)
            {
                const opt = optVal;
                const active = (opt == cur);
                chips ~= StyledButton(opt, active ? ButtonVariant.accent : ButtonVariant.bordered, () @trusted {
                    n.included = true;
                    n.fromFile = true;
                    setDisplayValue(n, opt);
                    if (onDirty !is null) onDirty();
                });
            }
            control = HStack(chips).spacing(6).alignItems(AlignItems.Center).width(Length.percent(100));
        }
        else
        {
            control = StyledButton(choiceLabel(n), ButtonVariant.bordered, () @trusted {
                cycleEnum(n);
                if (onDirty !is null) onDirty();
            });
        }
        break;
    case FormControlKind.number:
        {
            const double curNum = parseNumValue(n);
            const double step = (!isNaN(row.stepVal) && row.stepVal > 0) ? row.stepVal : (curNum >= 10 ? 4.0 : 1.0);
            const double minV = isNaN(row.minVal) ? -1e9 : row.minVal;
            const double maxV = isNaN(row.maxVal) ? 1e9 : row.maxVal;
            string valStr = formatNum(curNum);
            control = HStack(
                StyledButton("−", ButtonVariant.bordered, () @trusted {
                    const next = clamp(curNum - step, minV, maxV);
                    n.included = true;
                    n.fromFile = true;
                    setDisplayValue(n, formatNum(next));
                    if (onDirty !is null) onDirty();
                }),
                Label(valStr, LabelStyle.body).minWidth(56),
                StyledButton("+", ButtonVariant.bordered, () @trusted {
                    const next = clamp(curNum + step, minV, maxV);
                    n.included = true;
                    n.fromFile = true;
                    setDisplayValue(n, formatNum(next));
                    if (onDirty !is null) onDirty();
                })
            ).spacing(8).alignItems(AlignItems.Center);
        }
        break;
    case FormControlKind.path:
        {
            auto st = textStateFor(n);
            Widget[] pathKids = [
                boundTextField(*st, "Enter path…", () @safe {
                    () @trusted {
                        n.included = true;
                        n.fromFile = true;
                        setDisplayValue(n, st.value);
                        if (onDirty !is null) onDirty();
                    }();
                }).flexGrow(1),
            ];
            if (opts.onBrowsePath !is null)
            {
                auto browseFn = opts.onBrowsePath;
                pathKids ~= StyledButton("Browse…", ButtonVariant.secondary, () @trusted {
                    const picked = browseFn(displayValue(n), row.label);
                    if (picked.length)
                    {
                        n.included = true;
                        n.fromFile = true;
                        setDisplayValue(n, picked);
                        *st = picked;
                        if (onDirty !is null) onDirty();
                    }
                });
            }
            control = HStack(pathKids).spacing(8).alignItems(AlignItems.Center).width(Length.percent(100));
        }
        break;
    case FormControlKind.color:
    case FormControlKind.text:
    case FormControlKind.custom:
    case FormControlKind.sectionHeader:
        {
            auto st = textStateFor(n);
            control = boundTextField(*st, "value", () @safe {
                () @trusted {
                    n.included = true;
                    n.fromFile = true;
                    setDisplayValue(n, st.value);
                    if (onDirty !is null) onDirty();
                }();
            }).width(Length.percent(100));
        }
        break;
    }

    Widget[] colKids = [
        HStack(headerKids).spacing(8).alignItems(AlignItems.Center).width(Length.percent(100)),
    ];
    if (n.description.length)
        colKids ~= Text(n.description).fontSize(12).wrap(true).width(Length.percent(100));
    if (row.kind != FormControlKind.boolean_)
        colKids ~= control;
    if (n.path.length)
    {
        if (auto errs = n.path in opts.fieldErrors)
        {
            foreach (ref iss; *errs)
            {
                const copyIss = iss;
                const title = copyIss.lineNumber > 0
                    ? format("Invalid configuration (line %u): %s", copyIss.lineNumber, copyIss.message)
                    : format("Invalid configuration: %s", copyIss.message);
                const btnLabel = copyIss.lineNumber > 0
                    ? format("Open line %u", copyIss.lineNumber)
                    : "Open file";
                auto openCb = () @trusted {
                    if (opts.onOpenErrorLine !is null)
                        opts.onOpenErrorLine(copyIss);
                    else
                    {
                        static if (__traits(compiles, openFileAtLineInDefaultEditor(copyIss.filePath, copyIss.lineNumber, copyIss.columnNumber)))
                        {
                            openFileAtLineInDefaultEditor(copyIss.filePath, copyIss.lineNumber, copyIss.columnNumber);
                        }
                        else
                        {
                            import std.process : Config, spawnProcess;
                            version (Windows)
                            {
                                import core.sys.windows.windows : ShellExecuteW, SW_SHOWNORMAL;
                                import std.utf : toUTF16z;
                                ShellExecuteW(null, "open"w.ptr, copyIss.filePath.toUTF16z, null, null, SW_SHOWNORMAL);
                            }
                            else
                            {
                                try spawnProcess(["xdg-open", copyIss.filePath], null, Config.detached);
                                catch (Exception) {}
                            }
                        }
                    }
                };
                colKids ~= hintSurface(
                    HStack(
                        Badge(copyIss.code.length ? copyIss.code : "invalid", BadgeVariant.destructive),
                        Label(title, LabelStyle.caption).wrap(true).flexGrow(1).margin(0),
                        StyledButton(btnLabel, ButtonVariant.bordered, openCb).margin(0)
                    ).spacing(8).paddingXY(10, 6).width(Length.percent(100)).alignItems(AlignItems.Center),
                    SurfaceRole.card, true);
            }
        }
    }
    return VStack(colKids).spacing(5).width(Length.percent(100)).alignItems(AlignItems.Stretch);
}

private double parseNumValue(const ConfigNode n) @trusted
{
    import std.json : JSONType;
    if (n.value.type == JSONType.integer) return cast(double) n.value.integer;
    if (n.value.type == JSONType.uinteger) return cast(double) n.value.uinteger;
    if (n.value.type == JSONType.float_) return n.value.floating;
    try
        return to!double(displayValue(n).strip);
    catch (Exception)
        return 0.0;
}

private string formatNum(double v) @safe pure
{
    if (v == cast(long) v)
        return to!string(cast(long) v);
    return format("%.2f", v);
}

private string choiceLabel(ConfigNode n)
{
    auto cur = displayValue(n);
    if (n.enumValues.length)
        return format("▸ %s", cur.length ? cur : n.enumValues[0]);
    return cur;
}

@trusted
private void cycleEnum(ConfigNode n)
{
    if (n.enumValues.length == 0)
        return;
    auto cur = displayValue(n);
    size_t idx;
    foreach (i, e; n.enumValues)
        if (e == cur)
            idx = i;
    idx = (idx + 1) % n.enumValues.length;
    n.included = true;
    n.fromFile = true;
    setDisplayValue(n, n.enumValues[idx]);
}

private void delegate() @safe asSafeClick(void delegate() @system fn) @trusted
{
    return cast(void delegate() @safe) fn;
}

unittest
{
    import std.json : JSONValue;

    auto schema = schemaFromJsonText(`{
      "title": "Test Config",
      "type": "object",
      "properties": {
        "speed": { "type": "number", "title": "Scroll speed", "default": 108, "minimum": 24, "maximum": 360, "x-uniconfig-group": "Scrolling", "x-uniconfig-widget": "stepper" },
        "bounce": { "type": "boolean", "title": "Overscroll bounce", "default": false, "x-uniconfig-group": "Scrolling" },
        "custom": { "type": "string", "title": "Custom Widget", "x-uniconfig-group": "Rendering", "x-uniconfig-widget": "my-preview" }
      }
    }`);
    auto root = mergeSchema(new ConfigNode, schema);

    bool customCalled;
    auto reg = new CustomWidgetRegistry();
    reg.register("my-preview", (FormRow row, void delegate() @trusted onDirty) @trusted {
        customCalled = true;
        return Label("custom-ok");
    });

    UiBuilder ui;
    beginUi(ui);
    scope (exit) endUi();

    ConfigFormOptions opts;
    opts.customWidgets = reg;
    opts.embedInScrollView = false;
    auto w = buildConfigForm(root, () @trusted {}, opts);
    assert(w.id.valid);
    assert(customCalled);

    customCalled = false;
    opts.groupFilter = "Scrolling";
    auto filtered = buildConfigForm(root, () @trusted {}, opts);
    assert(filtered.id.valid);
    assert(!customCalled);
}
