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
            if (UI::Button(Icons::Undo + "##restart")) Playback::Seek(mode, 0);
            if (UI::IsItemHovered()) UI::SetTooltip("Restart all playing ghosts");

            UI::SameLine();
            bool paused = Playback::pausedMs >= 0;
            string icon = paused ? Icons::Play : Icons::Pause;
            UI::BeginDisabled(positionMs < 0);
            if (UI::Button(icon + "###toggle-playback")) Playback::TogglePause(mode);
            UI::EndDisabled();
            if (UI::IsItemHovered()) UI::SetTooltip(paused ? "Play" : "Pause");

            UI::SameLine();
            UI::Text(positionMs < 0 ? "-:--.---" : Time::Format(positionMs));
            if (positionMs < 0 && UI::IsItemHovered()) UI::SetTooltip("Seek or restart to sync the clock.");
            UI::SameLine();
            RenderTrack(mode, positionMs, durationMs);
            UI::SameLine();
            UI::TextDisabled(Time::Format(durationMs));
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
                spanMs = Math::Clamp(durationMs / 4, 1, maxZoomMs);
                int maxStartMs = durationMs - spanMs;
                float fraction = Fraction(mouseX);
                if (zoomStartMs < 0 || zoomVersion != Playback::rangeVersion || !hovered) {
                    int start = hovered ? int(double(fraction) * maxStartMs + 0.5) : positionMs - spanMs / 2;
                    zoomStartMs = Math::Clamp(start, 0, maxStartMs);
                    zoomVersion = Playback::rangeVersion;
                } else if (canPan && (fraction < edgeFraction || fraction > 1 - edgeFraction)) {
                    panSpeed = fraction < edgeFraction ? fraction / edgeFraction - 1 : 1 - (1 - fraction) / edgeFraction;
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

        void RenderTrack(CSmArenaRulesMode@ mode, int positionMs, int durationMs) {
            UI::InvisibleButton("##ghost-timeline", vec2(330, 24));
            Track track(UI::GetItemRect(), durationMs);
            if (track.right <= track.left) return;

            bool hovered = UI::IsItemHovered();
            bool clicked = UI::IsItemClicked();
            if (clicked) dragVersion = Playback::rangeVersion;
            bool held = UI::IsItemActive() && dragVersion == Playback::rangeVersion;
            bool dragging = held && UI::IsMouseDragging(UI::MouseButton::Left, 1.0f);
            float mouseX = UI::GetMousePos().x;
            bool ctrl = UI::IsKeyDown(UI::Key::LeftCtrl) || UI::IsKeyDown(UI::Key::RightCtrl);
            if (ctrl || (held && zoomStartMs >= 0)) {
                track.Zoom(positionMs, hovered || held, mouseX, Time::Now, ctrl);
            } else {
                zoomStartMs = -1;
            }

            if (UI::IsItemClicked(UI::MouseButton::Right)) Playback::TogglePause(mode);
            int marker = DrawTrack(track, positionMs, mouseX, hovered && !dragging);
            if (!hovered && !dragging && !clicked) return;

            int targetMs = track.TimeAt(mouseX);
            int limitMs = Math::Min(durationMs, int(mode.Now));
            if (clicked || dragging) {
                if (clicked && marker >= 0) targetMs = Playback::checkpoints[marker];
                Playback::Seek(mode, Math::Min(targetMs, limitMs));
            } else if (!held) {
                float wheel = UI::GetMouseWheelDelta();
                if (wheel != 0 && positionMs >= 0) {
                    int steps = Math::Max(1, int(Math::Abs(wheel)));
                    int stepMs = (wheel > 0 ? steps : -steps) * Math::Clamp(App::wheelStepMs, 1, 1000);
                    int nextMs = int(Math::Clamp(int64(positionMs) + stepMs, int64(0), int64(limitMs)));
                    Playback::Seek(mode, nextMs);
                }
            }

            string hint = Time::Format(Math::Min(targetMs, limitMs));
            if (marker >= 0) hint = "CP " + (marker + 1) + "  " + Time::Format(Playback::checkpoints[marker]);
            if (zoomStartMs >= 0) {
                hint += "   [" + Time::Format(track.firstMs) + " - " + Time::Format(track.firstMs + track.spanMs) + "]";
            }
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
