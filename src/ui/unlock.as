namespace RecordScrubber {
    namespace Ui {
        void RequestUnlock(int targetMs) {
#if DEPENDENCY_GHOSTS_PP
            Playback::unlockTargetMs = targetMs;
            Playback::unlockVersion = Playback::rangeVersion;
            if (Playback::interruptedUnlocks > 0) {
                scrubbing = false;
                UI::OpenPopup("##unlock-timeline");
            } else {
                Playback::BeginUnlock();
            }
#endif
        }

        void RenderUnlock(CSmArenaRulesMode@ mode) {
#if DEPENDENCY_GHOSTS_PP
            if (!UI::BeginPopup("##unlock-timeline")) return;
            if (Playback::unlockVersion != Playback::rangeVersion) {
                UI::CloseCurrentPopup();
            } else {
                UI::Text(Playback::UnlockWarning());
                if (Playback::interruptedUnlocks >= 2) {
                    UI::Text("Ghosts++ likely needs an update.");
                    UI::Text("Please report this to XertroV or ar on Discord.");
                }
                UI::Text("Try unlocking the timeline again?");
                if (UI::Button("Retry unlock")) {
                    if (Playback::unlockTargetMs <= Playback::ScrubLimit(mode)) {
                        Playback::JumpTo(mode, Playback::unlockTargetMs);
                    } else if (Playback::CanUnlock(mode)) {
                        Playback::BeginUnlock();
                    }
                    UI::CloseCurrentPopup();
                }
                UI::SameLine();
                if (UI::Button("Cancel")) UI::CloseCurrentPopup();
            }
            UI::EndPopup();
#endif
        }
    }
}
