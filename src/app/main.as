namespace GhostScout {
    namespace App {
        void Start() {
            if (initialized) return;

            initialized = true;
            if (windowOpen) Playback::Update();
            log("Loaded " + pluginName, LogLevel::Debug, -1, "GhostScout::App::Start");
        }

        void Shutdown() {
            if (!initialized) return;

            Playback::Reset();
            initialized = false;
        }

        void Update() {
            if (initialized && windowOpen) Playback::Update();
        }

        void SetWindowOpen(bool open) {
            if (windowOpen == open) return;

            windowOpen = open;
            if (open) Playback::Update();
            else Playback::Reset();
        }

        void RenderMenu() {
            if (!initialized) return;
            if (UI::MenuItem(pluginName, "", windowOpen)) SetWindowOpen(!windowOpen);
        }

        void RenderInterface() {
            if (!initialized || !windowOpen) return;
            if (hideWithGame && !UI::IsGameUIVisible()) return;
            if (hideWithOverlay && !UI::IsOverlayShown()) return;

            bool open = windowOpen;
            if (UI::Begin(pluginName + "###ghost-scout", open, UI::WindowFlags::AlwaysAutoResize)) {
                Ui::RenderPlayer();
            }
            UI::End();
            if (!open) SetWindowOpen(false);
        }
    }
}
