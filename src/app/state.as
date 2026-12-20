namespace RecordScrubber {
    namespace App {
        [Setting category="General" hidden name="Show scrubber while spectating"]
        bool enabled = true;
        [Setting category="General" hidden name="Hide with game UI"]
        bool hideWithGame = true;
        [Setting category="General" hidden name="Hide with Openplanet UI"]
        bool hideWithOverlay = false;
#if DEPENDENCY_GHOSTS_PP
        [Setting category="General" hidden name="Hide Ghosts++ scrubber while Record Scrubber is visible" description="Requires the Ghosts++ scrubber visibility patch."]
        bool hideGhostsPlusScrubber = true;
#endif
        [Setting category="General" hidden name="GUI scale (%)" min=75 max=200]
        int guiScalePercent = 100;
        [Setting category="General" hidden name="Scroll step (ms)" min=1 max=5000]
        int wheelStepMs = 250;
        [Setting category="General" hidden name="Allow read-only Dev offsets"]
        bool allowMemoryFallback = true;
        [Setting hidden]
        bool defaultView = true;
        [Setting hidden]
        vec3 homeView = vec3(0);
        [Setting hidden name="Timeline width"]
        int timelineWidth = 330;
    }
}
