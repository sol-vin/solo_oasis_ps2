# Solo Oasis : Unlimited Places — PlayStation 2 Edition (`solo_oasis_ps2`)
# Ported from Godot 4.7 (`soupjam_2026`) to Citrine PS2 Engine.
#
# Architecture:
# - Code-first contiguous DVD layout (`Citrine.disc_layout`): Global boot UI in `GLOBAL.PAK`,
#   and every one of the 32 rooms packed into its own single unbroken contiguous LBA zone
#   (`R00.PAK` .. `R31.PAK`: `[COV1 .OVL -> Static 3D/Texture/VAG Assets -> SPU2 .CAS Stream]`).
# - Strictly 1 room's `COV1` code overlay and `:room` GS VRAM / EE RAM / SPU2 SFX reside in
#   PlayStation 2 memory at any moment.
# - Dedicated double-buffered PS2 Loading Screens rendered across EVERY transition
#   (Boot Intro -> `R00`, and every room-to-room transition across all 32 rooms).

require "citrine"
require "citrine/math"
require "citrine/gl"
require "citrine/audio"
require "./src/generated/rooms_meta"
require "./src/shared/ipc"
require "./src/shared/loading_screen"

# -----------------------------------------------------------------------------
# Code-First Contiguous Per-Room DVD Layout Declaration
# -----------------------------------------------------------------------------
Citrine.disc_layout do
  media :dvd
  contiguous_zones!

  zone :global_boot, pack: "GLOBAL.PAK", contiguous: true do
    place "assets/global/**"
  end

  room :r00_starting_room, pack: "R00.PAK" do
    overlay 1, "src/rooms/r00_starting_room.cr", "ovl/r00.ovl"
    place "assets/rooms/r00_starting_room/**"
    stream "assets/rooms/r00_starting_room/*.cas"
  end

  room :r01_unknown_caller, pack: "R01.PAK" do
    overlay 2, "src/rooms/r01_unknown_caller.cr", "ovl/r01.ovl"
    place "assets/rooms/r01_unknown_caller/**"
    stream "assets/rooms/r01_unknown_caller/*.cas"
  end

  room :r02_dungeon1, pack: "R02.PAK" do
    overlay 3, "src/rooms/r02_dungeon1.cr", "ovl/r02.ovl"
    place "assets/rooms/r02_dungeon1/**"
    stream "assets/rooms/r02_dungeon1/*.cas"
  end

  room :r03_flyaway, pack: "R03.PAK" do
    overlay 4, "src/rooms/r03_flyaway.cr", "ovl/r03.ovl"
    place "assets/rooms/r03_flyaway/**"
    stream "assets/rooms/r03_flyaway/*.cas"
  end

  room :r04_pineapple, pack: "R04.PAK" do
    overlay 5, "src/rooms/r04_pineapple.cr", "ovl/r04.ovl"
    place "assets/rooms/r04_pineapple/**"
    stream "assets/rooms/r04_pineapple/*.cas"
  end

  room :r05_sad_cactus, pack: "R05.PAK" do
    overlay 6, "src/rooms/r05_sad_cactus.cr", "ovl/r05.ovl"
    place "assets/rooms/r05_sad_cactus/**"
    stream "assets/rooms/r05_sad_cactus/*.cas"
  end

  room :r06_topple, pack: "R06.PAK" do
    overlay 7, "src/rooms/r06_topple.cr", "ovl/r06.ovl"
    place "assets/rooms/r06_topple/**"
    stream "assets/rooms/r06_topple/*.cas"
  end

  room :r07_space_room, pack: "R07.PAK" do
    overlay 8, "src/rooms/r07_space_room.cr", "ovl/r07.ovl"
    place "assets/rooms/r07_space_room/**"
    stream "assets/rooms/r07_space_room/*.cas"
  end

  room :r08_dungeon2, pack: "R08.PAK" do
    overlay 9, "src/rooms/r08_dungeon2.cr", "ovl/r08.ovl"
    place "assets/rooms/r08_dungeon2/**"
    stream "assets/rooms/r08_dungeon2/*.cas"
  end

  room :r09_satan, pack: "R09.PAK" do
    overlay 10, "src/rooms/r09_satan.cr", "ovl/r09.ovl"
    place "assets/rooms/r09_satan/**"
    stream "assets/rooms/r09_satan/*.cas"
  end

  room :r10_a_sunday_drive, pack: "R10.PAK" do
    overlay 11, "src/rooms/r10_a_sunday_drive.cr", "ovl/r10.ovl"
    place "assets/rooms/r10_a_sunday_drive/**"
    stream "assets/rooms/r10_a_sunday_drive/*.cas"
  end

  room :r11_always_listening, pack: "R11.PAK" do
    overlay 12, "src/rooms/r11_always_listening.cr", "ovl/r11.ovl"
    place "assets/rooms/r11_always_listening/**"
    stream "assets/rooms/r11_always_listening/*.cas"
  end

  room :r12_skull, pack: "R12.PAK" do
    overlay 13, "src/rooms/r12_skull.cr", "ovl/r12.ovl"
    place "assets/rooms/r12_skull/**"
    stream "assets/rooms/r12_skull/*.cas"
  end

  room :r13_crystal, pack: "R13.PAK" do
    overlay 14, "src/rooms/r13_crystal.cr", "ovl/r13.ovl"
    place "assets/rooms/r13_crystal/**"
    stream "assets/rooms/r13_crystal/*.cas"
  end

  room :r14_ghost_room, pack: "R14.PAK" do
    overlay 15, "src/rooms/r14_ghost_room.cr", "ovl/r14.ovl"
    place "assets/rooms/r14_ghost_room/**"
    stream "assets/rooms/r14_ghost_room/*.cas"
  end

  room :r15_medieval, pack: "R15.PAK" do
    overlay 16, "src/rooms/r15_medieval.cr", "ovl/r15.ovl"
    place "assets/rooms/r15_medieval/**"
    stream "assets/rooms/r15_medieval/*.cas"
  end

  room :r16_architect, pack: "R16.PAK" do
    overlay 17, "src/rooms/r16_architect.cr", "ovl/r16.ovl"
    place "assets/rooms/r16_architect/**"
    stream "assets/rooms/r16_architect/*.cas"
  end

  room :r17_ready, pack: "R17.PAK" do
    overlay 18, "src/rooms/r17_ready.cr", "ovl/r17.ovl"
    place "assets/rooms/r17_ready/**"
    stream "assets/rooms/r17_ready/*.cas"
  end

  room :r18_bathroom, pack: "R18.PAK" do
    overlay 19, "src/rooms/r18_bathroom.cr", "ovl/r18.ovl"
    place "assets/rooms/r18_bathroom/**"
    stream "assets/rooms/r18_bathroom/*.cas"
  end

  room :r19_helicopter, pack: "R19.PAK" do
    overlay 20, "src/rooms/r19_helicopter.cr", "ovl/r19.ovl"
    place "assets/rooms/r19_helicopter/**"
    stream "assets/rooms/r19_helicopter/*.cas"
  end

  room :r20_marblewolf, pack: "R20.PAK" do
    overlay 21, "src/rooms/r20_marblewolf.cr", "ovl/r20.ovl"
    place "assets/rooms/r20_marblewolf/**"
    stream "assets/rooms/r20_marblewolf/*.cas"
  end

  room :r21_flatgrass, pack: "R21.PAK" do
    overlay 22, "src/rooms/r21_flatgrass.cr", "ovl/r21.ovl"
    place "assets/rooms/r21_flatgrass/**"
    stream "assets/rooms/r21_flatgrass/*.cas"
  end

  room :r22_wraths_room, pack: "R22.PAK" do
    overlay 23, "src/rooms/r22_wraths_room.cr", "ovl/r22.ovl"
    place "assets/rooms/r22_wraths_room/**"
    stream "assets/rooms/r22_wraths_room/*.cas"
  end

  room :r23_workplace_2025_gh, pack: "R23.PAK" do
    overlay 24, "src/rooms/r23_workplace_2025_gh.cr", "ovl/r23.ovl"
    place "assets/rooms/r23_workplace_2025_gh/**"
    stream "assets/rooms/r23_workplace_2025_gh/*.cas"
  end

  room :r24_error, pack: "R24.PAK" do
    overlay 25, "src/rooms/r24_error.cr", "ovl/r24.ovl"
    place "assets/rooms/r24_error/**"
    stream "assets/rooms/r24_error/*.cas"
  end

  room :r25_how_to_strip_your_baby, pack: "R25.PAK" do
    overlay 26, "src/rooms/r25_how_to_strip_your_baby.cr", "ovl/r25.ovl"
    place "assets/rooms/r25_how_to_strip_your_baby/**"
    stream "assets/rooms/r25_how_to_strip_your_baby/*.cas"
  end

  room :r26_i_make_a_good_soup, pack: "R26.PAK" do
    overlay 27, "src/rooms/r26_i_make_a_good_soup.cr", "ovl/r26.ovl"
    place "assets/rooms/r26_i_make_a_good_soup/**"
    stream "assets/rooms/r26_i_make_a_good_soup/*.cas"
  end

  room :r27_this_scene_took_12_hours_to_make, pack: "R27.PAK" do
    overlay 28, "src/rooms/r27_this_scene_took_12_hours_to_make.cr", "ovl/r27.ovl"
    place "assets/rooms/r27_this_scene_took_12_hours_to_make/**"
    stream "assets/rooms/r27_this_scene_took_12_hours_to_make/*.cas"
  end

  room :r28_train, pack: "R28.PAK" do
    overlay 29, "src/rooms/r28_train.cr", "ovl/r28.ovl"
    place "assets/rooms/r28_train/**"
    stream "assets/rooms/r28_train/*.cas"
  end

  room :r29_thebuns, pack: "R29.PAK" do
    overlay 30, "src/rooms/r29_thebuns.cr", "ovl/r29.ovl"
    place "assets/rooms/r29_thebuns/**"
    stream "assets/rooms/r29_thebuns/*.cas"
  end

  room :r30_the_press_conference, pack: "R30.PAK" do
    overlay 31, "src/rooms/r30_the_press_conference.cr", "ovl/r30.ovl"
    place "assets/rooms/r30_the_press_conference/**"
    stream "assets/rooms/r30_the_press_conference/*.cas"
  end

  room :r31_credits, pack: "R31.PAK" do
    overlay 32, "src/rooms/r31_credits.cr", "ovl/r31.ovl"
    place "assets/rooms/r31_credits/**"
    stream "assets/rooms/r31_credits/*.cas"
  end
end

module SoloOasis
  class HostShell
    STATE_LOADING = 1
    STATE_PLAYING = 2

    PAUSE_MAIN     = 0
    PAUSE_OPTIONS  = 1
    PAUSE_CONTROLS = 2

    getter ipc : Pointer(Int32)
    getter ipc_addr : UInt32
    getter state : Int32
    getter active_room : Int32
    getter target_room : Int32
    getter frame_count : Int32

    # Permanent Global Boot & Diegetic Loading Assets (12 GS slots, 4 SPU2 VAG slots — never evicted!)
    @tex_ctrl : Texture
    @tex_pbg : Texture
    @tex_pttl : Texture
    @tex_pbtn : Texture
    @tex_obg : Texture
    @tex_ruler : Texture
    @tex_shand : Texture
    @tex_hand : Texture
    @tex_boot : Texture
    @tex_lsky : Texture
    @tex_lsoups : Texture
    @ui_font : Font
    @footsteps : Pointer(UInt32)
    @fs_idx : Int32

    # State Timers & Phased Double-Buffered Loading Screen Counters
    @initial_boot : Bool
    @load_frame : Int32
    @load_phase : Int32
    @load_pct : Int32
    @load_anim_t : Float32

    # PauseMenu State
    @paused : Bool
    @pause_page : Int32
    @pause_sel : Int32
    @pause_stick_cd : Float32

    # Per-Room Hardware Frame-Time, FPS, GS GIF QWC, & Memory Profiler Accumulators
    @base_vram_free : Int32
    @base_spu_free : Int32
    @prof_room : Int32
    @prof_ovl_b : Int32
    @prof_vram_kb : Int32
    @prof_spu_kb : Int32
    @prof_frames : Int32
    @prof_warmup : Int32
    @prof_work_sum_us : Int64
    @prof_work_max_us : Int32
    @prof_frame_sum_us : Int64
    @prof_frame_max_us : Int32
    @prof_qwc_sum : Int64
    @prof_qwc_max : Int32
    @prof_live_max_b : Int32

    def initialize
      # Enforce crisp pixelated nearest-neighbor texture sampling globally across 2D & 3D!
      GL.force_nearest_filter(true)

      @ipc = Pointer(Int32).malloc(SoloOasisIPC::IPC_WORDS)
      i = 0
      while i < SoloOasisIPC::IPC_WORDS
        @ipc[i] = 0
        i += 1
      end
      @ipc[SoloOasisIPC::IPC_NEXT_ROOM] = -1
      @ipc[SoloOasisIPC::IPC_SENS_MILLI] = 2650
      @ipc[SoloOasisIPC::IPC_VOL_PCT] = 85
      @ipc_addr = @ipc.address.to_u32

      # Load all 11 Global UI / Diegetic Loading textures & 4 Global footsteps ONCE before any overlay mounts!
      @tex_ctrl = Texture.load("assets/global/ctrl.cbt")
      @tex_pbg = Texture.load("assets/global/p_bg.cbt")
      @tex_pttl = Texture.load("assets/global/p_ttl.cbt")
      @tex_pbtn = Texture.load("assets/global/p_btn.cbt")
      @tex_obg = Texture.load("assets/global/o_bg.cbt")
      @tex_ruler = Texture.load("assets/global/ruler.cbt")
      @tex_shand = Texture.load("assets/global/s_hand.cbt")
      @tex_hand = Texture.load("assets/global/hand.cbt")
      @tex_boot = Texture.load("assets/global/boot.cbt")
      @tex_lsky = Texture.load("assets/global/l_sky.cbt")
      @tex_lsoups = Texture.load("assets/global/l_soups.cbt")
      @ui_font = Font.load("assets/global/ui_font.cbf", true)

      @footsteps = Pointer(UInt32).malloc(4)
      @footsteps[0] = Citrine.load_sound("assets/global/step1.vag")
      @footsteps[1] = Citrine.load_sound("assets/global/step2.vag")
      @footsteps[2] = Citrine.load_sound("assets/global/step3.vag")
      @footsteps[3] = Citrine.load_sound("assets/global/step4.vag")
      @fs_idx = 0

      # Boot directly with the textless centered SoupJam 2026 logo on screen while `starting_room` (R00) loads in!
      @initial_boot = true
      @state = STATE_LOADING
      @active_room = -1
      @target_room = 0
      @frame_count = 0
      @load_frame = 0
      @load_phase = 0
      @load_pct = 0
      @load_anim_t = 0.0_f32

      @paused = false
      @pause_page = PAUSE_MAIN
      @pause_sel = 0
      @pause_stick_cd = 0.0_f32

      @base_vram_free = Citrine.texture_query(0_u32, 7)
      @base_spu_free = Citrine.free_memory
      @prof_room = -1
      @prof_ovl_b = 0
      @prof_vram_kb = 0
      @prof_spu_kb = 0
      @prof_frames = 0
      @prof_warmup = 0
      @prof_work_sum_us = 0_i64
      @prof_work_max_us = 0
      @prof_frame_sum_us = 0_i64
      @prof_frame_max_us = 0
      @prof_qwc_sum = 0_i64
      @prof_qwc_max = 0
      @prof_live_max_b = 0

      debug_puts "[SOLO_OASIS] INIT IPC_ADDR=#{@ipc_addr} VRAM_FREE=#{@base_vram_free} SPU_FREE=#{@base_spu_free}"
      debug_puts "[SOLO_OASIS] LOADING_START FROM=-1 TO=0"
    end

    private def pad_pressed?(btn : Button) : Bool
      Citrine.button_pressed?(0, btn) || Citrine.button_pressed?(1, btn)
    end

    private def pad_down?(btn : Button) : Bool
      Citrine.button_down?(0, btn) || Citrine.button_down?(1, btn)
    end

    private def reset_room_profiler!(rid : Int32, ovl_b : Int32, vram_free_after : Int32, spu_free_after : Int32) : Nil
      # Each GS VRAM block is 256 bytes (64 words); SPU2 free_memory is in bytes!
      v_blks = @base_vram_free > vram_free_after ? (@base_vram_free - vram_free_after) : 0
      s_bytes = @base_spu_free > spu_free_after ? (@base_spu_free - spu_free_after) : 0
      @prof_room = rid
      @prof_ovl_b = ovl_b
      @prof_vram_kb = (v_blks * 256) // 1024
      @prof_spu_kb = s_bytes // 1024
      @prof_frames = 0
      @prof_warmup = 0
      @prof_work_sum_us = 0_i64
      @prof_work_max_us = 0
      @prof_frame_sum_us = 0_i64
      @prof_frame_max_us = 0
      @prof_qwc_sum = 0_i64
      @prof_qwc_max = 0
      @prof_live_max_b = 0
      nil
    end

    private def sample_room_profiler! : Nil
      return if @prof_room < 0 || @paused
      @prof_warmup += 1
      return if @prof_warmup <= 2 # skip first 2 transition-settle frames

      work_us = Pointer(UInt32).new(0x70000144_u32)[0].to_i32
      frame_us = Pointer(UInt32).new(0x70000148_u32)[0].to_i32
      gif_qwc = Pointer(UInt32).new(0x7000014C_u32)[0].to_i32
      return if frame_us <= 0 || frame_us > 500_000 || work_us < 0 || work_us > 500_000

      heap_top = Pointer(UInt32).new(0x7000008C_u32)[0]
      free_b = Pointer(UInt32).new(0x700000B4_u32)[0]
      mapped = heap_top >= 0x00A00000_u32 ? (heap_top - 0x00A00000_u32) : 0_u32
      live_b = mapped > free_b ? (mapped - free_b).to_i32 : 0

      @prof_frames += 1
      @prof_work_sum_us += work_us.to_i64
      @prof_work_max_us = work_us if work_us > @prof_work_max_us
      @prof_frame_sum_us += frame_us.to_i64
      @prof_frame_max_us = frame_us if frame_us > @prof_frame_max_us
      @prof_qwc_sum += gif_qwc.to_i64
      @prof_qwc_max = gif_qwc if gif_qwc > @prof_qwc_max
      @prof_live_max_b = live_b if live_b > @prof_live_max_b
      nil
    end

    private def flush_room_profiler! : Nil
      return if @prof_room < 0 || @prof_frames <= 0
      n = @prof_frames.to_i64
      w_avg = (@prof_work_sum_us // n).to_i32
      f_avg = (@prof_frame_sum_us // n).to_i32
      q_avg = (@prof_qwc_sum // n).to_i32
      avg_fps10 = f_avg > 0 ? (10_000_000 // f_avg) : 600
      min_fps10 = @prof_frame_max_us > 0 ? (10_000_000 // @prof_frame_max_us) : 600
      avg_fps10 = 600 if avg_fps10 > 600
      min_fps10 = 600 if min_fps10 > 600
      heap_kb = @prof_live_max_b // 1024
      debug_puts "[PROFILE] ROOM=#{@prof_room} FRAMES=#{@prof_frames} WORK_AVG_US=#{w_avg} WORK_MAX_US=#{@prof_work_max_us} FRAME_AVG_US=#{f_avg} FRAME_MAX_US=#{@prof_frame_max_us} AVG_FPS10=#{avg_fps10} MIN_FPS10=#{min_fps10} QWC_AVG=#{q_avg} QWC_MAX=#{@prof_qwc_max} OVL_B=#{@prof_ovl_b} HEAP_KB=#{heap_kb} VRAM_KB=#{@prof_vram_kb} SPU_KB=#{@prof_spu_kb}"
      @prof_room = -1
      @prof_frames = 0
      nil
    end

    def begin_room_transition!(dest_room : Int32) : Nil
      flush_room_profiler!
      @initial_boot = false
      @target_room = dest_room.clamp(0, 31)
      @state = STATE_LOADING
      @load_frame = 0
      @load_phase = 0
      @load_pct = 5
      @paused = false
      @ipc[SoloOasisIPC::IPC_PAUSED] = 0
      @ipc[SoloOasisIPC::IPC_NEXT_ROOM] = -1
      @ipc[SoloOasisIPC::IPC_HAND_ALPHA] = 0
      debug_puts "[SOLO_OASIS] LOADING_START FROM=#{@active_room} TO=#{@target_room}"
      nil
    end

    def step_frame : Nil
      dt = Citrine.get_delta_time
      dt = 0.016667_f32 if dt <= 0.0_f32
      dt = 0.05_f32 if dt > 0.05_f32
      @ipc[SoloOasisIPC::IPC_DT_MICRO] = (dt * 1_000_000.0_f32).to_i32
      @frame_count += 1
      @load_anim_t += dt

      # Developer / PCSX2 Soak Chord (`Select + Triangle` toggles automated 32-room tour!)
      if pad_down?(Button::Select) && pad_pressed?(Button::Triangle)
        cur_t = @ipc[SoloOasisIPC::IPC_AUTO_TOUR]
        @ipc[SoloOasisIPC::IPC_AUTO_TOUR] = cur_t == 0 ? 1 : 0
        debug_puts "[SOLO_OASIS] AUTO_TOUR=#{@ipc[SoloOasisIPC::IPC_AUTO_TOUR]}"
      end

      if @state == STATE_LOADING
        step_phased_loading(dt)
      else
        step_playing(dt)
      end

      if (@frame_count % 120) == 0
        emit_telemetry_log!
      end
      nil
    end

    # Multi-frame double-buffered Boot / Loading Screen state machine:
    # - On `@initial_boot`: displays the centered SoupJam 2026 boot logo (`boot.cbt`) with zero text
    #   across multiple GS frames while `starting_room` (`R00`) mounts right behind it.
    # - On room-to-room transitions: displays the diegetic `starting_room` sky loading screen
    #   with the active soup track logo (or SoupJam 2026 logo when returning to `starting_room`).
    private def step_phased_loading(dt : Float32) : Nil
      @load_frame += 1

      if @initial_boot
        # Hold centered SoupJam boot logo visibly on screen across 24 frames,
        # load `starting_room` while logo remains displayed, then enter `starting_room`!
        unload_f = 4
        mount_f = 24
        done_f = 36

        if @load_frame == unload_f
          Citrine.stop_stream
          if Citrine.overlay_loaded?
            Citrine.overlay_unload
          end
          @active_room = -1
          @base_vram_free = Citrine.texture_query(0_u32, 7)
          @base_spu_free = Citrine.free_memory
          debug_puts "[SOLO_OASIS] UNLOADED VRAM_FREE=#{@base_vram_free} SPU_FREE=#{@base_spu_free}"
        elsif @load_frame == mount_f
          ovl_path = SoloOasisMeta.room_ovl_path(@target_room)
          ok = Citrine.overlay_load(ovl_path, @ipc_addr)
          if ok != 0
            @active_room = @target_room
            @ipc[SoloOasisIPC::IPC_TRANSITIONS] = @ipc[SoloOasisIPC::IPC_TRANSITIONS] + 1
            vf = Citrine.texture_query(0_u32, 7)
            sf = Citrine.free_memory
            cb = Citrine.overlay_code_bytes
            reset_room_profiler!(@active_room, cb, vf, sf)
            debug_puts "[SOLO_OASIS] MOUNTED ROOM=#{@active_room} OVL=#{ovl_path} CODE_B=#{cb} VRAM_FREE=#{vf} SPU_FREE=#{sf}"
          else
            debug_puts "[SOLO_OASIS] ERROR MOUNT_FAILED OVL=#{ovl_path}"
          end
        elsif @load_frame >= done_f
          @initial_boot = false
          @state = STATE_PLAYING
        end
        return
      end

      fast = @ipc[SoloOasisIPC::IPC_AUTO_TOUR] != 0
      unload_f = 4
      mount_f = fast ? 9 : 22
      done_f = fast ? 15 : 44

      if @load_frame < unload_f
        @load_phase = 0
        @load_pct = (@load_frame * 20) // unload_f
      elsif @load_frame == unload_f
        # Both GS front/back framebuffers now display the Loading Screen — safe to offload prior room!
        @load_phase = 0
        @load_pct = 22
        Citrine.stop_stream
        if Citrine.overlay_loaded?
          Citrine.overlay_unload
        end
        @active_room = -1
        @base_vram_free = Citrine.texture_query(0_u32, 7)
        @base_spu_free = Citrine.free_memory
        debug_puts "[SOLO_OASIS] UNLOADED VRAM_FREE=#{@base_vram_free} SPU_FREE=#{@base_spu_free}"
      elsif @load_frame < mount_f
        @load_phase = 1
        span = mount_f - unload_f
        @load_pct = 22 + ((@load_frame - unload_f) * 42) // (span > 0 ? span : 1)
      elsif @load_frame == mount_f
        # Stream & mount destination room's contiguous DVD block (`COV1` + `room.cbm` + `world.ccol` + `.cas`)
        @load_phase = 2
        @load_pct = 68
        ovl_path = SoloOasisMeta.room_ovl_path(@target_room)
        ok = Citrine.overlay_load(ovl_path, @ipc_addr)
        if ok != 0
          @active_room = @target_room
          @ipc[SoloOasisIPC::IPC_TRANSITIONS] = @ipc[SoloOasisIPC::IPC_TRANSITIONS] + 1
          vf = Citrine.texture_query(0_u32, 7)
          sf = Citrine.free_memory
          cb = Citrine.overlay_code_bytes
          reset_room_profiler!(@active_room, cb, vf, sf)
          debug_puts "[SOLO_OASIS] MOUNTED ROOM=#{@active_room} OVL=#{ovl_path} CODE_B=#{cb} VRAM_FREE=#{vf} SPU_FREE=#{sf}"
        else
          debug_puts "[SOLO_OASIS] ERROR MOUNT_FAILED OVL=#{ovl_path}"
        end
      elsif @load_frame < done_f
        @load_phase = 3
        span = done_f - mount_f
        @load_pct = 68 + ((@load_frame - mount_f) * 32) // (span > 0 ? span : 1)
        @load_pct = 100 if @load_pct > 100
      else
        @state = STATE_PLAYING
      end
      nil
    end

    private def step_playing(dt : Float32) : Nil
      # Debug room warp chord (`Select + R1` next room, `Select + L1` prev room — always via Loading Screen!)
      if pad_down?(Button::Select) && pad_pressed?(Button::R1)
        begin_room_transition!((@active_room + 1) % 32)
        return
      elsif pad_down?(Button::Select) && pad_pressed?(Button::L1)
        begin_room_transition!((@active_room + 31) % 32)
        return
      end

      if pad_pressed?(Button::Start)
        toggle_pause!
        return
      end

      if @paused
        step_pause_menu(dt)
        return
      end

      if Citrine.overlay_loaded?
        sample_room_profiler!
        Citrine.overlay_step
      end

      # Fire resident global footstep if requested by active room
      if @ipc[SoloOasisIPC::IPC_PLAY_FOOTSTEP] != 0
        @ipc[SoloOasisIPC::IPC_PLAY_FOOTSTEP] = 0
        h = @footsteps[@fs_idx & 3]
        @fs_idx += 1
        if h > 0_u32
          vol_pct = @ipc[SoloOasisIPC::IPC_VOL_PCT].clamp(0, 100)
          eff_v = (vol_pct * 220) // 100
          Citrine.set_sound_volume(h, eff_v)
          Citrine.play_sound(h)
        end
      end

      # Check if active room requested a transition to another room
      nxt = @ipc[SoloOasisIPC::IPC_NEXT_ROOM]
      if nxt >= 0 && nxt < 32
        begin_room_transition!(nxt)
      end
      nil
    end

    private def toggle_pause! : Nil
      @paused = !@paused
      @ipc[SoloOasisIPC::IPC_PAUSED] = @paused ? 1 : 0
      @pause_page = PAUSE_MAIN
      @pause_sel = 0
      if @paused
        Citrine.pause_stream
      else
        Citrine.resume_stream
      end
      nil
    end

    private def step_pause_menu(dt : Float32) : Nil
      @pause_stick_cd -= dt if @pause_stick_cd > 0.0_f32
      lx = Citrine.left_stick_x(0)
      ly = Citrine.left_stick_y(0)
      nav_u = pad_pressed?(Button::Up)
      nav_d = pad_pressed?(Button::Down)
      nav_l = pad_pressed?(Button::Left)
      nav_r = pad_pressed?(Button::Right)
      if @pause_stick_cd <= 0.0_f32
        if ly < -0.55_f32
          nav_u = true
          @pause_stick_cd = 0.18_f32
        elsif ly > 0.55_f32
          nav_d = true
          @pause_stick_cd = 0.18_f32
        elsif lx < -0.55_f32
          nav_l = true
          @pause_stick_cd = 0.14_f32
        elsif lx > 0.55_f32
          nav_r = true
          @pause_stick_cd = 0.14_f32
        end
      end

      if @pause_page == PAUSE_MAIN
        if nav_u
          @pause_sel = (@pause_sel + 3) % 4
        elsif nav_d
          @pause_sel = (@pause_sel + 1) % 4
        elsif pad_pressed?(Button::Circle)
          toggle_pause!
        elsif pad_pressed?(Button::Cross)
          case @pause_sel
          when 0 then toggle_pause!
          when 1
            @pause_page = PAUSE_OPTIONS
            @pause_sel = 0
          when 2
            @pause_page = PAUSE_CONTROLS
          else
            # Quit current track back to Apartment Hub (`R00`) via Loading Screen!
            Citrine.resume_stream
            begin_room_transition!(0)
          end
        end
      elsif @pause_page == PAUSE_OPTIONS
        if nav_u
          @pause_sel = (@pause_sel + 2) % 3
        elsif nav_d
          @pause_sel = (@pause_sel + 1) % 3
        elsif pad_pressed?(Button::Circle) || (@pause_sel == 2 && pad_pressed?(Button::Cross))
          @pause_page = PAUSE_MAIN
          @pause_sel = 1
        elsif @pause_sel == 0
          # Master Volume 0..100
          v = @ipc[SoloOasisIPC::IPC_VOL_PCT]
          if nav_l
            v = (v - 5).clamp(0, 100)
          elsif nav_r
            v = (v + 5).clamp(0, 100)
          end
          @ipc[SoloOasisIPC::IPC_VOL_PCT] = v
          Citrine.set_stream_volume((v * 255) // 100)
        elsif @pause_sel == 1
          # Look Sensitivity 650..6050 milli-rad/s
          s = @ipc[SoloOasisIPC::IPC_SENS_MILLI]
          if nav_l
            s = (s - 270).clamp(650, 6050)
          elsif nav_r
            s = (s + 270).clamp(650, 6050)
          end
          @ipc[SoloOasisIPC::IPC_SENS_MILLI] = s
        end
      else
        if pad_pressed?(Button::Circle) || pad_pressed?(Button::Cross)
          @pause_page = PAUSE_MAIN
          @pause_sel = 2
        end
      end
      nil
    end

    def draw_frame : Nil
      if @state == STATE_LOADING
        if @initial_boot
          LoadingScreen.draw_boot_logo(@tex_boot)
        else
          LoadingScreen.draw(@target_room, @load_pct, @load_anim_t, @tex_lsky, @tex_lsoups, @tex_boot)
        end
      else
        if Citrine.overlay_loaded?
          Citrine.overlay_draw
        else
          Citrine.clear_background(Color::Black)
        end

        # Center HandIcon Reticle (driven by active room focus cast)
        hand_a = @ipc[SoloOasisIPC::IPC_HAND_ALPHA].clamp(0, 255)
        if !@paused && hand_a > 4 && @tex_hand.handle > 0_u32
          @tex_hand.draw(300, 204, width: 40, height: 40, tint: Color.new(255_u8, 255_u8, 255_u8, hand_a.to_u8))
        end

        if @paused
          draw_pause_menu
        end
      end
      nil
    end

    private def draw_btn_sheet_cell(cell : Int32, x : Int32, y : Int32, w : Int32, h : Int32, selected : Bool) : Nil
      if @tex_pbtn.handle > 0_u32
        cw = @tex_pbtn.width // 2
        ch = @tex_pbtn.height // 3
        sx = (cell % 2) * cw
        sy = (cell // 2) * ch
        tint = selected ? Color.new(255_u8, 240_u8, 150_u8, 255_u8) : Color.new(210_u8, 206_u8, 214_u8, 225_u8)
        @tex_pbtn.draw(x, y, width: w, height: h, src: Rect.new(sx.to_f32, sy.to_f32, cw.to_f32, ch.to_f32), tint: tint)
        if selected
          # Marker cell = 5
          msx = (5 % 2) * cw
          msy = (5 // 2) * ch
          @tex_pbtn.draw(x - 42, y + 4, width: 34, height: h - 8, src: Rect.new(msx.to_f32, msy.to_f32, cw.to_f32, ch.to_f32))
        end
      end
      nil
    end

    private def draw_pause_menu : Nil
      Citrine.draw_rectangle(0, 0, 640, 448, Color.new(8_u8, 8_u8, 12_u8, 185_u8))
      if @tex_pbg.handle > 0_u32
        @tex_pbg.draw(96, 36, width: 448, height: 376, tint: Color.new(255_u8, 255_u8, 255_u8, 235_u8))
      else
        Citrine.draw_rectangle(120, 48, 400, 352, Color.new(26_u8, 22_u8, 32_u8, 240_u8))
      end

      if @tex_pttl.handle > 0_u32
        @tex_pttl.draw(190, 50, width: 260, height: 78)
      end

      if @pause_page == PAUSE_MAIN
        # Packed `p_btn.cbt` 2x3 cells: 0=resume, 1=options, 2=controls, 3=quit, 4=back, 5=marker
        draw_btn_sheet_cell(0, 236, 150, 168, 44, @pause_sel == 0)
        draw_btn_sheet_cell(1, 236, 204, 168, 44, @pause_sel == 1)
        draw_btn_sheet_cell(2, 236, 258, 168, 44, @pause_sel == 2)
        draw_btn_sheet_cell(3, 236, 312, 168, 44, @pause_sel == 3)
      elsif @pause_page == PAUSE_OPTIONS
        # White graph-paper `options-bg.png` (`960x516` -> `440x280` centered at `x = 100, y = 114`)
        if @tex_obg.handle > 0_u32
          @tex_obg.draw(100, 114, width: 440, height: 280)
        else
          Citrine.draw_rectangle(100, 114, 440, 280, Color.new(242_u8, 245_u8, 250_u8, 255_u8))
        end

        vol = @ipc[SoloOasisIPC::IPC_VOL_PCT].clamp(0, 100)
        sens = @ipc[SoloOasisIPC::IPC_SENS_MILLI].clamp(650, 6050)
        sens_pct = ((sens - 650) * 100) // 5400
        ink = Color.new(10_u8, 10_u8, 14_u8, 255_u8)

        # Row 0: VOLUME + proportional slide-rule (`960x396` -> `208x86`) & hand cursor (`448x395` -> `74x65`)
        if @pause_sel == 0 && @tex_pbtn.handle > 0_u32
          cw = @tex_pbtn.width // 2
          ch = @tex_pbtn.height // 3
          @tex_pbtn.draw(112, 146, width: 26, height: 28, src: Rect.new((5 % 2 * cw).to_f32, (5 // 2 * ch).to_f32, cw.to_f32, ch.to_f32))
        end
        @ui_font.draw_aligned("VOLUME:", 212, 144, 17, ink, align: 1)
        @ui_font.draw_aligned("#{vol}%", 212, 165, 16, ink, align: 1)
        if @tex_ruler.handle > 0_u32
          @tex_ruler.draw(296, 132, width: 208, height: 86)
        end
        if @tex_shand.handle > 0_u32
          # Cursor window sits at ~23% of `s_hand` width -> slides cleanly across the numbered rule ticks (`334..486`)
          hx0 = 318 + (vol * 144) // 100
          @tex_shand.draw(hx0, 138, width: 74, height: 65)
        end

        # Row 1: SENSITIVITY + proportional slide-rule & hand cursor
        if @pause_sel == 1 && @tex_pbtn.handle > 0_u32
          cw = @tex_pbtn.width // 2
          ch = @tex_pbtn.height // 3
          @tex_pbtn.draw(112, 232, width: 26, height: 28, src: Rect.new((5 % 2 * cw).to_f32, (5 // 2 * ch).to_f32, cw.to_f32, ch.to_f32))
        end
        @ui_font.draw_aligned("SENSITIVITY:", 212, 230, 16, ink, align: 1)
        @ui_font.draw_aligned("#{sens_pct}%", 212, 251, 16, ink, align: 1)
        if @tex_ruler.handle > 0_u32
          @tex_ruler.draw(296, 218, width: 208, height: 86)
        end
        if @tex_shand.handle > 0_u32
          hx1 = 318 + (sens_pct * 144) // 100
          @tex_shand.draw(hx1, 224, width: 74, height: 65)
        end

        # Centered native-aspect `Back` button (`1650x631` -> `120x46` centered at `x = 260, y = 334`)
        draw_btn_sheet_cell(4, 260, 334, 120, 46, @pause_sel == 2)
      else
        if @tex_ctrl.handle > 0_u32
          @tex_ctrl.draw(144, 134, width: 352, height: 218)
        end
        draw_btn_sheet_cell(4, 246, 358, 148, 40, true)
      end
      nil
    end

    private def emit_telemetry_log! : Nil
      heap_top = Pointer(UInt32).new(0x7000008C_u32)[0]
      free_b = Pointer(UInt32).new(0x700000B4_u32)[0]
      mapped = heap_top >= 0x00A00000_u32 ? (heap_top - 0x00A00000_u32) : 0_u32
      live_b = mapped > free_b ? (mapped - free_b).to_i32 : 0
      vram_free = Citrine.texture_query(0_u32, 7)
      spu_free = Citrine.free_memory
      ovl_id = Citrine.overlay_active_id
      tr_cnt = @ipc[SoloOasisIPC::IPC_TRANSITIONS]
      st_ms = @ipc[SoloOasisIPC::IPC_STREAM_MS]
      debug_puts "[SOAK] F=#{@frame_count} STATE=#{@state} ROOM=#{@active_room} OVL=#{ovl_id} TR=#{tr_cnt} STREAM_MS=#{st_ms} LIVE_B=#{live_b} VRAM_FREE=#{vram_free} SPU_FREE=#{spu_free}"
      nil
    end
  end
end

Citrine.boot_screen(false)
Citrine.init_window(640, 448, "Solo Oasis : Unlimited Places (PS2)")
Citrine.set_target_fps(60)

shell = SoloOasis::HostShell.new

Citrine.main_loop do
  shell.step_frame

  Citrine.begin_drawing
  shell.draw_frame
  Citrine.end_drawing
end

Citrine.close_window
