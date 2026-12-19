namespace GhostSeeker {
    namespace Ui {
        const int maxZoomMs = 10000;
        const float edgeFraction = 0.05f;
        uint dragVersion = 0;
        uint zoomVersion = 0;
        double zoomStartMs = -1;
        uint64 lastZoomAt = 0;

        void RenderTimeline(CSmArenaRulesMode@ mode) {
            int durationMs = Playback::durationMs;
            int positionMs = Playback::Position(int(mode.Now));
            if (UI::Button(Icons::Undo + "##restart")) Playback::Seek(mode, Playback::loopStartMs);
            if (UI::IsItemHovered()) {
                UI::SetTooltip(Playback::loopSpanMs > 0 ? "Restart section" : "Restart all playing ghosts");
            }
            UI::SameLine();
            bool paused = Playback::pausedMs >= 0;
            string icon = paused ? Icons::Play : Icons::Pause;
            UI::BeginDisabled(positionMs < 0);
            if (UI::Button(icon + "###toggle-playback")) Playback::TogglePause(mode);
            UI::EndDisabled();
            if (UI::IsItemHovered()) UI::SetTooltip(paused ? "Play" : "Pause");

            UI::SameLine();
            RenderTimestamp(mode, positionMs);
            UI::SameLine();
            RenderTrack(mode, positionMs, durationMs);
            UI::SameLine();
            string loopIcon = Playback::loopSpanMs > 0 ? Icons::Refresh + " " : "";
            UI::TextDisabled(loopIcon + Time::Format(durationMs));
        }

        class Track {
            float left;
            float right;
            float y;
            float radius;
            int firstMs = 0;
            int spanMs;
            bool showEdges = false;
            float panSpeed = 0;

            Track(const vec4 &in rect, int durationMs) {
                radius = rect.w * 0.22f;
                left = rect.x + radius;
                right = rect.x + rect.z - radius;
                y = rect.y + rect.w * 0.5f;
                spanMs = durationMs;
            }

            float Fraction(float x) {
                return Math::Clamp((x - left) / (right - left), 0.0f, 1.0f);
            }

            int TimeAt(float x) {
                return firstMs + int(double(Fraction(x)) * spanMs + 0.5);
            }

            float X(int timeMs) {
                return left + (right - left) * (float(timeMs - firstMs) / spanMs);
            }

            void Zoom(int positionMs, bool hovered, float mouseX, uint64 now, bool canPan) {
                showEdges = canPan;
                int durationMs = spanMs;
                bool looping = Playback::loopSpanMs > 0;
                spanMs = looping ? Playback::loopSpanMs : Math::Clamp(durationMs / 4, 1, maxZoomMs);
                int maxStartMs = durationMs - spanMs;
                float fraction = Fraction(mouseX);
                if (zoomStartMs < 0 ||
                    zoomVersion != Playback::rangeVersion ||
                    (!hovered && !looping)
                ) {
                    int start = hovered ? int(double(fraction) * maxStartMs + 0.5) : positionMs - spanMs / 2;
                    zoomStartMs = Math::Clamp(start, 0, maxStartMs);
                    zoomVersion = Playback::rangeVersion;
                } else if (canPan &&
                    hovered &&
                    (fraction < edgeFraction || fraction > 1 - edgeFraction)
                ) {
                    panSpeed = fraction < edgeFraction ?
                        fraction / edgeFraction - 1 :
                        1 - (1 - fraction) / edgeFraction;
                    uint64 elapsedMs = now - lastZoomAt;
                    if (elapsedMs <= 100) {
                        double deltaMs = double(panSpeed) * spanMs * double(elapsedMs) / 1000.0;
                        zoomStartMs = Math::Clamp(zoomStartMs + deltaMs, double(0), double(maxStartMs));
                    }
                }
                lastZoomAt = now;
                firstMs = int(zoomStartMs + 0.5);
            }
        }

        Selection@ selection;

        class Selection {
            uint version;
            int firstMs;
            int spanMs;
            int anchorMs;
            float anchorX;
            bool dragged = false;

            Selection(Track@ track, float mouseX) {
                version = Playback::rangeVersion;
                firstMs = track.firstMs;
                spanMs = track.spanMs;
                anchorMs = track.TimeAt(mouseX);
                anchorX = mouseX;
            }
        }

        void RenderSelection(CSmArenaRulesMode@ mode, Track@ track, int positionMs, float mouseX) {
            track.firstMs = selection.firstMs;
            track.spanMs = selection.spanMs;
            track.showEdges = false;
            DrawTrack(track, positionMs, mouseX, false);
            int cursorMs = track.TimeAt(mouseX);
            int fromMs = Math::Min(selection.anchorMs, cursorMs);
            int toMs = Math::Max(selection.anchorMs, cursorMs);
            if (Math::Abs(mouseX - selection.anchorX) >= 3 * UI::GetScale()) selection.dragged = true;

            if (UI::IsItemActive() || UI::IsMouseDown(UI::MouseButton::Middle)) {
                if (selection.dragged) DrawSelection(track, fromMs, toMs);
                return;
            }

            if (UI::IsItemDeactivated()) FinishSelection(mode, fromMs, toMs);
            @selection = null;
        }

        void FinishSelection(CSmArenaRulesMode@ mode, int fromMs, int toMs) {
            if (selection.dragged) {
                if (!Playback::StartLoop(mode, fromMs, toMs)) return;
            } else if (Playback::loopSpanMs > 0) {
                Playback::StopLoop();
                zoomStartMs = -1;
                return;
            } else if (!Playback::StartSection(mode, selection.anchorMs)) {
                UI::SetTooltip("No checkpoint section here. Middle-drag to choose a loop.");
                return;
            }
            zoomStartMs = Playback::loopStartMs;
            zoomVersion = Playback::rangeVersion;
            lastZoomAt = Time::Now;
        }

        void DrawSelection(Track@ track, int fromMs, int toMs) {
            auto draw = UI::GetWindowDrawList();
            float x1 = track.X(fromMs);
            float x2 = track.X(toMs);
            float height = track.radius * 1.8f;
            float y = track.y;
            vec4 color = vec4(0.4f, 1, 0.82f, 1);
            draw.AddLine(vec2(x1, y), vec2(x2, y), vec4(0.15f, 0.9f, 0.65f, 0.35f), height * 2);
            draw.AddLine(vec2(x1, y - height), vec2(x1, y + height), color, 2);
            draw.AddLine(vec2(x2, y - height), vec2(x2, y + height), color, 2);
            string range = Time::Format(fromMs) + " - " + Time::Format(toMs);
            UI::SetTooltip(range + "  (" + Time::Format(toMs - fromMs) + ")");
        }

        void RenderTrack(CSmArenaRulesMode@ mode, int positionMs, int durationMs) {
            auto buttons = UI::ButtonFlags::MouseButtonLeft | UI::ButtonFlags::MouseButtonMiddle;
            UI::InvisibleButton("##ghost-timeline", vec2(330, 24), buttons);
            Track track(UI::GetItemRect(), durationMs);
            if (track.right <= track.left) return;

            bool hovered = UI::IsItemHovered();
            bool clicked = UI::IsItemClicked();
            if (clicked) dragVersion = Playback::rangeVersion;
            bool held = UI::IsItemActive() &&
                        UI::IsMouseDown(UI::MouseButton::Left) &&
                        dragVersion == Playback::rangeVersion;
            bool dragging = held && UI::IsMouseDragging(UI::MouseButton::Left, 1.0f);
            float mouseX = UI::GetMousePos().x;
            if (selection !is null) {
                if (selection.version == Playback::rangeVersion && !clicked) {
                    RenderSelection(mode, track, positionMs, mouseX);
                    return;
                }
                @selection = null;
            }

            bool ctrl = UI::IsKeyDown(UI::Key::LeftCtrl) || UI::IsKeyDown(UI::Key::RightCtrl);
            bool canPan = ctrl || Playback::loopSpanMs > 0;
            if (canPan || (held && zoomStartMs >= 0)) {
                track.Zoom(positionMs, hovered || held, mouseX, Time::Now, canPan);
                if (Playback::loopSpanMs > 0) {
                    Playback::MoveLoop(mode, track.firstMs);
                    track.firstMs = Playback::loopStartMs;
                }
            } else {
                zoomStartMs = -1;
            }

            if (!held && UI::IsItemClicked(UI::MouseButton::Middle)) {
                @selection = Selection(track, mouseX);
                DrawTrack(track, positionMs, mouseX, false);
                return;
            }

            if (UI::IsItemClicked(UI::MouseButton::Right)) Playback::TogglePause(mode);
            int marker = DrawTrack(track, positionMs, mouseX, hovered && !dragging);
            if (!hovered &&
                !dragging &&
                !clicked
            ) return;

            int targetMs = track.TimeAt(mouseX);
            int limitMs = Math::Min(durationMs, int(mode.Now));
            if (clicked || dragging) {
                if (clicked && marker >= 0) targetMs = Playback::checkpoints[marker];
                Playback::Seek(mode, Math::Min(targetMs, limitMs));
            } else if (!held) {
                float wheel = UI::GetMouseWheelDelta();
                if (wheel != 0 && positionMs >= 0) {
                    int steps = Math::Max(1, int(Math::Abs(wheel)));
                    int stepMs = (wheel > 0 ? steps :-steps) * Math::Clamp(App::wheelStepMs, 1, 1000);
                    int nextMs = int(Math::Clamp(int64(positionMs) + stepMs, int64(0), int64(limitMs)));
                    Playback::Seek(mode, nextMs);
                }
            }

            string hint = Time::Format(Math::Min(targetMs, limitMs));
            if (marker >= 0) hint = "CP " + (marker + 1) + "  " + Time::Format(Playback::checkpoints[marker]);
            if (zoomStartMs >= 0) {
                hint += "   [" + Time::Format(track.firstMs) + " - " + Time::Format(track.firstMs + track.spanMs) + "]";
            }
            if (Playback::loopSpanMs > 0) hint += "\nMiddle-click to stop looping";
            UI::SetTooltip(hint);
        }

        void DrawEdge(UI::DrawList@ draw, Track@ track, int direction, bool available) {
            float radius = track.radius;
            float outer = direction < 0 ? track.left - radius : track.right + radius;
            float inner = outer - direction * (radius + (track.right - track.left) * edgeFraction);
            float speed = available ? Math::Max(0.0f, direction * track.panSpeed) : 0.0f;
            float alpha = available ? 0.23f + 0.42f * speed : 0.08f;
            float y = track.y;
            vec4 tint = vec4(0.20f, 0.85f, 1, alpha);
            vec4 ink = vec4(0.58f, 0.95f, 1, available ? 0.8f + 0.2f * speed : 0.3f);
            draw.AddLine(vec2(outer, y), vec2(inner, y), tint, radius * 4);
            draw.AddLine(vec2(inner, y - radius * 2), vec2(inner, y + radius * 2), ink, radius * 0.25f);
            float center = (inner + outer) * 0.5f;
            float offset = direction * radius * 0.55f;
            vec2 tip(center + offset, y);
            draw.AddLine(vec2(center - offset, y - radius), tip, ink, radius * 0.4f);
            draw.AddLine(tip, vec2(center - offset, y + radius), ink, radius * 0.4f);
        }

        int DrawTrack(Track@ track, int positionMs, float mouseX, bool active) {
            auto draw = UI::GetWindowDrawList();
            float y = track.y;
            float radius = track.radius;
            float thickness = radius * 0.7f;
            vec4 accent = active ? vec4(0.9f, 0.9f, 0.9f, 1) : vec4(0.75f, 0.82f, 0.92f, 1);
            vec4 base = zoomStartMs >= 0 ? vec4(0.22f, 0.65f, 0.76f, 0.8f) : vec4(0.48f, 0.54f, 0.62f, 0.55f);
            draw.AddLine(vec2(track.left, y), vec2(track.right, y), base, thickness);
            int endMs = track.firstMs + track.spanMs;
            if (positionMs > track.firstMs) {
                float x = track.X(Math::Min(positionMs, endMs));
                draw.AddLine(vec2(track.left, y), vec2(x, y), accent, thickness);
            }
            if (track.showEdges) {
                DrawEdge(draw, track, -1, track.firstMs > 0);
                DrawEdge(draw, track, 1, endMs < Playback::durationMs);
            }

            float nearest = radius;
            int marker = -1;
            for (uint i = 0; i < Playback::checkpoints.Length; i++) {
                int splitMs = Playback::checkpoints[i];
                if (splitMs < track.firstMs) continue;
                if (splitMs > endMs) break;
                float x = track.X(splitMs);
                float distance = Math::Abs(mouseX - x);
                if (active && distance < nearest) {
                    marker = int(i);
                    nearest = distance;
                }

                float height = radius * 1.35f;
                draw.AddLine(vec2(x, y - height), vec2(x, y + height), vec4(1, 0.78f, 0.34f, 1), radius * 0.4f);
            }
            if (positionMs >= track.firstMs && positionMs <= endMs) {
                draw.AddCircleFilled(vec2(track.X(positionMs), y), radius, accent);
            }
            return marker;
        }
    }
}
