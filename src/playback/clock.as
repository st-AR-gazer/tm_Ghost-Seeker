namespace GhostSeeker {
    namespace Playback {
        CSmArenaRulesMode@ clockMode;
        int startMs = -1;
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
            lastNow = 0;
            wasSpectating = false;
        }

        bool ObserveStart(CMwStack &in stack, CMwNod@ node) {
            auto mode = cast<CSmArenaRulesMode>(node);
            if (mode is null || mode !is GetApp().PlaygroundScript) return true;

            RecordStart(mode, stack.CurrentInt(0));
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

            lastNow = clockMode.Now;
            wasSpectating = spectating;
        }
    }
}
