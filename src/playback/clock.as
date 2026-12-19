namespace GhostSkimmer {
    namespace Playback {
        CSmArenaRulesMode@ clockMode;
        int startMs = -1;
        int pausedMs = -1;
        uint lastNow = 0;
        bool wasSpectating = false;
        bool settingStart = false;
        bool controlsClock = false;
        bool hadTarget = false;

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
                CanSeek(mode)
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

        void TogglePause(CSmArenaRulesMode@ mode) {
            if (pausedMs < 0) {
                pausedMs = Position(int(mode.Now));
            } else {
                int positionMs = pausedMs;
                pausedMs = -1;
                Seek(mode, positionMs);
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
            ) Seek(mode, pausedMs);
            lastNow = mode.Now;
            wasSpectating = spectating;
        }

        bool HasSingleTarget() {
            auto client = GetApp().Network.PlaygroundClientScriptAPI;
            return client !is null &&
                   client.GetSpectatorTargetType() == CGamePlaygroundClientScriptAPI::ESpectatorTargetType::Single;
        }

        bool LostTarget() {
            auto client = GetApp().Network.PlaygroundClientScriptAPI;
            if (client is null) return false;

            auto target = client.GetSpectatorTargetType();
            bool lost = hadTarget && target == CGamePlaygroundClientScriptAPI::ESpectatorTargetType::None;
            hadTarget = target == CGamePlaygroundClientScriptAPI::ESpectatorTargetType::Single;
            return lost;
        }
    }
}
