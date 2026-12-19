namespace GhostScout {
    namespace Ui {
        void RenderPlayer() {
            if (!Playback::hasPlayground) {
                UI::TextDisabled("Enter a map to inspect ghosts.");
                return;
            }

            UI::Text("Ghosts in playground script: " + Playback::ghostCount);
            UI::Text(Playback::forcedSpectator ? "Forced spectator on" : "Forced spectator off");
            if (Playback::durationMs > 0) {
                UI::Text("Run time: " + Time::Format(Playback::durationMs));
            }

            UI::Separator();
            UI::TextDisabled("Read-only preview");
        }
    }
}
