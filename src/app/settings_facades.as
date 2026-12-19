namespace GhostScout {
    namespace App {
        void RenderGeneralSettings() {
            SetWindowOpen(UI::Checkbox("Show main window", windowOpen));
            hideWithGame = UI::Checkbox("Hide with game UI", hideWithGame);
            hideWithOverlay = UI::Checkbox("Hide with Openplanet UI", hideWithOverlay);
        }
    }
}
