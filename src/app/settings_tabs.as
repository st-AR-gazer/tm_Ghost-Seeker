[SettingsTab name="Reset" icon="Undo" order=98]
void RenderGhostSeekerResetSettingsTab() {
    if (UI::Button("Restore original home view")) {
        GhostSeeker::App::homeView = vec3(0);
        GhostSeeker::App::defaultView = true;
    }
    UI::Separator();
    if (UI::Button("Reset all settings")) {
        auto settings = Meta::ExecutingPlugin().GetSettings();
        for (uint i = 0; i < settings.Length; i++) {
            settings[i].Reset();
        }
    }
}

[SettingsTab name="Logging" icon="ListAlt" order=99]
void RenderGhostSeekerLoggingSettingsTab() {
    logging::RenderSettingsUI("ghost-seeker-logging");
}
