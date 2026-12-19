[SettingsTab name="General" icon="Cog" order=1]
void RenderGhostScoutGeneralSettingsTab() {
    GhostScout::App::RenderGeneralSettings();
}

[SettingsTab name="Logging" icon="ListAlt" order=99]
void RenderGhostScoutLoggingSettingsTab() {
    logging::RenderSettingsUI("ghost-scout-logging");
}
