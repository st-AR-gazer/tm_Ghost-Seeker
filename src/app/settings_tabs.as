namespace GhostSkimmer {
    namespace App {
        bool openControls = false;

        void Control(const string &in input, const string &in action) {
            UI::TableNextRow();
            UI::TableNextColumn();
            UI::TextWrapped(input);
            UI::TableNextColumn();
            UI::TextWrapped(action);
        }

        bool BeginControls(const string &in title) {
            UI::SeparatorText(title);
            if (!UI::BeginTable("##controls-" + title, 2, UI::TableFlags::RowBg)) return false;
            UI::TableSetupColumn("Input", UI::TableColumnFlags::WidthFixed, 165);
            UI::TableSetupColumn("Action");
            return true;
        }

        void RenderControls() {
            if (BeginControls("Buttons and timer")) {
                Control(
                    Icons::Question + "  Help",
                    "Open the Controls guide in settings."
                );
                Control(
                    Icons::Undo + "  Restart",
                    "Return to the start of the run or the active loop."
                );
                Control(
                    Icons::Play + " / " + Icons::Pause + "  Play or pause",
                    "Pause the ghost or resume playback."
                );
                Control(
                    "0:04.230  Current time",
                    "Click the timer and type 1:23.456 or cp 45. Press Enter to jump within the available playtime or Escape to cancel. Jumping outside a loop ends it."
                );
                Control(
                    Icons::Home + "  Home",
                    "Restore the saved position and width. Right-click to save the current layout as home."
                );
                Control(
                    "|||  Resize grip",
                    "Drag to resize. Hold at the screen edge to keep resizing. Double-click to restore only the home width."
                );
                UI::EndTable();
            }
            if (BeginControls("Moving the window")) {
                Control(
                    "Middle + right",
                    "Hold both mouse buttons and drag anywhere on the scrubber to move it."
                );
                Control(
                    "Left-drag",
                    "Drag the total time or an empty margin to move the window. Hover over the total time to see the ghost's name."
                );
                UI::EndTable();
            }
            if (BeginControls("Timeline")) {
                Control(
                    "Click or drag",
                    "Seek to a point in the run. The red section is out of reach until more playtime has elapsed."
                );
                Control(
                    "Click a yellow marker",
                    "Jump to that checkpoint."
                );
                Control(
                    "Scroll",
                    "Seek " + wheelStepMs + " ms per notch. Change the step in General."
                );
                Control(
                    "Right-click",
                    "Play or pause the ghost."
                );
                Control(
                    "Hold Ctrl",
                    "Zoom in. While zoomed in or looping, hover near either end to pan."
                );
                Control(
                    "Middle-click",
                    "Loop the section between checkpoints. Middle-click again to stop looping."
                );
                Control(
                    "Middle-drag",
                    "Drag with the middle mouse button to loop a custom range."
                );
                UI::EndTable();
            }
        }

        void ShowRequestedControls() {
            if (openControls) {
                openControls = false;
                UI::OpenPopup("##ghost-skimmer-help");
            }
            int width = int(Math::Min(650 * UI::GetScale(), Display::GetWidth() * 0.9f));
            int height = int(Math::Min(540 * UI::GetScale(), Display::GetHeight() * 0.85f));
            UI::SetNextWindowSize(width, height, UI::Cond::Always);
            if (!UI::BeginPopup("##ghost-skimmer-help")) return;
            UI::SeparatorText("Ghost Skimmer controls");
            RenderControls();
            UI::EndPopup();
        }
    }
}

[SettingsTab name="General##ghost-skimmer-general" icon="Cog" order="1"]
void RenderGhostSkimmerGeneral() {
    GhostSkimmer::App::ShowRequestedControls();
    auto settings = Meta::ExecutingPlugin().GetSettings();
    for (uint i = 0; i < settings.Length; i++) {
        if (settings[i].Category == "General") settings[i].Render();
    }
}

[SettingsTab name="Controls##ghost-skimmer-controls" icon="Question" order="2"]
void RenderGhostSkimmerControls() {
    GhostSkimmer::App::openControls = false;
    GhostSkimmer::App::RenderControls();
}

[SettingsTab name="Reset##ghost-skimmer-reset" icon="Undo" order="98"]
void RenderGhostSkimmerResetSettingsTab() {
    GhostSkimmer::App::ShowRequestedControls();
    if (UI::Button("Restore original home view")) {
        GhostSkimmer::App::homeView = vec3(0);
        GhostSkimmer::App::defaultView = true;
    }
    UI::Separator();
    if (UI::Button("Reset all settings")) {
        auto settings = Meta::ExecutingPlugin().GetSettings();
        for (uint i = 0; i < settings.Length; i++) {
            settings[i].Reset();
        }
    }
}

[SettingsTab name="Logging##ghost-skimmer-logging" icon="ListAlt" order="99"]
void RenderGhostSkimmerLoggingSettingsTab() {
    GhostSkimmer::App::ShowRequestedControls();
    logging::RenderSettingsUI("ghost-skimmer-logging");
}
