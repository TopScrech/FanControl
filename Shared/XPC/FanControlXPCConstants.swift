enum FanControlXPCConstants {
    // Debug builds use their own daemon label so they never replace the release helper registration
    // Keep in sync with FANCONTROL_HELPER_LABEL in the project build settings
#if DEBUG
    static let machServiceName = "dev.topscrech.FanControl.debug.helper"
#else
    static let machServiceName = "dev.topscrech.FanControl.helper"
#endif

    static let launchdPlistName = "\(machServiceName).plist"
}
