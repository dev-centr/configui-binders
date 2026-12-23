module configui.dui.updates_diagnostics;

import app_essentials;
import dew;
import dui.navigation.deep_link;
import dui.state;
import dui.updates_diagnostics;
import std.process : browse;

/**
 * Render the standardized 3-card Updates & Diagnostics Settings section bound
 * directly to a live `app_essentials.AppEssentials` manager.
 */
@trusted
Widget buildAppEssentialsSection(
    AppEssentials mgr,
    ref State!bool autoCheckEnabled,
    ref State!bool verboseLogging,
    ref State!string feedbackState,
    DeepLinkController* deepLink = null
)
{
    auto snap = mgr.snapshot();

    if (snap.autoCheckEnabled != autoCheckEnabled.value)
        mgr.setAutoCheck(autoCheckEnabled.value);
    if (snap.verboseLogging != verboseLogging.value)
        mgr.setVerboseLogging(verboseLogging.value);

    UpdatesDiagnosticsModel model;
    model.appName = snap.appName;
    model.currentVersion = snap.currentVersion;
    model.buildId = snap.buildId;
    model.installChannel = snap.installChannel;
    model.updatePolicy = snap.updatePolicy;
    model.updateStatus = snap.updateStatus;
    model.statusMessage = snap.statusMessage;
    model.latestVersion = snap.latestVersion;
    model.managedCommand = snap.managedCommand;
    model.releaseNotesUrl = snap.releaseNotesUrl;
    model.canApply = snap.canApply;
    model.busy = snap.busy;
    model.osVersion = snap.osVersion;
    model.toolkit = snap.toolkit;
    model.daemonStatus = snap.daemonStatus;
    model.configDir = snap.configDir;
    model.dataDir = snap.dataDir;
    model.executablePath = snap.executablePath;
    model.logFilePath = snap.logFilePath;
    model.logsDir = snap.logsDir;
    model.feedbackMessage = feedbackState.value;

    auto fbPtr = &feedbackState;
    UpdatesDiagnosticsActions acts;
    acts.onCheckForUpdates = () @trusted {
        mgr.checkForUpdates();
    };
    acts.onInstallUpdate = () @trusted {
        mgr.installUpdate();
    };
    acts.onOpenReleaseNotes = () @trusted {
        if (snap.releaseNotesUrl.length)
            browse(snap.releaseNotesUrl);
    };
    acts.onCopyDebugInfo = () @trusted {
        const ok = mgr.copyDebugInfo();
        *fbPtr = ok
            ? "Copied redacted debug information to clipboard."
            : "Clipboard copy unavailable on this host.";
    };
    acts.onExportDebugDump = () @trusted {
        auto outPath = mgr.exportDebugDumpFile();
        *fbPtr = "Exported redacted debug dump to " ~ outPath;
    };
    acts.onOpenLogFile = () @trusted {
        mgr.openLogFile();
    };
    acts.onOpenLogsFolder = () @trusted {
        mgr.openLogsFolder();
    };
    if (mgr.info.issuesUrl.length)
    {
        acts.onSendFeedback = () @trusted {
            browse(mgr.info.issuesUrl);
        };
    }

    return UpdatesDiagnosticsSection(model, acts, autoCheckEnabled, verboseLogging, deepLink);
}
