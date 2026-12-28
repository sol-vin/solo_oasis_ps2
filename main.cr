# Solo Oasis : Unlimited Places — PlayStation 2 Edition (`solo_oasis_ps2`)
# Ported from Godot 4.7 (`soupjam_2026`) to Citrine PS2 Engine using 100% GC-managed Crystal.
#
# Architecture:
# - Code-first contiguous DVD layout (`Citrine.disc_layout`): Global boot UI in `GLOBAL.PAK`,
#   and every one of the 32 rooms packed into its own single unbroken contiguous LBA zone
#   (`R00.PAK` .. `R31.PAK`: `[COV1 .OVL -> Static 3D/Texture/VAG Assets -> SPU2 .CAS Stream]`).
# - Strictly 1 room's `COV1` code overlay and `:room` GS VRAM / EE RAM / SPU2 SFX reside in
#   PlayStation 2 memory at any moment (`Citrine::OverlayScene(SoloOasis::GameState)`).
# - Dedicated double-buffered PS2 Loading Screens rendered across EVERY transition
#   (Boot Intro -> `R00`, and every room-to-room transition across all 32 rooms).

require "citrine"
require "citrine/overlay"
require "citrine/system"
require "citrine/ui"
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

  rooms "src/rooms/r*.cr", assets_dir: "assets/rooms", pack_prefix: "R"
end

module SoloOasis
  class HostShell
    STATE_LOADING = 0
    STATE_PLAYING = 1

    PAUSE_MAIN     = 0
    PAUSE_OPTIONS  = 1
    PAUSE_CONTROLS = 2

    getter game : GameState
    getter state : Int32
    getter active_room : Int32
    getter target_room : Int32
    getter frame_count : Int32

    # Resident Global UI Textures, SpriteSheets, Font & Footsteps
    @tex_ctrl : Texture
    @tex_pbg : Texture
    @tex_pttl : Texture
    @pbtn_sheet : SpriteSheet
    @tex_obg : Texture
    @tex_ruler : Texture
    @tex_shand : Texture
    @tex_hand : Texture
    @tex_boot : Texture
    @tex_lsky : Texture
    @soups_sheet : SpriteSheet
    @ui_font : Font
    @footsteps : Citrine::Audio::SoundGroup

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
    @nav : Citrine::UI::Nav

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
      GL.force_nearest_filter(true)

      @game = GameState.new

      @tex_ctrl = Texture.load("assets/global/ctrl.cbt")
      @tex_pbg = Texture.load("assets/global/p_bg.cbt")
      @tex_pttl = Texture.load("assets/global/p_ttl.cbt")
      @pbtn_sheet = SpriteSheet.load("assets/global/p_btn.cbt", 2, 3)
      @tex_obg = Texture.load("assets/global/o_bg.cbt")
      @tex_ruler = Texture.load("assets/global/ruler.cbt")
      @tex_shand = Texture.load("assets/global/s_hand.cbt")
      @tex_hand = Texture.load("assets/global/hand.cbt")
      @tex_boot = Texture.load("assets/global/boot.cbt")
      @tex_lsky = Texture.load("assets/global/l_sky.cbt")
      @soups_sheet = SpriteSheet.load("assets/global/l_soups.cbt", 2, 2)
      @ui_font = Font.load("assets/global/ui_font.cbf", true)

      @footsteps = Citrine::Audio::SoundGroup.load([
        "assets/global/step1.vag",
        "assets/global/step2.vag",
        "assets/global/step3.vag",
        "assets/global/step4.vag",
      ], Audio::Bus::SFX)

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
      @nav = Citrine::UI::Nav.new

      @base_vram_free = Citrine::System.vram_free_blocks
      @base_spu_free = Citrine::System.spu_free_bytes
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

      puts "[SOLO_OASIS] INIT VRAM_FREE=#{@base_vram_free} SPU_FREE=#{@base_spu_free}"
      puts "[SOLO_OASIS] LOADING_START FROM=-1 TO=0"
    end

    private def reset_room_profiler!(rid : Int32, ovl_b : Int32, vram_free_after : Int32, spu_free_after : Int32) : Nil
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
      return if @prof_warmup <= 2

      work_us = Citrine::System.work_us
      frame_us = Citrine::System.frame_us
      gif_qwc = Citrine::System.gif_qwc
      return if frame_us <= 0 || frame_us > 500_000 || work_us < 0 || work_us > 500_000

      live_b = Citrine::System.live_heap_bytes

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
      puts "[PROFILE] ROOM=#{@prof_room} FRAMES=#{@prof_frames} WORK_AVG_US=#{w_avg} WORK_MAX_US=#{@prof_work_max_us} FRAME_AVG_US=#{f_avg} FRAME_MAX_US=#{@prof_frame_max_us} AVG_FPS10=#{avg_fps10} MIN_FPS10=#{min_fps10} QWC_AVG=#{q_avg} QWC_MAX=#{@prof_qwc_max} OVL_B=#{@prof_ovl_b} HEAP_KB=#{heap_kb} VRAM_KB=#{@prof_vram_kb} SPU_KB=#{@prof_spu_kb}"
      @prof_room = -1
      @prof_frames = 0
      nil
    end

    private def mark_track_completed_if_final_room! : Nil
      case @active_room
      when  9 then @game.has_beef = true     # Final room of Beef track (R09 satan)
      when 22 then @game.has_chicken = true  # Final room of Chicken track (R22 wraths_room)
      when 29 then @game.has_veggie = true   # Final room of Veggie track (R29 thebuns)
      when 31 then @game.has_mushroom = true # Final room of Mushroom track (R31 credits)
      end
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
      @game.paused = false
      @game.next_room = -1
      @game.hand_alpha = 0
      puts "[SOLO_OASIS] LOADING_START FROM=#{@active_room} TO=#{@target_room}"
      nil
    end

    def step_frame : Nil
      dt = Citrine.get_delta_time
      dt = 0.016667_f32 if dt <= 0.0_f32
      dt = 0.05_f32 if dt > 0.05_f32
      @game.dt = dt
      @frame_count += 1
      @load_anim_t += dt

      # Developer / PCSX2 Soak Chord (`Select + Triangle` toggles automated 32-room tour!)
      if Citrine::Input.down?(Button::Select) && Citrine::Input.pressed?(Button::Triangle)
        @game.auto_tour = @game.auto_tour == 0 ? 1 : 0
        puts "[SOLO_OASIS] AUTO_TOUR=#{@game.auto_tour}"
      end

      if @state == STATE_LOADING
        step_phased_loading
      else
        step_playing(dt)
      end

      if (@frame_count % 120) == 0
        emit_telemetry_log!
      end
      nil
    end

    private def unload_current_overlay! : Nil
      Citrine.stop_stream
      if Citrine::Overlay.loaded?
        Citrine::Overlay.unload
      end
      @active_room = -1
      @base_vram_free = Citrine::System.vram_free_blocks
      @base_spu_free = Citrine::System.spu_free_bytes
      mapped_b = GC.stats.heap_size
      puts "[SOLO_OASIS] UNLOADED VRAM_FREE=#{@base_vram_free} SPU_FREE=#{@base_spu_free} MAPPED_B=#{mapped_b}"
    end

    private def mount_target_overlay! : Nil
      ovl_path = SoloOasisMeta.room_ovl_path(@target_room)
      if Citrine::Overlay.load(ovl_path, @game)
        @active_room = @target_room
        @game.transitions += 1
        vf = Citrine::System.vram_free_blocks
        sf = Citrine::System.spu_free_bytes
        cb = Citrine::Overlay.code_bytes
        reset_room_profiler!(@active_room, cb, vf, sf)
        puts "[SOLO_OASIS] MOUNTED ROOM=#{@active_room} OVL=#{ovl_path} CODE_B=#{cb} VRAM_FREE=#{vf} SPU_FREE=#{sf}"
      else
        puts "[SOLO_OASIS] ERROR MOUNT_FAILED OVL=#{ovl_path}"
      end
    end

    private def step_phased_loading : Nil
      @load_frame += 1

      if @initial_boot
        if @load_frame == 4
          unload_current_overlay!
        elsif @load_frame == 24
          mount_target_overlay!
        elsif @load_frame >= 36
          @initial_boot = false
          @state = STATE_PLAYING
        end
        return
      end

      fast = @game.auto_tour != 0
      unload_f = 4
      mount_f = fast ? 9 : 22
      done_f = fast ? 15 : 44

      if @load_frame < unload_f
        @load_phase = 0
        @load_pct = (@load_frame * 20) // unload_f
      elsif @load_frame == unload_f
        @load_phase = 0
        @load_pct = 22
        unload_current_overlay!
      elsif @load_frame < mount_f
        @load_phase = 1
        span = mount_f - unload_f
        @load_pct = 22 + ((@load_frame - unload_f) * 42) // (span > 0 ? span : 1)
      elsif @load_frame == mount_f
        @load_phase = 2
        @load_pct = 68
        mount_target_overlay!
      elsif @load_frame < done_f
        @load_phase = 3
        span = done_f - mount_f
        @load_pct = (68 + ((@load_frame - mount_f) * 32) // (span > 0 ? span : 1)).clamp(0, 100)
      else
        @state = STATE_PLAYING
      end
      nil
    end

    private def step_playing(dt : Float32) : Nil
      if Citrine::Input.down?(Button::Select) && Citrine::Input.pressed?(Button::R1)
        begin_room_transition!((@active_room + 1) % 32)
        return
      elsif Citrine::Input.down?(Button::Select) && Citrine::Input.pressed?(Button::L1)
        begin_room_transition!((@active_room + 31) % 32)
        return
      end

      if Citrine::Input.pressed?(Button::Start)
        toggle_pause!
        return
      end

      if @paused
        step_pause_menu(dt)
        return
      end

      if Citrine::Overlay.loaded?
        sample_room_profiler!
        Citrine::Overlay.step
      end

      if @game.play_footstep
        @game.play_footstep = false
        Audio.master_volume = @game.master_volume_pct.clamp(0, 100).to_f32 * 0.01_f32
        @footsteps.play_next(0.86_f32)
      end

      nxt = @game.next_room
      if nxt >= 0 && nxt < 32
        mark_track_completed_if_final_room! if nxt == 0
        begin_room_transition!(nxt)
      end
      nil
    end

    private def toggle_pause! : Nil
      @paused = !@paused
      @game.paused = @paused
      @pause_page = PAUSE_MAIN
      @pause_sel = 0
      @nav.reset!
      if @paused
        Citrine.pause_stream
      else
        Citrine.resume_stream
      end
      nil
    end

    private def step_pause_menu(dt : Float32) : Nil
      moved = @nav.poll(dt)
      nav_u = moved && @nav.dy < 0
      nav_d = moved && @nav.dy > 0
      nav_l = moved && @nav.dx < 0
      nav_r = moved && @nav.dx > 0

      if @pause_page == PAUSE_MAIN
        if nav_u
          @pause_sel = (@pause_sel + 3) % 4
        elsif nav_d
          @pause_sel = (@pause_sel + 1) % 4
        elsif Citrine::Input.pressed?(Button::Circle)
          toggle_pause!
        elsif Citrine::Input.confirm_pressed?
          case @pause_sel
          when 0 then toggle_pause!
          when 1
            @pause_page = PAUSE_OPTIONS
            @pause_sel = 0
          when 2
            @pause_page = PAUSE_CONTROLS
          else
            mark_track_completed_if_final_room!
            Citrine.resume_stream
            begin_room_transition!(0)
          end
        end
      elsif @pause_page == PAUSE_OPTIONS
        if nav_u
          @pause_sel = (@pause_sel + 2) % 3
        elsif nav_d
          @pause_sel = (@pause_sel + 1) % 3
        elsif Citrine::Input.pressed?(Button::Circle) || (@pause_sel == 2 && Citrine::Input.confirm_pressed?)
          @pause_page = PAUSE_MAIN
          @pause_sel = 1
        elsif @pause_sel == 0
          v = @game.master_volume_pct
          if nav_l
            v = (v - 5).clamp(0, 100)
          elsif nav_r
            v = (v + 5).clamp(0, 100)
          end
          @game.master_volume_pct = v
          Citrine.set_stream_volume((v * 255) // 100)
        elsif @pause_sel == 1
          s = (@game.look_sensitivity * 1000.0_f32).round.to_i32
          if nav_l
            s = (s - 270).clamp(650, 6050)
          elsif nav_r
            s = (s + 270).clamp(650, 6050)
          end
          @game.look_sensitivity = s.to_f32 * 0.001_f32
        end
      else
        if Citrine::Input.pressed?(Button::Circle) || Citrine::Input.confirm_pressed?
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
          LoadingScreen.draw(@target_room, @load_pct, @load_anim_t, @tex_lsky, @soups_sheet, @tex_boot)
        end
      else
        if Citrine::Overlay.loaded?
          Citrine::Overlay.draw
        else
          Citrine.clear_background(Color::Black)
        end

        hand_a = @game.hand_alpha.clamp(0, 255)
        if !@paused && hand_a > 4 && @tex_hand.valid?
          @tex_hand.draw(300, 204, width: 40, height: 40, tint: Color.new(255_u8, 255_u8, 255_u8, hand_a.to_u8))
        end

        if @paused
          draw_pause_menu
        end
      end
      nil
    end

    private def draw_btn_sheet_cell(cell : Int32, x : Int32, y : Int32, w : Int32, h : Int32, selected : Bool) : Nil
      if @pbtn_sheet.valid?
        tint = selected ? Color.new(255_u8, 240_u8, 150_u8, 255_u8) : Color.new(210_u8, 206_u8, 214_u8, 225_u8)
        @pbtn_sheet.draw(cell, x, y, width: w, height: h, tint: tint)
        if selected
          @pbtn_sheet.draw(5, x - 42, y + 4, width: 34, height: h - 8)
        end
      end
      nil
    end

    private def draw_pause_menu : Nil
      Citrine.draw_rectangle(0, 0, 640, 448, Color.new(8_u8, 8_u8, 12_u8, 185_u8))
      if @tex_pbg.valid?
        @tex_pbg.draw(96, 36, width: 448, height: 376, tint: Color.new(255_u8, 255_u8, 255_u8, 235_u8))
      else
        Citrine.draw_rectangle(120, 48, 400, 352, Color.new(26_u8, 22_u8, 32_u8, 240_u8))
      end

      @tex_pttl.draw(190, 50, width: 260, height: 78) if @tex_pttl.valid?

      if @pause_page == PAUSE_MAIN
        draw_btn_sheet_cell(0, 236, 150, 168, 44, @pause_sel == 0)
        draw_btn_sheet_cell(1, 236, 204, 168, 44, @pause_sel == 1)
        draw_btn_sheet_cell(2, 236, 258, 168, 44, @pause_sel == 2)
        draw_btn_sheet_cell(3, 236, 312, 168, 44, @pause_sel == 3)
      elsif @pause_page == PAUSE_OPTIONS
        if @tex_obg.valid?
          @tex_obg.draw(100, 114, width: 440, height: 280)
        else
          Citrine.draw_rectangle(100, 114, 440, 280, Color.new(242_u8, 245_u8, 250_u8, 255_u8))
        end

        vol = @game.master_volume_pct.clamp(0, 100)
        sens_m = (@game.look_sensitivity * 1000.0_f32).round.to_i32.clamp(650, 6050)
        sens_pct = ((sens_m - 650) * 100) // 5400
        ink = Color.new(10_u8, 10_u8, 14_u8, 255_u8)

        if @pause_sel == 0 && @pbtn_sheet.valid?
          @pbtn_sheet.draw(5, 112, 146, width: 26, height: 28)
        end
        @ui_font.draw_centered("VOLUME:", 212, 144, 17, ink)
        @ui_font.draw_centered("#{vol}%", 212, 165, 16, ink)
        @tex_ruler.draw(296, 132, width: 208, height: 86) if @tex_ruler.valid?
        if @tex_shand.valid?
          hx0 = 318 + (vol * 144) // 100
          @tex_shand.draw(hx0, 138, width: 74, height: 65)
        end

        if @pause_sel == 1 && @pbtn_sheet.valid?
          @pbtn_sheet.draw(5, 112, 232, width: 26, height: 28)
        end
        @ui_font.draw_centered("SENSITIVITY:", 212, 230, 16, ink)
        @ui_font.draw_centered("#{sens_pct}%", 212, 251, 16, ink)
        @tex_ruler.draw(296, 218, width: 208, height: 86) if @tex_ruler.valid?
        if @tex_shand.valid?
          hx1 = 318 + (sens_pct * 144) // 100
          @tex_shand.draw(hx1, 224, width: 74, height: 65)
        end

        draw_btn_sheet_cell(4, 260, 334, 120, 46, @pause_sel == 2)
      else
        @tex_ctrl.draw(144, 134, width: 352, height: 218) if @tex_ctrl.valid?
        draw_btn_sheet_cell(4, 246, 358, 148, 40, true)
      end
      nil
    end

    private def emit_telemetry_log! : Nil
      live_b = Citrine::System.live_heap_bytes
      mapped_b = GC.stats.heap_size
      vram_free = Citrine::System.vram_free_blocks
      spu_free = Citrine::System.spu_free_bytes
      ovl_id = Citrine::Overlay.active_id
      tr_cnt = @game.transitions
      st_ms = (@game.stream_seconds * 1000.0_f32).to_i32
      puts "[SOAK] F=#{@frame_count} STATE=#{@state} ROOM=#{@active_room} OVL=#{ovl_id} TR=#{tr_cnt} STREAM_MS=#{st_ms} LIVE_B=#{live_b} MAPPED_B=#{mapped_b} VRAM_FREE=#{vram_free} SPU_FREE=#{spu_free}"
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
