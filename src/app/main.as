namespace RecordScrubber {
    namespace App {
        bool initialized = false;

        void Start() {
            if (initialized) return;
            Playback::interruptedUnlocks = Playback::ReadUnlockMarker();
            Playback::StartClock();
            initialized = true;
            log("Loaded " + pluginName, LogLevel::Debug, 10, "RecordScrubber::App::Start");
        }

        void Shutdown() {
            if (!initialized) return;
#if DEPENDENCY_GHOSTS_PP
            GhostsPlus::RestoreScrubber();
#endif
            Playback::StopClock();
            Playback::ResetRange();
            initialized = false;
        }

        void Update() {
            if (!initialized || Playback::unlocking) return;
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

        CSmArenaRulesMode@ VisibleMode() {
            if (!initialized || !enabled) return null;
            if (hideWithGame && !UI::IsGameUIVisible()) return null;
            if (hideWithOverlay && !UI::IsOverlayShown()) return null;

            auto mode = cast<CSmArenaRulesMode>(GetApp().PlaygroundScript);
            return Playback::CanScrub(mode) ? mode : null;
        }

        void Render() {
            if (Playback::durationMs == 0 && Playback::choices.IsEmpty()) return;
            auto mode = VisibleMode();
            if (mode is null) return;

            float scale = Ui::guiScale;
            UI::PushFontSize(Ui::controlFontSize * scale);
            UI::PushStyleVar(
                UI::StyleVar::WindowPadding,
                UI::GetStyleVarVec2(UI::StyleVar::WindowPadding) * scale
            );
            UI::PushStyleVar(
                UI::StyleVar::ItemSpacing,
                UI::GetStyleVarVec2(UI::StyleVar::ItemSpacing) * scale
            );
            UI::PushStyleVar(
                UI::StyleVar::FramePadding,
                vec2(6, (Ui::controlSize - Ui::controlFontSize) * 0.5f) * scale
            );
            if (Playback::durationMs == 0) {
                Ui::ChooseRecording();
            } else {
                auto flags = UI::WindowFlags::AlwaysAutoResize | UI::WindowFlags::NoTitleBar
                    | UI::WindowFlags::NoMove | UI::WindowFlags::NoScrollbar | UI::WindowFlags::NoScrollWithMouse;
                Ui::PositionWindow();
                UI::SetNextWindowBgAlpha(0.82f);
                if (UI::Begin(pluginName + "###record-scrubber", flags)) Ui::RenderTimeline(mode);
                UI::End();
            }
            UI::PopStyleVar(3);
            UI::PopFontSize();
        }
    }
}
