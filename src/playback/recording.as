namespace RecordScrubber {
    namespace Playback {
        Recording@ current;
        const uint refreshIntervalMs = 250;
        uint64 nextRefreshAt = 0;
        uint rangeVersion = 0;
        array<int> checkpoints;
        CMwNod@ checkpointSource;
        uint checkpointCount = 0;

        class Recording {
            uint id;
            string name;
            int duration;

            Recording(CGameGhostScript@ ghost) {
                id = ghost.Id.Value;
                name = ghost.Nickname;
                duration = ReadDuration(ghost);
            }

            bool Matches(CGameGhostScript@ ghost) const {
                return id == ghost.Id.Value && name == ghost.Nickname && duration == ReadDuration(ghost);
            }
        }

        int get_durationMs() {
            return current is null ? 0 : current.duration;
        }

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
            if (!CanScrub(mode)) {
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
                if (pausedMs >= 0) Scrub(mode, pausedMs);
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
    }
}
