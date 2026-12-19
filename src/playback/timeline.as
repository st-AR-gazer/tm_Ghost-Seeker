namespace GhostSeeker {
    namespace Playback {
        const uint refreshIntervalMs = 250;
        uint64 nextRefreshAt = 0;
        int durationMs = 0;
        uint rangeVersion = 0;
        array<int> checkpoints;

        void ResetRange() {
            controlsClock = false;
            hadTarget = false;
            StopLoop();
            if (durationMs > 0) rangeVersion++;
            pausedMs = -1;
            checkpoints.Resize(0);
            durationMs = 0;
            nextRefreshAt = 0;
        }

        void UpdateRange(CSmArenaRulesMode@ mode) {
            if (!CanSeek(mode)) {
                ResetRange();
                return;
            }

            uint64 now = Time::Now;
            if (now < nextRefreshAt) return;
            nextRefreshAt = now + refreshIntervalMs;
            auto recording = LongestRun(mode.DataFileMgr);
            auto client = GetClientFiles();
            if (client !is mode.DataFileMgr) {
                auto other = LongestRun(client);
                if (ReadDuration(other) > ReadDuration(recording)) @recording = other;
            }

            int longestMs = ReadDuration(recording);
            if (durationMs != longestMs) {
                controlsClock = false;
                hadTarget = false;
                durationMs = longestMs;
                rangeVersion++;
                pausedMs = -1;
            }
            checkpoints.Resize(0);
            if (recording is null) return;

            auto result = recording.Result;
            uint previousMs = 0;
            for (uint i = 0; i < result.Checkpoints.Length; i++) {
                uint splitMs = result.Checkpoints[i];
                if (splitMs <= previousMs || splitMs >= result.Time) continue;
                checkpoints.InsertLast(int(splitMs));
                previousMs = splitMs;
            }
        }

        CGameDataFileManagerScript@ GetClientFiles() {
            auto network = GetApp().Network;
            if (network is null || network.ClientManiaAppPlayground is null) return null;
            return network.ClientManiaAppPlayground.DataFileMgr;
        }

        CGameGhostScript@ LongestRun(CGameDataFileManagerScript@ files) {
            if (files is null) return null;

            CGameGhostScript@ longest;
            int longestMs = 0;
            for (uint i = 0; i < files.Ghosts.Length; i++) {
                auto recording = files.Ghosts[i];
                int timeMs = ReadDuration(recording);
                if (timeMs <= longestMs) continue;
                @longest = recording;
                longestMs = timeMs;
            }
            return longest;
        }

        int ReadDuration(CGameGhostScript@ recording) {
            if (recording is null || recording.Result is null) return 0;

            uint timeMs = recording.Result.Time;
            if (timeMs > 0 && timeMs <= 0x7fffffff) return int(timeMs);
            return 0;
        }

        bool IsForcedSpectator(CGamePlaygroundScript@ script) {
            if (script is null || script.UIManager is null) return false;
            auto config = script.UIManager.UIAll;
            return config !is null && config.ForceSpectator;
        }

        bool CanSeek(CSmArenaRulesMode@ mode) {
            auto network = GetApp().Network;
            if (mode is null || GetApp().CurrentPlayground is null) return false;
            if (network is null || network.IsMultiInternet) return false;
            return IsForcedSpectator(mode) && mode.Now <= 0x7fffffff;
        }

        int Position(int nowMs) {
            if (pausedMs >= 0) return pausedMs;
            if (startMs < 0 || durationMs == 0) return -1;
            return Math::Clamp(nowMs - startMs, 0, durationMs);
        }

        void Seek(CSmArenaRulesMode@ mode, int positionMs) {
            if (!CanSeek(mode) || mode !is GetApp().PlaygroundScript) return;
            if (positionMs < 0 || positionMs > int(mode.Now)) return;
            if (durationMs == 0 || positionMs > durationMs) return;

            if (loopSpanMs > 0) positionMs = Math::Clamp(positionMs, loopStartMs, loopStartMs + loopSpanMs - 1);
            int requestedStartMs = int(mode.Now) - positionMs;
            if (pausedMs >= 0) pausedMs = positionMs;
            settingStart = true;
            try {
                mode.Ghosts_SetStartTime(requestedStartMs);
            } catch {
                settingStart = false;
                ClearClock();
                StopLoop();
                log(
                    "Could not seek to " + positionMs + " ms: " + getExceptionInfo(),
                    LogLevel::Warning,
                    120,
                    "GhostSeeker::Playback::Seek"
                );
                return;
            }
            settingStart = false;
            RecordStart(mode, requestedStartMs);
            controlsClock = true;
        }
    }
}
