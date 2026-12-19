namespace GhostSeeker {
    namespace App {
        [Setting category="General" name="Show scrubber while spectating"]
        bool enabled = true;
        [Setting category="General" name="Hide with game UI"]
        bool hideWithGame = true;
        [Setting category="General" name="Hide with Openplanet UI"]
        bool hideWithOverlay = false;
        [Setting category="General" name="Scroll step (ms)" min=1 max=1000]
        int wheelStepMs = 10;
    }
}
