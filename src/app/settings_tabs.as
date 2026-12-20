namespace RecordScrubber {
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
                    "Forgot what a button does? This one brings you right back here!"
                );
                Control(
                    Icons::Undo + "  Restart",
                    "Takes you back to the start of the run, or the start of your loop if you've got one going."
                );
                Control(
                    Icons::Play + " / " + Icons::Pause + "  Play or pause",
                    "Pauses the ghost right where it is, and another click gets it moving again."
                );
                Control(
                    "0:04.230  Current time",
                    "Click the timer, type something like 1:23.456 or cp 45, then hit Enter to jump there or Escape to cancel. You can jump anywhere in the white part of the timeline, and jumping outside your loop ends it."
                );
                Control(
                    Icons::Home + "  Home",
                    "Click to bring the scrubber back to its saved position and width, or right-click to make the current layout your new home."
                );
                Control(
                    "|||  Resize grip",
                    "Drag the grip to resize the scrubber, and if you run out of screen, keep holding it at the edge. A double-click brings back your saved width without moving the window."
                );
                UI::EndTable();
            }
            if (BeginControls("Moving the window")) {
                Control(
                    "Middle + right",
                    "Hold both buttons and drag from anywhere on the scrubber, even right on top of a button."
                );
                Control(
                    "Left-drag",
                    "You can grab the total time or any empty space around the controls to move the window, and hovering over the total time shows you whose ghost you're watching."
                );
                UI::EndTable();
            }
            if (BeginControls("Timeline")) {
                Control(
                    "Click or drag",
                    "Click or drag anywhere in white, or drag into yellow to let Ghosts++ advance the map clock. If part of the timeline is red, hover over it to find out why."
                );
                Control(
                    "Click a yellow marker",
                    "Takes you straight to that checkpoint so you don't have to guess where it is."
                );
                Control(
                    "Scroll",
                    "Each notch moves you " +
                    wheelStepMs +
                    " ms, and you can tweak that in General if it feels too slow or too fast."
                );
                Control(
                    "Right-click",
                    "Works just like the play/pause button, so you can keep your mouse on the timeline."
                );
                Control(
                    "Hold Ctrl",
                    "Hold Ctrl to zoom in, then hover near either end to scroll along the timeline. The same trick works while you're looping a section."
                );
                Control(
                    "Middle-click",
                    "Middle-click to zoom in and loop the section under your mouse, replacing any previous loop. If there are no checkpoints, you get a short loop around where you clicked."
                );
                Control(
                    "Middle-drag",
                    "Want to loop just one corner? Hold the middle mouse button and drag over the bit you want to watch again."
                );
                Control(
                    "Double-click",
                    "Double-click the bar to stop looping and see the whole run again."
                );
                UI::EndTable();
            }
        }

        void ShowRequestedControls() {
            if (openControls) {
                openControls = false;
                UI::OpenPopup("##record-scrubber-help");
            }
            int width = int(Math::Min(650 * UI::GetScale(), Display::GetWidth() * 0.9f));
            int height = int(Math::Min(540 * UI::GetScale(), Display::GetHeight() * 0.85f));
            UI::SetNextWindowSize(width, height, UI::Cond::Always);
            if (!UI::BeginPopup("##record-scrubber-help")) return;
            UI::SeparatorText("Record Scrubber controls");
            RenderControls();
            UI::EndPopup();
        }
    }
}

[SettingsTab name="General##record-scrubber-general" icon="Cog" order="1"]
void RenderRecordScrubberGeneral() {
    RecordScrubber::App::ShowRequestedControls();
    auto settings = Meta::ExecutingPlugin().GetSettings();
    for (uint i = 0; i < settings.Length; i++) {
        if (settings[i].Category == "General") settings[i].Render();
    }
}

[SettingsTab name="Controls##record-scrubber-controls" icon="Question" order="2"]
void RenderRecordScrubberControls() {
    RecordScrubber::App::openControls = false;
    RecordScrubber::App::RenderControls();
}

[SettingsTab name="Reset##record-scrubber-reset" icon="Undo" order="98"]
void RenderRecordScrubberResetSettingsTab() {
    RecordScrubber::App::ShowRequestedControls();
    if (UI::Button("Restore original home view")) {
        RecordScrubber::App::homeView = vec3(0);
        RecordScrubber::App::defaultView = true;
    }
    UI::Separator();
    if (UI::Button("Reset all settings")) {
        auto settings = Meta::ExecutingPlugin().GetSettings();
        for (uint i = 0; i < settings.Length; i++) {
            settings[i].Reset();
        }
    }
}

[SettingsTab name="Logging##record-scrubber-logging" icon="ListAlt" order="99"]
void RenderRecordScrubberLoggingSettingsTab() {
    RecordScrubber::App::ShowRequestedControls();
    logging::RenderSettingsUI("record-scrubber-logging");
}
