require "spec"
require "citrine/debugger/pcsx2_bridge"
require "citrine/debugger/pine_client"

describe "Solo Oasis PS2 — Full 32-Room Headless PCSX2 Hardware & Loading-Screen Soak" do
  it "boots solo_oasis_ps2.iso, renders loading screens across every transition, tours all 32 rooms, and preserves flat VRAM & SPU2 watermarks" do
    iso_path = if env_iso = ENV["SOLO_OASIS_ISO"]?
                 env_iso
               elsif File.exists?(File.expand_path("../main.cbcsym", __DIR__))
                 File.expand_path("../solo_oasis_ps2.iso", __DIR__)
               else
                 # Retail `--release` strips console telemetry logs; build a telemetry-enabled soak ISO in `build/`.
                 soak_iso = File.expand_path("../build/solo_oasis_soak.iso", __DIR__)
                 ext = {% if flag?(:win32) %}".exe"{% else %}""{% end %}
                 citrine_bin = File.expand_path("../../citrine/bin/citrine#{ext}", __DIR__)
                 Dir.mkdir_p(File.dirname(soak_iso))
                 Process.run(citrine_bin, ["iso", "main.cr", "-o", soak_iso], chdir: File.expand_path("..", __DIR__), output: Process::Redirect::Close, error: Process::Redirect::Inherit).success?.should be_true
                 soak_iso
               end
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
    unloaded_mapped_samples = [] of Int32
    tour_injected = false
    tour_confirmed = false
    completed_laps = 0
    completed_full_cycle = false
    lap1_telemetry : Citrine::Debugger::PineClient::TelemetrySnapshot? = nil
    final_telemetry : Citrine::Debugger::PineClient::TelemetrySnapshot? = nil

    pred = ->(line : String) : Bool {
      lines << line

      if line.includes?("[SOLO_OASIS] AUTO_TOUR=1")
        tour_confirmed = true
      end

      if !tour_injected && line.includes?("[SOLO_OASIS] INIT")
        tour_injected = true
        spawn do
          # Wait for PINE IPC port 28011, then send the `Select + L3 + R3 (0x0007) + Triangle (0x1000)` auto-tour chord!
          30.times do
            break if pine.available?
            sleep 0.15.seconds
          end
          10.times do
            break if tour_confirmed
            if pine.hold_buttons(0x0007_u16)
              pine.tap_button(0x1000_u16)
            end
            sleep 0.65.seconds
          end
          pine.release_buttons
        end
      end

      if line.includes?("[SOLO_OASIS] LOADING_START")
        loading_starts += 1
      end

      if md = line.match(/\[SOLO_OASIS\] UNLOADED VRAM_FREE=(\d+) SPU_FREE=(\d+)(?: MAPPED_B=(\d+))?/)
        unloaded_vram_samples << md[1].to_i
        unloaded_spu_samples << md[2].to_i
        if mb = md[3]?
          unloaded_mapped_samples << mb.to_i
        end
      end

      if md = line.match(/\[SOLO_OASIS\] MOUNTED ROOM=(\d+)/)
        rid = md[1].to_i
        if mounted_rooms.size == 32 && rid == 0
          completed_laps += 1
          if completed_laps == 1
            lap1_telemetry = pine.read_telemetry
          elsif completed_laps >= 2
            completed_full_cycle = true
            final_telemetry = pine.read_telemetry
          end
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
      timeout: 180.seconds,
      early_exit_predicate: pred
    ) { |_| }

    bridge.last_panic_message.should be_nil
    tour_confirmed.should be_true
    mounted_rooms.size.should eq(32)
    (0..31).each do |rid|
      mounted_rooms.includes?(rid).should be_true
    end
    completed_laps.should be >= 2
    completed_full_cycle.should be_true

    # Every single room entry across 2 full 32-room laps (65+ mounts!) MUST go through LoadingScreen!
    loading_starts.should be >= 65
    unloaded_vram_samples.size.should be >= 65
    unloaded_spu_samples.size.should be >= 65

    # Verify zero GS VRAM block drift & zero SPU2 RAM drift across all 64+ room transitions!
    baseline_vram = unloaded_vram_samples[1] # After first real room (R00) unload
    final_vram = unloaded_vram_samples.last
    final_vram.should eq(baseline_vram)

    baseline_spu = unloaded_spu_samples[1]
    final_spu = unloaded_spu_samples.last
    final_spu.should eq(baseline_spu)

    # Verify SPRAM_HEAP_TOP (mapped_heap_bytes) stays completely bounded without upward ratcheting!
    unless unloaded_mapped_samples.empty?
      unloaded_mapped_samples.max.should be < 4_194_304
    end

    if (snap1 = lap1_telemetry) && (snap2 = final_telemetry)
      snap2.canaries_valid?.should be_true
      snap2.memory_bounds_valid?.should be_true
      snap2.mapped_heap_bytes.should be < 4_194_304_u32
      snap2.mapped_heap_bytes.should be <= (snap1.mapped_heap_bytes + 65_536_u32)
    elsif snap = final_telemetry
      snap.canaries_valid?.should be_true
      snap.memory_bounds_valid?.should be_true
      snap.mapped_heap_bytes.should be < 4_194_304_u32
    end
  end
end
