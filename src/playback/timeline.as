namespace GhostSkimmer {
    namespace Playback {
        const uint refreshIntervalMs = 250;
        uint64 nextRefreshAt = 0;
        uint rangeVersion = 0;
        array<int> checkpoints;
        CMwNod@ checkpointSource;
        uint checkpointCount = 0;

        void ResetRange() {
            reloadPending = false;
            instanceId = noGhost;
            @preferred = null;
            choices.Resize(0);
            SetRecording(null);
            nextRefreshAt = 0;
        }

        void SetRecording(Recording@ next) {
            if (current is next) return;
            if (current !is null) ReleasePlayback();
            @current = next;
            rangeVersion++;
            @checkpointSource = null;
            checkpoints.Resize(0);
        }

        void UpdateRange(CSmArenaRulesMode@ mode) {
            if (!CanSeek(mode)) {
                ResetRange();
                return;
            }

            uint64 now = Time::Now;
            if (now < nextRefreshAt) return;
            nextRefreshAt = now + refreshIntervalMs;
            auto recording = ResolveTarget(mode);
            if (recording is null) {
                SetRecording(null);
                return;
            }

            if (current is null || !current.Matches(recording)) {
                SetRecording(preferred is null ? Recording(recording) : preferred);
                if (pausedMs >= 0) Seek(mode, pausedMs);
            }
            if (startMs < 0) {
                int live = LiveStart(mode);
                if (live >= 0) RecordStart(mode, live);
            }
            auto result = recording.Result;
            if (result is checkpointSource && result.Checkpoints.Length == checkpointCount) return;
            @checkpointSource = result;
            checkpointCount = result.Checkpoints.Length;
            checkpoints.Resize(0);
            uint previousMs = 0;
            for (uint i = 0; i < checkpointCount; i++) {
                uint splitMs = result.Checkpoints[i];
                if (splitMs == 0 || splitMs > result.Time) @checkpointSource = null;
                if (splitMs <= previousMs || splitMs >= result.Time) continue;
                checkpoints.InsertLast(int(splitMs));
                previousMs = splitMs;
            }
        }

        int ReadDuration(CGameGhostScript@ recording) {
            if (recording is null || recording.Result is null) return 0;

            uint timeMs = recording.Result.Time;
            return timeMs <= 0x7fffffff ? int(timeMs) : 0;
        }

        bool IsForcedSpectator(CGamePlaygroundScript@ script) {
            if (script is null || script.UIManager is null) return false;
            auto config = script.UIManager.UIAll;
            return config !is null && config.ForceSpectator;
        }

        bool CanSeek(CSmArenaRulesMode@ mode) {
            auto network = GetApp().Network;
            if (mode is null ||
                mode !is GetApp().PlaygroundScript ||
                GetApp().CurrentPlayground is null
            ) return false;
            if (network is null || network.IsMultiInternet) return false;
            return IsForcedSpectator(mode) && mode.Now <= 0x7fffffff;
        }

        int Position(int nowMs) {
            if (pausedMs >= 0) return pausedMs;
            if (startMs < 0 || durationMs == 0) return -1;
            return Math::Clamp(nowMs - startMs, 0, durationMs);
        }

        int SeekLimit(CSmArenaRulesMode@ mode) {
            return Math::Min(durationMs, int(mode.Now));
        }

        void Seek(CSmArenaRulesMode@ mode, int positionMs) {
            if (!CanSeek(mode)) return;
            if (durationMs == 0 ||
                positionMs < 0 ||
                positionMs > SeekLimit(mode)
            ) return;

            if (loopSpanMs > 0) positionMs = Math::Clamp(positionMs, loopStartMs, loopEndMs - 1);
            int requestedStartMs = int(mode.Now) - positionMs;
            if (pausedMs >= 0) pausedMs = positionMs;
            settingStart = true;
            try {
                mode.Ghosts_SetStartTime(requestedStartMs);
            } catch {
                settingStart = false;
                ClearClock();
                ReleasePlayback();
                log(
                    "Could not seek to " + positionMs + " ms: " + getExceptionInfo(),
                    LogLevel::Warning,
                    116,
                    "GhostSkimmer::Playback::Seek"
                );
                return;
            }
            settingStart = false;
            RecordStart(mode, requestedStartMs);
            controlsClock = true;
        }
    }
}
