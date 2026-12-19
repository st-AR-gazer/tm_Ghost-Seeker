namespace GhostSkimmer {
    namespace App {
        [Setting category="General" name="Show scrubber while spectating"]
        bool enabled = true;
        [Setting category="General" name="Hide with game UI"]
        bool hideWithGame = true;
        [Setting category="General" name="Hide with Openplanet UI"]
        bool hideWithOverlay = false;
        [Setting category="General" name="Scroll step (ms)" min=1 max=5000]
        int wheelStepMs = 250;
        [Setting category="General" name="Allow read-only Dev offsets" description="Helps identify a spectated ghost and its time when loading mid-run. Turn off to skip memory reads. InterceptProc stays active."]
        bool allowMemoryFallback = true;
        [Setting hidden]
        bool defaultView = true;
        [Setting hidden]
        vec3 homeView = vec3(0);
        [Setting hidden name="Timeline width"]
        int timelineWidth = 330;
    }
}
