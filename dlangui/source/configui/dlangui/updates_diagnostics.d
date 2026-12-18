module configui.dlangui.updates_diagnostics;

import app_essentials;
import dlangui;
import std.conv : to;
import std.process : browse;

/**
 * Standardized 3-section Updates & Diagnostics panel for dlangui desktop hosts.
 */
Widget buildDlanguiUpdatesDiagnosticsTab(AppEssentials mgr, void delegate() onRefresh = null)
{
    auto scroll = new ScrollWidget("updates_diagnostics_scroll");
    scroll.layoutWidth(FILL_PARENT).layoutHeight(FILL_PARENT);

    auto col = new VerticalLayout("updates_diagnostics_col");
    col.layoutWidth(FILL_PARENT).padding(12);

    auto snap = mgr.snapshot();

    // Band 1: Version & Updates
    auto h1 = new TextWidget(null, "Version & Updates"d);
    h1.fontSize(15).fontWeight(700).margins(Rect(0, 4, 0, 6));
    col.addChild(h1);

    auto badgeRow = new TextWidget(
        null,
        to!dstring("v" ~ snap.currentVersion ~ "  |  build " ~ snap.buildId ~ "  |  channel: " ~ snap.installChannel)
    );
    badgeRow.fontSize(11).fontWeight(600).margins(Rect(0, 0, 0, 4));
    col.addChild(badgeRow);

    auto statusTxt = new TextWidget(null, to!dstring(snap.statusMessage));
    statusTxt.fontSize(10).margins(Rect(0, 0, 0, 8));
    col.addChild(statusTxt);

    if (snap.managedCommand.length)
    {
        auto cmdTxt = new TextWidget(null, to!dstring("Upgrade command: " ~ snap.managedCommand));
        cmdTxt.fontSize(10).margins(Rect(0, 0, 0, 6));
        col.addChild(cmdTxt);
    }

    auto updBtns = new HorizontalLayout();
    updBtns.margins(Rect(0, 0, 0, 8));
    auto checkBtn = new Button(null, snap.busy ? "Checking..."d : "Check for updates"d);
    checkBtn.enabled = !snap.busy;
    checkBtn.click = delegate(Widget w) {
        mgr.checkForUpdates();
        if (onRefresh !is null)
            onRefresh();
        return true;
    };
    updBtns.addChild(checkBtn);

    if (snap.canApply)
    {
        auto instBtn = new Button(null, "Install update & restart"d);
        instBtn.click = delegate(Widget w) {
            mgr.installUpdate();
            if (onRefresh !is null)
                onRefresh();
            return true;
        };
        updBtns.addChild(instBtn);
    }
    if (snap.releaseNotesUrl.length)
    {
        auto relBtn = new Button(null, "View release"d);
        auto relUrl = snap.releaseNotesUrl;
        relBtn.click = delegate(Widget w) {
            browse(relUrl);
            return true;
        };
        updBtns.addChild(relBtn);
    }
    col.addChild(updBtns);

    auto autoCb = new CheckBox(null, "Check for updates automatically on startup"d);
    autoCb.checked = snap.autoCheckEnabled;
    autoCb.click = delegate(Widget w) {
        mgr.setAutoCheck((cast(CheckBox) w).checked);
        return true;
    };
    autoCb.margins(Rect(0, 0, 0, 14));
    col.addChild(autoCb);

    // Band 2: Debug Information
    auto h2 = new TextWidget(null, "Debug Information"d);
    h2.fontSize(15).fontWeight(700).margins(Rect(0, 6, 0, 6));
    col.addChild(h2);

    auto preview = new EditBox(null, to!dstring(snap.debugReportMarkdown));
    preview.readOnly = true;
    preview.layoutWidth(FILL_PARENT).minHeight(140).maxHeight(200).margins(Rect(0, 0, 0, 8));
    col.addChild(preview);

    auto feedbackLbl = new TextWidget(null, ""d);
    feedbackLbl.fontSize(10);

    auto dbgBtns = new HorizontalLayout();
    dbgBtns.margins(Rect(0, 0, 0, 12));
    auto copyBtn = new Button(null, "Copy debug info"d);
    copyBtn.click = delegate(Widget w) {
        const ok = mgr.copyDebugInfo();
        feedbackLbl.text = ok ? "Copied debug info to clipboard."d : "Clipboard copy failed."d;
        return true;
    };
    auto expBtn = new Button(null, "Export debug dump..."d);
    expBtn.click = delegate(Widget w) {
        auto path = mgr.exportDebugDumpFile();
        feedbackLbl.text = to!dstring("Exported: " ~ path);
        return true;
    };
    dbgBtns.addChild(copyBtn);
    dbgBtns.addChild(expBtn);
    dbgBtns.addChild(feedbackLbl);
    col.addChild(dbgBtns);

    // Band 3: Application Logs
    auto h3 = new TextWidget(null, "Application Logs"d);
    h3.fontSize(15).fontWeight(700).margins(Rect(0, 6, 0, 6));
    col.addChild(h3);

    auto logPathTxt = new TextWidget(null, to!dstring("Active log file: " ~ snap.logFilePath));
    logPathTxt.fontSize(10).margins(Rect(0, 0, 0, 2));
    col.addChild(logPathTxt);

    auto logsDirTxt = new TextWidget(null, to!dstring("Logs folder: " ~ snap.logsDir));
    logsDirTxt.fontSize(10).margins(Rect(0, 0, 0, 8));
    col.addChild(logsDirTxt);

    auto logBtns = new HorizontalLayout();
    logBtns.margins(Rect(0, 0, 0, 8));
    auto openFileBtn = new Button(null, "Open log file"d);
    openFileBtn.click = delegate(Widget w) {
        mgr.openLogFile();
        return true;
    };
    auto openDirBtn = new Button(null, "Open logs folder"d);
    openDirBtn.click = delegate(Widget w) {
        mgr.openLogsFolder();
        return true;
    };
    logBtns.addChild(openFileBtn);
    logBtns.addChild(openDirBtn);
    col.addChild(logBtns);

    auto verbCb = new CheckBox(null, "Debug logging (verbose)"d);
    verbCb.checked = snap.verboseLogging;
    verbCb.click = delegate(Widget w) {
        mgr.setVerboseLogging((cast(CheckBox) w).checked);
        return true;
    };
    col.addChild(verbCb);

    scroll.contentWidget = col;
    return scroll;
}
