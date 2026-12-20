namespace RecordScrubber {
    namespace Playback {
        CSmArenaRulesMode@ clockMode;
        int startMs = -1;
        int pausedMs = -1;
        uint lastNow = 0;
        bool wasSpectating = false;
        bool settingStart = false;
        bool controlsClock = false;

        bool IsForcedSpectator(CGamePlaygroundScript@ script) {
            if (script is null || script.UIManager is null) return false;
            auto config = script.UIManager.UIAll;
            return config !is null && config.ForceSpectator;
        }

        bool CanScrub(CSmArenaRulesMode@ mode) {
            auto network = GetApp().Network;
            if (mode is null ||
                mode !is GetApp().PlaygroundScript ||
                GetApp().CurrentPlayground is null
            ) return false;
            if (network is null ||
                network.IsMultiInternet ||
                mode.ServerLogin.Length > 0
            ) return false;
            return IsForcedSpectator(mode) && mode.Now <= 0x7fffffff;
        }

        int Position(int nowMs) {
            if (pausedMs >= 0) return pausedMs;
            if (startMs < 0 || durationMs == 0) return -1;
            return Math::Clamp(nowMs - startMs, 0, durationMs);
        }

        int ScrubLimit(CSmArenaRulesMode@ mode) {
            return Math::Min(durationMs, int(mode.Now));
        }

        void Scrub(CSmArenaRulesMode@ mode, int positionMs) {
            if (!CanScrub(mode)) return;
            if (durationMs == 0 ||
                positionMs < 0 ||
                positionMs > ScrubLimit(mode)
            ) return;

            if (loopSpanMs > 0) positionMs = Math::Clamp(positionMs, loopStartMs, loopEndMs - 1);
            int requestedStartMs = int(mode.Now) - positionMs;
            if (pausedMs >= 0) pausedMs = positionMs;
            settingStart = true;
            try {
                if (!GhostsPlus::TrySetStartTime(mode, requestedStartMs)) {
                    mode.Ghosts_SetStartTime(requestedStartMs);
                }
            } catch {
                settingStart = false;
                ClearClock();
                ReleasePlayback();
                log(
                    "Could not scrub to " + positionMs + " ms: " + getExceptionInfo(),
                    LogLevel::Warning,
                    59,
                    "RecordScrubber::Playback::Scrub"
                );
                return;
            }
            settingStart = false;
            RecordStart(mode, requestedStartMs);
            controlsClock = true;
        }

        void JumpTo(CSmArenaRulesMode@ mode, int targetMs) {
            if (loopSpanMs > 0 && (targetMs < loopStartMs || targetMs >= loopEndMs)) {
                StopLoop();
                Ui::zoomStartMs = -1;
            }
            Scrub(mode, targetMs);
        }

        void TogglePause(CSmArenaRulesMode@ mode) {
            if (pausedMs < 0) {
                pausedMs = Position(int(mode.Now));
            } else {
                int positionMs = pausedMs;
                pausedMs = -1;
                Scrub(mode, positionMs);
            }
        }

        void UpdateClock(CSmArenaRulesMode@ mode) {
            if (clockMode is null) return;
            bool spectating = IsForcedSpectator(mode);
            if (mode !is clockMode ||
                mode.Now < lastNow ||
                (wasSpectating && !spectating)
            ) {
                ClearClock();
                ResetRange();
                return;
            }

            if (App::enabled &&
                pausedMs >= 0 &&
                mode.Now != lastNow
            ) Scrub(mode, pausedMs);
            lastNow = mode.Now;
            wasSpectating = spectating;
        }

        void StartClock() {
            reloadPending = true;
            Dev::InterceptProc("CGamePlaygroundUIConfig", "Spectator_SetForcedTarget_Ghost", ObserveTarget);
            Dev::InterceptProc("CSmArenaRulesMode", "Ghosts_SetStartTime", ObserveStart);
        }

        void StopClock() {
            SavePlayback();
            Dev::ResetInterceptProc("CGamePlaygroundUIConfig", "Spectator_SetForcedTarget_Ghost", ObserveTarget);
            Dev::ResetInterceptProc("CSmArenaRulesMode", "Ghosts_SetStartTime", ObserveStart);
            ClearClock();
        }

        void ReleasePlayback() {
            controlsClock = false;
            hadTarget = false;
            pausedMs = -1;
            StopLoop();
        }

        void ClearClock() {
            @clockMode = null;
            startMs = -1;
            lastNow = 0;
            wasSpectating = false;
        }

        bool ObserveStart(CMwStack &in stack, CMwNod@ node) {
            if (settingStart) return true;
            auto mode = cast<CSmArenaRulesMode>(node);
            if (mode is null || mode !is GetApp().PlaygroundScript) return true;

            int timeMs = stack.CurrentInt(0);
            if (controlsClock &&
                mode is clockMode &&
                mode.Now >= lastNow &&
                timeMs == int(mode.Now) &&
                App::enabled &&
                durationMs > 0 &&
                CanScrub(mode)
            ) return false;
            controlsClock = false;
            if (pausedMs >= 0 && timeMs != int(mode.Now) - pausedMs) pausedMs = -1;
            RecordStart(mode, timeMs);
            return true;
        }

        void RecordStart(CSmArenaRulesMode@ mode, int timeMs) {
            if (clockMode !is null && (mode !is clockMode || mode.Now < lastNow)) ResetRange();
            if (timeMs < 0) {
                ClearClock();
                if (current !is null) {
                    ReleasePlayback();
                    rangeVersion++;
                }
                return;
            }

            @clockMode = mode;
            startMs = timeMs;
            lastNow = mode.Now;
            wasSpectating = IsForcedSpectator(mode);
        }
    }
}
