namespace GhostSeeker {
    namespace Playback {
        const uint refreshIntervalMs = 250;
        uint64 nextRefreshAt = 0;
        int durationMs = 0;
        uint rangeVersion = 0;

        void ResetRange() {
            if (durationMs > 0) rangeVersion++;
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

            int longestMs = LongestRun(mode.DataFileMgr);
            auto client = GetClientFiles();
            if (client !is mode.DataFileMgr) longestMs = Math::Max(longestMs, LongestRun(client));
            if (durationMs == longestMs) return;

            durationMs = longestMs;
            rangeVersion++;
        }

        CGameDataFileManagerScript@ GetClientFiles() {
            auto network = GetApp().Network;
            if (network is null || network.ClientManiaAppPlayground is null) return null;
            return network.ClientManiaAppPlayground.DataFileMgr;
        }

        int LongestRun(CGameDataFileManagerScript@ files) {
            if (files is null) return 0;

            int longestMs = 0;
            for (uint i = 0; i < files.Ghosts.Length; i++) {
                longestMs = Math::Max(longestMs, ReadDuration(files.Ghosts[i]));
            }
            return longestMs;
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
            if (startMs < 0 || durationMs == 0) return -1;
            return Math::Clamp(nowMs - startMs, 0, durationMs);
        }

        void Seek(CSmArenaRulesMode@ mode, int positionMs) {
            if (!CanSeek(mode) || mode !is GetApp().PlaygroundScript) return;
            if (positionMs < 0 || positionMs > int(mode.Now)) return;
            if (durationMs == 0 || positionMs > durationMs) return;

            int requestedStartMs = int(mode.Now) - positionMs;
            mode.Ghosts_SetStartTime(requestedStartMs);
            RecordStart(mode, requestedStartMs);
        }
    }
}
