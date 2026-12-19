namespace GhostScout {
    namespace Ui {
        void RenderPlayer() {
            auto app = GetApp();
            if (app.CurrentPlayground is null) {
                UI::TextDisabled("Enter a map to inspect ghosts.");
                return;
            }

            auto script = app.PlaygroundScript;
            if (script !is null) {
                Playback::playgroundIndex = RenderSource("Playground", script.DataFileMgr, Playback::playgroundIndex);
            }

            auto client = Playback::GetClientFiles();
            if (client !is null) Playback::clientIndex = RenderSource("Client", client, Playback::clientIndex);
            if (script is null && client is null) UI::TextDisabled("Waiting for ghost data.");

            auto mode = cast<CSmArenaRulesMode>(script);
            if (mode is null) return;

            auto player = Playback::GetLocalPlayer();
            if (player !is null && mode.DataFileMgr !is null && UI::Button("Inspect my run")) {
                Playback::InspectRun(mode, player);
            }

            UI::Separator();
            if (Playback::CanSeek(mode)) RenderTimeline(mode);
            else UI::TextDisabled("Spectate a ghost in solo play to seek.");
        }

        int RenderSource(const string &in label, CGameDataFileManagerScript@ files, int index) {
            if (files is null) {
                UI::TextDisabled(label + " unavailable");
                return 0;
            }

            int count = int(files.Ghosts.Length);
            UI::Text(label + " ghosts: " + count);
            if (count == 0) return 0;

            index = Math::Clamp(index, 0, count - 1);
            if (count > 1) index = UI::SliderInt("Recording##" + label, index, 0, count - 1);

            index = Math::Clamp(index, 0, count - 1);
            auto recording = files.Ghosts[index];
            if (recording is null) return index;

            int durationMs = Playback::ReadDuration(recording);
            string time = durationMs > 0 ? Time::Format(durationMs) : "No finish time";
            UI::Text(Text::StripFormatCodes(recording.Nickname) + "  " + time);
            return index;
        }

        void RenderTimeline(CSmArenaRulesMode@ mode) {
            UI::Text("All playing ghosts");
            Playback::seekMs = Math::Max(0, UI::InputInt("Position (ms)", Playback::seekMs));
            if (UI::Button("Restart ghosts")) Playback::Seek(mode, 0);
            UI::SameLine();
            if (Playback::seekMs > int(mode.Now)) UI::TextDisabled("Beyond the current game clock");
            else if (UI::Button("Seek")) Playback::Seek(mode, Playback::seekMs);
        }
    }
}
