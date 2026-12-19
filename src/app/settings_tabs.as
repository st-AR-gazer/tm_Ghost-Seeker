[SettingsTab name="Reset" icon="Undo" order=98]
void RenderGhostSkimmerResetSettingsTab() {
    if (UI::Button("Restore original home view")) {
        GhostSkimmer::App::homeView = vec3(0);
        GhostSkimmer::App::defaultView = true;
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
void RenderGhostSkimmerLoggingSettingsTab() {
    logging::RenderSettingsUI("ghost-skimmer-logging");
}
