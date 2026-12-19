namespace GhostScout {
    namespace Playback {
        bool hasPlayground = false;
        bool forcedSpectator = false;
        uint ghostCount = 0;

        void Update() {
            auto script = GetApp().PlaygroundScript;
            if (script is null) {
                Reset();
                return;
            }

            hasPlayground = true;
            auto manager = script.UIManager;
            forcedSpectator = manager !is null && manager.UIAll !is null && manager.UIAll.ForceSpectator;
            ghostCount = script.Ghosts.Length;

            auto recording = ghostCount == 1 ? script.Ghosts[0] : null;
            ReadDuration(recording);
        }

        void Reset() {
            hasPlayground = false;
            forcedSpectator = false;
            ghostCount = 0;
            durationMs = 0;
        }
    }
}
