export type InstallChannel = 'direct' | 'winget' | 'msstore' | 'appstore' | 'store' | 'homebrew' | 'package_manager' | 'scoop' | 'cargo' | 'npm' | 'dev';
export type UpdatePolicy = 'auto' | 'notify_only' | 'disabled';
export type UpdateStatus = 'idle' | 'checking' | 'up_to_date' | 'update_available' | 'managed_externally' | 'disabled_by_policy' | 'downloading' | 'ready_to_apply' | 'error';
export interface UpdatesDiagnosticsSnapshot {
    appId: string;
    appName: string;
    currentVersion: string;
    buildId: string;
    commitSha?: string;
    triplet: string;
    toolkit: string;
    installChannel: InstallChannel | string;
    updatePolicy: UpdatePolicy | string;
    updateStatus: UpdateStatus | string;
    statusMessage: string;
    latestVersion?: string;
    lastCheckedAt?: string;
    releaseNotesUrl?: string;
    managedCommand?: string;
    canApply: boolean;
    autoCheckEnabled: boolean;
    verboseLogging: boolean;
    storeManaged?: boolean;
    storefrontName?: string;
    downloadProgress?: number;
    logFilePath: string;
    logsDir: string;
    configDir: string;
    dataDir: string;
    executablePath: string;
    osVersion: string;
    daemonStatus: string;
    watchFeedUrl?: string;
    packageManagerFeedUrl?: string;
    wingetPublishedVersion?: string;
    watchStatus?: string;
    lastKnownGoodRepoUrl?: string;
    cascadeTrace?: string[];
    probeLogSummary?: string[];
    debugReportMarkdown: string;
    recentLogTail: string[];
}
export interface UpdatesDiagnosticsBridge {
    getSnapshot(): Promise<UpdatesDiagnosticsSnapshot>;
    checkForUpdates(forceFull?: boolean): Promise<UpdatesDiagnosticsSnapshot>;
    installUpdate(): Promise<UpdatesDiagnosticsSnapshot>;
    setAutoCheck(enabled: boolean): Promise<UpdatesDiagnosticsSnapshot>;
    setVerboseLogging(enabled: boolean): Promise<UpdatesDiagnosticsSnapshot>;
    copyDebugInfo(): Promise<{
        copied: boolean;
        report: string;
    }>;
    exportDebugDump(destinationPath?: string): Promise<{
        path: string;
    }>;
    openLogFile(): Promise<{
        opened: boolean;
        path: string;
    }>;
    openLogsFolder(): Promise<{
        opened: boolean;
        path: string;
    }>;
    readLogTail?(maxLines?: number): Promise<string[]>;
    openExternal?(url: string): Promise<boolean | void>;
}
