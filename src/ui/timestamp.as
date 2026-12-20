namespace RecordScrubber {
    namespace Ui {
        bool editingTime = false;
        bool focusTime = false;
        string timeInput;
        string timeError;

        int ParseTimestamp(const string &in input) {
            string text = input.Trim().Replace(",", ".");
            if (text.Length == 0 || text.Length > 16) return -1;

            auto parts = text.Split(".");
            if (parts.Length > 2) return -1;
            int fractionMs = 0;
            if (parts.Length == 2) {
                if (!Regex::IsMatch(parts[1], "^[0-9]{1,3}$")) return -1;
                fractionMs = Text::ParseInt((parts[1] + "00").SubStr(0, 3));
            }

            auto fields = parts[0].Split(":");
            if (fields.Length > 3) return -1;
            int64 seconds = 0;
            for (uint i = 0; i < fields.Length; i++) {
                if (!Regex::IsMatch(fields[i], "^[0-9]{1,7}$")) return -1;
                int value = Text::ParseInt(fields[i]);
                if (i > 0 && (fields[i].Length > 2 || value >= 60)) return -1;
                seconds = seconds * 60 + value;
            }

            int64 timeMs = seconds * 1000 + fractionMs;
            return timeMs <= 0x7fffffff ? int(timeMs) :-1;
        }

        void RenderTimestamp(CSmArenaRulesMode@ mode, int positionMs) {
            if (!editingTime) {
                string label = positionMs < 0 ? "-:--.---" : Time::Format(positionMs);
                UI::PushStyleColor(UI::Col::Button, vec4(0));
                bool clicked = UI::Button(label + "###scrub-time-button");
                UI::PopStyleColor();
                if (UI::IsItemHovered()) UI::SetTooltip("Click to enter a time or checkpoint (e.g. cp 45)");
                if (clicked) {
                    timeInput = positionMs < 0 ? "" : label;
                    timeError = "";
                    editingTime = true;
                    focusTime = true;
                }
                return;
            }

            if (focusTime) UI::SetKeyboardFocusHere();
            focusTime = false;
            UI::SetNextItemWidth(108 * guiScale);
            bool submitted = false;
            auto flags = UI::InputTextFlags::AutoSelectAll | UI::InputTextFlags::EnterReturnsTrue;
            string value = UI::InputText("##scrub-time", timeInput, submitted, flags);
            if (value != timeInput) timeError = "";
            timeInput = value;
            if (UI::IsKeyPressed(UI::Key::Escape)) {
                editingTime = false;
            } else if (submitted) {
                SubmitTimestamp(mode);
            } else if (UI::IsItemDeactivated()) {
                editingTime = false;
            }
            if (editingTime && timeError.Length > 0) UI::SetTooltip(timeError);
        }

        void SubmitTimestamp(CSmArenaRulesMode@ mode) {
            string text = timeInput.Trim();
            int targetMs;
            if (text.ToLower().StartsWith("cp")) {
                string number = text.SubStr(2).Trim();
                uint count = Playback::checkpoints.Length;
                int cp = Regex::IsMatch(number, "^[0-9]{1,9}$") ? Text::ParseInt(number) : 0;
                if (cp < 1 || uint(cp) > count) {
                    timeError = count == 0 ?
                        "This ghost has no checkpoints" :
                        "Enter cp followed by a number from 1 to " + count;
                    focusTime = true;
                    return;
                }
                targetMs = Playback::checkpoints[cp - 1];
            } else {
                targetMs = ParseTimestamp(text);
            }
            int limitMs = Playback::ScrubLimit(mode);
            if (targetMs < 0 || targetMs > limitMs) {
                timeError = targetMs < 0 ? "Enter seconds, m:ss.mmm or cp 45" : "Latest time: " + Time::Format(limitMs);
                if (targetMs > limitMs && targetMs <= Playback::durationMs) timeError += "\n" +
                                                                                         Playback::UnlockStatus(Playback::CanUnlock(mode));
                focusTime = true;
                return;
            }

            Playback::JumpTo(mode, targetMs);
            editingTime = false;
        }
    }
}
