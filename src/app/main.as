namespace GhostSeeker {
    namespace App {
        bool initialized = false;

        void Start() {
            if (initialized) return;
            Playback::StartClock();
            initialized = true;
            log("Loaded " + pluginName, LogLevel::Debug, 9, "GhostSeeker::App::Start");
        }

        void Shutdown() {
            if (!initialized) return;
            Playback::StopClock();
            Playback::ResetRange();
            initialized = false;
        }

        void Update() {
            if (!initialized) return;
            if (!enabled) Playback::pausedMs = -1;
            Playback::UpdateClock();
            if (enabled) {
                auto mode = cast<CSmArenaRulesMode>(GetApp().PlaygroundScript);
                Playback::UpdateRange(mode);
                Playback::UpdateLoop(mode);
            } else if (Playback::durationMs > 0) {
                Playback::ResetRange();
            }
        }

        void RenderMenu() {
            if (initialized && UI::MenuItem(pluginName, "", enabled)) enabled = !enabled;
        }

        void Render() {
            if (!initialized ||
                !enabled ||
                Playback::durationMs == 0
            ) return;
            if (hideWithGame && !UI::IsGameUIVisible()) return;
            if (hideWithOverlay && !UI::IsOverlayShown()) return;

            auto mode = cast<CSmArenaRulesMode>(GetApp().PlaygroundScript);
            if (!Playback::CanSeek(mode)) return;

            auto flags = UI::WindowFlags::AlwaysAutoResize | UI::WindowFlags::NoTitleBar
                | UI::WindowFlags::NoScrollbar | UI::WindowFlags::NoScrollWithMouse;
            UI::SetNextWindowBgAlpha(0.82f);
            if (UI::Begin(pluginName + "###ghost-seeker", flags)) Ui::RenderTimeline(mode);
            UI::End();
        }
    }
}
