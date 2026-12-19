namespace GhostSkimmer {
    namespace App {
        bool initialized = false;

        void Start() {
            if (initialized) return;
            Playback::StartClock();
            initialized = true;
            log("Loaded " + pluginName, LogLevel::Debug, 9, "GhostSkimmer::App::Start");
        }

        void Shutdown() {
            if (!initialized) return;
            Playback::StopClock();
            Playback::ResetRange();
            initialized = false;
        }

        void Update() {
            if (!initialized) return;
            auto mode = cast<CSmArenaRulesMode>(GetApp().PlaygroundScript);
            Playback::UpdateClock(mode);
            if (!enabled) {
                if (Playback::durationMs > 0 || !Playback::choices.IsEmpty()) Playback::ResetRange();
                return;
            }
            Playback::UpdateRange(mode);
            Playback::UpdateLoop(mode);
        }

        void RenderMenu() {
            if (initialized && UI::MenuItem(pluginName, "", enabled)) enabled = !enabled;
        }

        void Render() {
            if (!initialized ||
                !enabled ||
                (Playback::durationMs == 0 && Playback::choices.IsEmpty())
            ) return;
            if (hideWithGame && !UI::IsGameUIVisible()) return;
            if (hideWithOverlay && !UI::IsOverlayShown()) return;

            auto mode = cast<CSmArenaRulesMode>(GetApp().PlaygroundScript);
            if (!Playback::CanSeek(mode)) return;

            if (Playback::durationMs == 0) {
                Ui::ChooseRecording();
                return;
            }

            auto flags = UI::WindowFlags::AlwaysAutoResize | UI::WindowFlags::NoTitleBar
                | UI::WindowFlags::NoMove | UI::WindowFlags::NoScrollbar | UI::WindowFlags::NoScrollWithMouse;
            Ui::PositionWindow();
            UI::SetNextWindowBgAlpha(0.82f);
            if (UI::Begin(pluginName + "###ghost-skimmer", flags)) Ui::RenderTimeline(mode);
            UI::End();
        }
    }
}
