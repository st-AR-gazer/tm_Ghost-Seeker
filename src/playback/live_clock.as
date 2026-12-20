namespace RecordScrubber {
    namespace Playback {
        bool offsetsBlocked = false;
        bool layoutChecked = false;

        void BlockOffsets(const string &in reason) {
            if (offsetsBlocked) return;
            offsetsBlocked = true;
            log(
                "Disabled Dev offsets until plugin reload. " + reason,
                LogLevel::Warning,
                9,
                "RecordScrubber::Playback::BlockOffsets"
            );
        }

        bool MatchesLayout(const string &in typeName, uint size, const string &in field, uint offset) {
            auto type = Reflection::GetType(typeName);
            if (type is null || type.Size != size) return false;
            auto member = type.GetMember(field);
            return member !is null && member.Offset == offset;
        }

        bool OffsetsAvailable() {
            if (!App::allowMemoryFallback || offsetsBlocked) return false;
            if (layoutChecked) return true;
            if (!MatchesLayout("ISceneVis", 3560, "HackScene", 2352) ||
                !MatchesLayout("CGameCtnMediaClipPlayer", 840, "EdMediaTracks", 104) ||
                !MatchesLayout("NGameGhostClips_SMgr", 160, "Ghosts", 112) ||
                !MatchesLayout("NGameGhostClips_SClipPlayerGhost", 192, "GhostModel", 16) ||
                !MatchesLayout("CGamePlaygroundUIConfig", 616, "SpectatorCamAutoLatitude", 464) ||
                !MatchesLayout("CGameGhostScript", 56, "Result", 40)
            ) {
                BlockOffsets("Unexpected Trackmania memory layout.");
                return false;
            }
            layoutChecked = true;
            return true;
        }

        uint64 ClipManager() {
            if (!OffsetsAvailable()) return 0;
            auto scene = GetApp().GameScene;
            if (scene is null) return 0;
            auto managerType = Reflection::GetType("NGameGhostClips_SMgr");
            uint list = Reflection::GetType("ISceneVis").GetMember("HackScene").Offset - 24;
            uint count = Dev::GetOffsetUint32(scene, list + 8);
            uint64 entries = Dev::GetOffsetUint64(scene, list);
            if (entries == 0 || count == 0) return 0;
            if (count > 256 || entries % 8 != 0) {
                BlockOffsets("Invalid scene manager list.");
                return 0;
            }
            for (uint i = 0; i < count; i++) {
                uint64 entry = entries + i * 24;
                if (Dev::SafeReadUint32(entry) != managerType.ID) continue;
                uint slot = Dev::SafeReadUint32(entry + 16);
                uint64 manager = Dev::SafeReadUint64(entry + 8);
                if (manager == 0) return 0;
                if (slot >= scene.MgrMetaPtrs.Length || manager != Dev::GetOffsetUint64(scene.MgrMetaPtrs[slot], 0)) {
                    BlockOffsets("Ghost manager slot mismatch.");
                    return 0;
                }
                return manager;
            }
            return 0;
        }

        int LiveStart(CSmArenaRulesMode@ mode) {
            if (!HasSingleTarget()) return -1;
            try {
                uint64 manager = ClipManager();
                if (manager == 0) return -1;
                uint64 player = Dev::SafeReadUint64(manager + 0x30);
                if (player == 0) player = Dev::SafeReadUint64(manager + 0x50);
                if (player == 0) return -1;
                uint start = Dev::SafeReadUint32(player + 0x318);
                if (start > mode.Now || mode.Now - start > uint(durationMs)) return -1;

                float seconds = Dev::SafeReadFloat(player + 0x1B4);
                if (Math::Abs(seconds * 1000 - float(mode.Now - start)) <= 100) return int(start);
            } catch {
                BlockOffsets(getExceptionInfo());
            }
            return -1;
        }

        CGameGhostScript@ MatchSpectator(CSmArenaRulesMode@ mode, const array<CGameGhostScript@> &in runs) {
            if (!HasSingleTarget()) return null;
            try {
                uint64 manager = ClipManager();
                if (manager == 0) return null;
                auto clip = Reflection::GetType("NGameGhostClips_SClipPlayerGhost");
                auto list = Reflection::GetType("NGameGhostClips_SMgr").GetMember("Ghosts");
                auto model = clip.GetMember("GhostModel");
                if (instanceId == noGhost) {
                    auto camera = Reflection::GetType("CGamePlaygroundUIConfig").GetMember("SpectatorCamAutoLatitude");
                    auto config = mode.UIManager.UIAll;
                    if (Dev::GetOffsetUint32(config, camera.Offset - 24) != 6) return null;
                    instanceId = Dev::GetOffsetUint32(config, camera.Offset - 20);
                }

                uint64 pool = manager + list.Offset;
                uint64 clips = Dev::SafeReadUint64(pool);
                uint64 slots = Dev::SafeReadUint64(pool + 16);
                uint count = Dev::SafeReadUint32(pool + 8);
                uint capacity = Dev::SafeReadUint32(pool + 32);
                uint slot = instanceId & 0xfffff;
                if (clips == 0 ||
                    slots == 0 ||
                    count == 0 ||
                    count > capacity ||
                    capacity > 0x100000 ||
                    count > 4096 ||
                    slot >= capacity ||
                    count != Dev::SafeReadUint32(pool + 28)
                ) return null;
                uint entry = Dev::SafeReadUint32(slots + slot * 4);
                if ((entry >> 24) != (instanceId >> 24)) return null;
                for (uint i = 0; i < count; i++) {
                    if (Dev::SafeReadUint32(slots + (capacity + i) * 4) != slot) continue;
                    uint64 address = Dev::SafeReadUint64(clips + i * clip.Size + model.Offset);
                    if (address == 0) return null;
                    for (uint j = 0; j < runs.Length; j++) {
                        if (Dev::GetOffsetUint64(runs[j], 0x20) == address) return runs[j];
                    }
                    break;
                }
                return null;
            } catch {
                BlockOffsets(getExceptionInfo());
                return null;
            }
        }
    }
}
