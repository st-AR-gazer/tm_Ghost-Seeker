namespace GhostScout {
    namespace Playback {
        int seekMs = 0;

        int ReadDuration(CGameGhostScript@ recording) {
            if (recording is null || recording.Result is null) return 0;

            uint timeMs = recording.Result.Time;
            if (timeMs > 0 && timeMs <= 0x7fffffff) return int(timeMs);
            return 0;
        }

        bool CanSeek(CSmArenaRulesMode@ mode) {
            auto network = GetApp().Network;
            if (mode is null || network is null || network.IsMultiInternet) return false;
            if (network.ServerInfo !is null && network.ServerInfo.IsOnline) return false;
            return IsForcedSpectator(mode) && mode.Now <= 0x7fffffff;
        }

        void Seek(CSmArenaRulesMode@ mode, int positionMs) {
            if (!CanSeek(mode) || positionMs < 0 || positionMs > int(mode.Now)) return;

            mode.Ghosts_SetStartTime(int(mode.Now) - positionMs);
            seekMs = positionMs;
        }
    }
}
