require "spec"
require "citrine/debugger/pcsx2_bridge"
require "citrine/debugger/pine_client"

describe "Solo Oasis PS2 — Full 32-Room Headless PCSX2 Hardware & Loading-Screen Soak" do
  it "boots solo_oasis_ps2.iso, renders loading screens across every transition, tours all 32 rooms, and preserves flat VRAM & SPU2 watermarks" do
    iso_path = "Z:/solo_oasis_ps2/solo_oasis_ps2.iso"
    File.exists?(iso_path).should be_true

    unless Citrine::Debugger::Pcsx2Bridge.available?
      pending! "PCSX2 executable or PS2 BIOS not installed on this host"
    end

    bridge = Citrine::Debugger::Pcsx2Bridge.new
    pine = Citrine::Debugger::PineClient.new
    lines = [] of String
    mounted_rooms = Set(Int32).new
    loading_starts = 0
    unloaded_vram_samples = [] of Int32
    unloaded_spu_samples = [] of Int32
    tour_injected = false
    completed_full_cycle = false
    final_telemetry : Citrine::Debugger::PineClient::TelemetrySnapshot? = nil

    pred = ->(line : String) : Bool {
      lines << line

      if !tour_injected && (md = line.match(/\[SOLO_OASIS\] INIT IPC_ADDR=(\d+)/))
        ipc_addr = md[1].to_u32
        tour_injected = true
        spawn do
          # Wait briefly for PINE TCP port 28011 to accept connections, then enable IPC_AUTO_TOUR (index 13)
          30.times do
            sleep 0.15.seconds
            if pine.write32(ipc_addr + 13_u32 * 4_u32, 1_u32)
              break
            end
          end
        end
      end

      if line.includes?("[SOLO_OASIS] LOADING_START")
        loading_starts += 1
      end

      if md = line.match(/\[SOLO_OASIS\] UNLOADED VRAM_FREE=(\d+) SPU_FREE=(\d+)/)
        unloaded_vram_samples << md[1].to_i
        unloaded_spu_samples << md[2].to_i
      end

      if md = line.match(/\[SOLO_OASIS\] MOUNTED ROOM=(\d+)/)
        rid = md[1].to_i
        if mounted_rooms.size == 32 && rid == 0
          completed_full_cycle = true
          final_telemetry = pine.read_telemetry
        end
        mounted_rooms << rid
      end

      completed_full_cycle
    }

    bridge.spawn_pcsx2(
      iso_path,
      batch: true,
      nogui: true,
      gdb_port: 28011,
      timeout: 110.seconds,
      early_exit_predicate: pred
    ) { |_| }

    bridge.last_panic_message.should be_nil
    mounted_rooms.size.should eq(32)
    (0..31).each do |rid|
      mounted_rooms.includes?(rid).should be_true
    end
    completed_full_cycle.should be_true

    # Every single room entry (initial Boot -> R00 + all 32 transitions R00..R31 -> R00) MUST go through LoadingScreen!
    loading_starts.should be >= 33
    unloaded_vram_samples.size.should be >= 33
    unloaded_spu_samples.size.should be >= 33

    # Verify zero GS VRAM block drift & zero SPU2 RAM drift across the entire 32-room tour!
    baseline_vram = unloaded_vram_samples[1] # After first real room (R00) unload
    final_vram = unloaded_vram_samples.last
    final_vram.should eq(baseline_vram)

    baseline_spu = unloaded_spu_samples[1]
    final_spu = unloaded_spu_samples.last
    final_spu.should eq(baseline_spu)

    if snap = final_telemetry
      snap.canaries_valid?.should be_true
      snap.memory_bounds_valid?.should be_true
    end
  end
end
