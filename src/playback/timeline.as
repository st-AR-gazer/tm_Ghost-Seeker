namespace GhostScout {
    namespace Playback {
        int durationMs = 0;

        void ReadDuration(CGameGhostScript@ recording) {
            durationMs = 0;
            if (recording is null || recording.Result is null) return;

            uint timeMs = recording.Result.Time;
            if (timeMs > 0 && timeMs <= 0x7fffffff) durationMs = int(timeMs);
        }
    }
}
