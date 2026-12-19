namespace GhostSeeker {
    namespace Playback {
        CSmArenaRulesMode@ clockMode;
        int startMs = -1;
        int pausedMs = -1;
        uint lastNow = 0;
        bool wasSpectating = false;

        void StartClock() {
            Dev::InterceptProc("CSmArenaRulesMode", "Ghosts_SetStartTime", ObserveStart);
        }

        void StopClock() {
            Dev::ResetInterceptProc("CSmArenaRulesMode", "Ghosts_SetStartTime", ObserveStart);
            ClearClock();
        }

        void ClearClock() {
            @clockMode = null;
            startMs = -1;
            pausedMs = -1;
            lastNow = 0;
            wasSpectating = false;
        }

        bool ObserveStart(CMwStack &in stack, CMwNod@ node) {
            auto mode = cast<CSmArenaRulesMode>(node);
            if (mode is null || mode !is GetApp().PlaygroundScript) return true;

            int timeMs = stack.CurrentInt(0);
            if (pausedMs >= 0 && timeMs != int(mode.Now) - pausedMs) pausedMs = -1;
            RecordStart(mode, timeMs);
            return true;
        }

        void RecordStart(CSmArenaRulesMode@ mode, int timeMs) {
            if (clockMode !is null && (mode !is clockMode || mode.Now < lastNow)) ResetRange();
            if (timeMs < 0) {
                ClearClock();
                rangeVersion++;
                return;
            }

            @clockMode = mode;
            startMs = timeMs;
            lastNow = mode.Now;
            wasSpectating = IsForcedSpectator(mode);
        }

        void TogglePause(CSmArenaRulesMode@ mode) {
            if (!CanSeek(mode)) return;
            if (pausedMs < 0) {
                pausedMs = Position(int(mode.Now));
            } else {
                int positionMs = pausedMs;
                pausedMs = -1;
                Seek(mode, positionMs);
            }
        }

        void UpdateClock() {
            if (clockMode is null) return;
            if (clockMode !is GetApp().PlaygroundScript || clockMode.Now < lastNow) {
                ClearClock();
                ResetRange();
                return;
            }

            bool spectating = IsForcedSpectator(clockMode);
            if (wasSpectating && !spectating) {
                ClearClock();
                ResetRange();
                return;
            }

            if (pausedMs >= 0 && clockMode.Now != lastNow) Seek(clockMode, pausedMs);
            lastNow = clockMode.Now;
            wasSpectating = spectating;
        }
    }
}
