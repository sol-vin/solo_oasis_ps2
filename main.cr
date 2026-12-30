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
require "./src/shared/constants"
require "./src/shared/palette"
require "./src/shared/room_registry"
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

    PAUSE_MAIN    = 0
    PAUSE_OPTIONS = 1

    PAUSE_SEL_RESUME_OR_VOL = 0
    PAUSE_SEL_OPTIONS_SENS  = 1
    PAUSE_SEL_QUIT_OR_BACK  = 2

    getter game : GameState
    getter state : Int32
    getter active_room : Int32
    getter target_room : Int32
    getter frame_count : Int32

    # Resident Global UI Textures, SpriteSheets, Font & Footsteps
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
    @pause_entry_vol_pct : Int32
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

      @tex_pbg = Texture.load("assets/global/p_bg.cbt")
      @tex_pttl = Texture.load("assets/global/p_ttl.cbt")
      @pbtn_sheet = SpriteSheet.load("assets/global/p_btn.cbt", Config::PAUSE_SHEET_COLS, Config::PAUSE_SHEET_ROWS)
      @tex_obg = Texture.load("assets/global/o_bg.cbt")
      @tex_ruler = Texture.load("assets/global/ruler.cbt")
      @tex_shand = Texture.load("assets/global/s_hand.cbt")
      @tex_hand = Texture.load("assets/global/hand.cbt")
      @tex_boot = Texture.load("assets/global/boot.cbt")
      @tex_lsky = Texture.load("assets/global/l_sky.cbt")
      @soups_sheet = SpriteSheet.load("assets/global/l_soups.cbt", Config::SOUPS_SHEET_COLS, Config::SOUPS_SHEET_ROWS)
      @ui_font = Font.load("assets/global/ui_font.cbf", true)

      @footsteps = Citrine::Audio::SoundGroup.load([
        "assets/global/step1.vag",
        "assets/global/step2.vag",
        "assets/global/step3.vag",
        "assets/global/step4.vag",
      ], Audio::Bus::SFX)

      @initial_boot = true
      @state = STATE_LOADING
      @active_room = Rooms::NONE
      @target_room = Rooms::STARTING_ROOM
      @frame_count = 0
      @load_frame = 0
      @load_phase = Config::LOAD_PHASE_UNLOAD
      @load_pct = 0
      @load_anim_t = 0.0_f32

      @paused = false
      @pause_page = PAUSE_MAIN
      @pause_sel = PAUSE_SEL_RESUME_OR_VOL
      @pause_entry_vol_pct = @game.master_volume_pct
      @nav = Citrine::UI::Nav.new

      @base_vram_free = Citrine::System.vram_free_blocks
      @base_spu_free = Citrine::System.spu_free_bytes
      @prof_room = Rooms::NONE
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
      puts "[SOLO_OASIS] LOADING_START FROM=#{Rooms::NONE} TO=#{Rooms::STARTING_ROOM}"
    end

    private def reset_room_profiler!(rid : Int32, ovl_b : Int32, vram_free_after : Int32, spu_free_after : Int32) : Nil
      v_blks = @base_vram_free > vram_free_after ? (@base_vram_free - vram_free_after) : 0
      s_bytes = @base_spu_free > spu_free_after ? (@base_spu_free - spu_free_after) : 0
      @prof_room = rid
      @prof_ovl_b = ovl_b
      @prof_vram_kb = (v_blks * Config::VRAM_BLOCK_BYTES) // Config::BYTES_PER_KB
      @prof_spu_kb = s_bytes // Config::BYTES_PER_KB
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
      return if @prof_warmup <= Config::PROFILER_WARMUP_FRAMES

      work_us = Citrine::System.work_us
      frame_us = Citrine::System.frame_us
      gif_qwc = Citrine::System.gif_qwc
      return if frame_us <= 0 || frame_us > Config::PROFILER_MAX_VALID_US || work_us < 0 || work_us > Config::PROFILER_MAX_VALID_US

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
      avg_fps10 = f_avg > 0 ? (Config::FPS10_NUMERATOR // f_avg) : Config::FPS10_CAP
      min_fps10 = @prof_frame_max_us > 0 ? (Config::FPS10_NUMERATOR // @prof_frame_max_us) : Config::FPS10_CAP
      avg_fps10 = Config::FPS10_CAP if avg_fps10 > Config::FPS10_CAP
      min_fps10 = Config::FPS10_CAP if min_fps10 > Config::FPS10_CAP
      heap_kb = @prof_live_max_b // Config::BYTES_PER_KB
      puts "[PROFILE] ROOM=#{@prof_room} FRAMES=#{@prof_frames} WORK_AVG_US=#{w_avg} WORK_MAX_US=#{@prof_work_max_us} FRAME_AVG_US=#{f_avg} FRAME_MAX_US=#{@prof_frame_max_us} AVG_FPS10=#{avg_fps10} MIN_FPS10=#{min_fps10} QWC_AVG=#{q_avg} QWC_MAX=#{@prof_qwc_max} OVL_B=#{@prof_ovl_b} HEAP_KB=#{heap_kb} VRAM_KB=#{@prof_vram_kb} SPU_KB=#{@prof_spu_kb}"
      @prof_room = Rooms::NONE
      @prof_frames = 0
      nil
    end

    private def mark_track_completed_if_final_room! : Nil
      case @active_room
      when Rooms::FINAL_BEEF     then @game.has_beef = true
      when Rooms::FINAL_CHICKEN  then @game.has_chicken = true
      when Rooms::FINAL_VEGGIE   then @game.has_veggie = true
      when Rooms::FINAL_MUSHROOM then @game.has_mushroom = true
      end
      nil
    end

    def begin_room_transition!(dest_room : Int32) : Nil
      flush_room_profiler!
      @initial_boot = false
      @target_room = dest_room.clamp(Rooms::STARTING_ROOM, Rooms::LAST_INDEX)
      @state = STATE_LOADING
      @load_frame = 0
      @load_phase = Config::LOAD_PHASE_UNLOAD
      @load_pct = Config::INITIAL_LOAD_PCT
      @paused = false
      @game.paused = false
      @game.next_room = Rooms::NONE
      @game.hand_alpha = 0
      puts "[SOLO_OASIS] LOADING_START FROM=#{@active_room} TO=#{@target_room}"
      nil
    end

    def step_frame : Nil
      dt = Citrine.get_delta_time
      dt = Config::DEFAULT_FRAME_DT if dt <= 0.0_f32
      dt = Config::MAX_FRAME_DT if dt > Config::MAX_FRAME_DT
      @game.dt = dt
      @frame_count += 1
      @load_anim_t += dt

      # Automated 32-room PCSX2 CI soak chord (`Select + L3 + R3 + Triangle`)
      if Citrine::Input.down?(Button::Select) &&
         Citrine::Input.down?(Button::L3) &&
         Citrine::Input.down?(Button::R3) &&
         Citrine::Input.pressed?(Button::Triangle)
        @game.auto_tour = @game.auto_tour == 0 ? 1 : 0
        puts "[SOLO_OASIS] AUTO_TOUR=#{@game.auto_tour}"
      end

      if @state == STATE_LOADING
        step_phased_loading
      else
        step_playing(dt)
      end

      if (@frame_count % Config::SOAK_LOG_INTERVAL_FRAMES) == 0
        emit_telemetry_log!
      end
      nil
    end

    private def unload_current_overlay! : Nil
      Citrine.stop_all_sounds
      Citrine.stop_stream
      if Citrine::Overlay.loaded?
        Citrine::Overlay.unload
      end
      @active_room = Rooms::NONE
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
        if @load_frame == Config::BOOT_UNLOAD_FRAME
          unload_current_overlay!
        elsif @load_frame == Config::BOOT_MOUNT_FRAME
          mount_target_overlay!
        elsif @load_frame >= Config::BOOT_DONE_FRAME
          @initial_boot = false
          @state = STATE_PLAYING
        end
        return
      end

      fast = @game.auto_tour != 0
      unload_f = Config::TRANSITION_UNLOAD_FRAME
      mount_f = fast ? Config::TRANSITION_MOUNT_FRAME_FAST : Config::TRANSITION_MOUNT_FRAME_NORMAL
      done_f = fast ? Config::TRANSITION_DONE_FRAME_FAST : (@initial_boot ? Config::TRANSITION_DONE_FRAME_INITIAL : Config::TRANSITION_DONE_FRAME_NORMAL)

      if @load_frame < unload_f
        @load_phase = Config::LOAD_PHASE_UNLOAD
        @load_pct = (@load_frame * Config::LOAD_PCT_PRE_UNLOAD) // unload_f
      elsif @load_frame == unload_f
        @load_phase = Config::LOAD_PHASE_UNLOAD
        @load_pct = Config::LOAD_PCT_AT_UNLOAD
        unload_current_overlay!
      elsif @load_frame < mount_f
        @load_phase = Config::LOAD_PHASE_MOUNTING
        span = mount_f - unload_f
        @load_pct = Config::LOAD_PCT_AT_UNLOAD + ((@load_frame - unload_f) * Config::LOAD_PCT_MOUNT_SPAN) // (span > 0 ? span : 1)
      elsif @load_frame == mount_f
        @load_phase = Config::LOAD_PHASE_MOUNTED
        @load_pct = Config::LOAD_PCT_AT_MOUNT
        mount_target_overlay!
      elsif @load_frame < done_f
        @load_phase = Config::LOAD_PHASE_SETTLING
        span = done_f - mount_f
        @load_pct = (Config::LOAD_PCT_AT_MOUNT + ((@load_frame - mount_f) * Config::LOAD_PCT_POST_SPAN) // (span > 0 ? span : 1)).clamp(0, Config::MAX_PROGRESS_PCT)
      else
        @state = STATE_PLAYING
      end
      nil
    end

    private def step_playing(dt : Float32) : Nil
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
        Audio.master_volume = @game.master_volume_pct.clamp(0, Config::FULL_VOLUME_PCT).to_f32 * Config::PERCENT_TO_UNIT
        @footsteps.play_next(Config::GLOBAL_FOOTSTEP_VOLUME)
      end

      nxt = @game.next_room
      if nxt >= Rooms::STARTING_ROOM && nxt < Rooms::COUNT
        mark_track_completed_if_final_room! if nxt == Rooms::STARTING_ROOM
        begin_room_transition!(nxt)
      end
      nil
    end

    private def toggle_pause! : Nil
      @paused = !@paused
      @game.paused = @paused
      @pause_page = PAUSE_MAIN
      @pause_sel = PAUSE_SEL_RESUME_OR_VOL
      @nav.reset!
      if @paused
        @pause_entry_vol_pct = @game.master_volume_pct.clamp(0, Config::FULL_VOLUME_PCT)
        Citrine.pause_stream
        Citrine.pause_sounds
      else
        cur_v = @game.master_volume_pct.clamp(0, Config::FULL_VOLUME_PCT)
        if cur_v != @pause_entry_vol_pct
          scale_256 = @pause_entry_vol_pct > 0 ? ((cur_v * Config::PAUSE_SCALE_UNITY_256) // @pause_entry_vol_pct).clamp(0, Config::PAUSE_SCALE_MAX_256) : 0
          Citrine.resume_sounds(scale_256)
        else
          Citrine.resume_sounds
        end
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
          @pause_sel = (@pause_sel + Config::PAUSE_MENU_ITEMS - 1) % Config::PAUSE_MENU_ITEMS
        elsif nav_d
          @pause_sel = (@pause_sel + 1) % Config::PAUSE_MENU_ITEMS
        elsif Controls.interact_pressed?
          case @pause_sel
          when PAUSE_SEL_RESUME_OR_VOL
            toggle_pause!
          when PAUSE_SEL_OPTIONS_SENS
            @pause_page = PAUSE_OPTIONS
            @pause_sel = PAUSE_SEL_RESUME_OR_VOL
          else
            mark_track_completed_if_final_room!
            Citrine.stop_all_sounds
            Citrine.stop_stream
            begin_room_transition!(Rooms::STARTING_ROOM)
          end
        end
      else
        if nav_u
          @pause_sel = (@pause_sel + Config::PAUSE_MENU_ITEMS - 1) % Config::PAUSE_MENU_ITEMS
        elsif nav_d
          @pause_sel = (@pause_sel + 1) % Config::PAUSE_MENU_ITEMS
        elsif @pause_sel == PAUSE_SEL_QUIT_OR_BACK && Controls.interact_pressed?
          @pause_page = PAUSE_MAIN
          @pause_sel = PAUSE_SEL_OPTIONS_SENS
        elsif @pause_sel == PAUSE_SEL_RESUME_OR_VOL
          v = @game.master_volume_pct
          if nav_l
            v = (v - Config::VOLUME_STEP_PCT).clamp(0, Config::FULL_VOLUME_PCT)
          elsif nav_r
            v = (v + Config::VOLUME_STEP_PCT).clamp(0, Config::FULL_VOLUME_PCT)
          end
          if v != @game.master_volume_pct
            @game.master_volume_pct = v
            duck = @game.music_duck_pct.clamp(0, Config::FULL_VOLUME_PCT)
            Citrine.set_stream_volume((v * duck * Config::STREAM_VOL_MAX_255) // Config::STREAM_VOL_DIVISOR)
          end
        elsif @pause_sel == PAUSE_SEL_OPTIONS_SENS
          s = (@game.look_sensitivity * Config::SENS_MILLI_SCALE).round.to_i32
          if nav_l
            s = (s - Config::SENS_MILLI_STEP).clamp(Config::SENS_MILLI_MIN, Config::SENS_MILLI_MAX)
          elsif nav_r
            s = (s + Config::SENS_MILLI_STEP).clamp(Config::SENS_MILLI_MIN, Config::SENS_MILLI_MAX)
          end
          @game.look_sensitivity = s.to_f32 * Config::SENS_MILLI_INV
        end
      end
      nil
    end

    def draw_frame : Nil
      if @state == STATE_LOADING
        if @initial_boot
          LoadingScreen.draw_boot_logo(@tex_boot, @tex_pttl)
        else
          LoadingScreen.draw(@target_room, @load_pct, @load_anim_t, @tex_lsky, @soups_sheet, @tex_boot)
        end
      else
        if Citrine::Overlay.loaded?
          Citrine::Overlay.draw
        else
          Citrine.clear_background(Palette::BLACK)
        end

        hand_a = @game.hand_alpha.clamp(0, Config::MAX_ALPHA_U8_I32)
        if !@paused && hand_a > Config::HAND_MIN_DRAW_ALPHA && @tex_hand.valid?
          @tex_hand.draw(
            Config::HAND_ICON_X,
            Config::HAND_ICON_Y,
            width: Config::HAND_ICON_SIZE,
            height: Config::HAND_ICON_SIZE,
            tint: Palette.with_alpha(Palette::WHITE, hand_a)
          )
        end

        if @paused
          draw_pause_menu
        end
      end
      nil
    end

    private def draw_btn_sheet_cell(cell : Int32, x : Int32, y : Int32, w : Int32, h : Int32, selected : Bool) : Nil
      if @pbtn_sheet.valid?
        tint = selected ? Palette::PAUSE_BTN_SELECTED : Palette::PAUSE_BTN_IDLE
        @pbtn_sheet.draw(cell, x, y, width: w, height: h, tint: tint)
        if selected
          @pbtn_sheet.draw(
            Config::BTN_CELL_CURSOR,
            x + Config::PAUSE_CURSOR_OFFSET_X,
            y + Config::PAUSE_CURSOR_OFFSET_Y,
            width: Config::PAUSE_CURSOR_W,
            height: h - Config::PAUSE_CURSOR_INSET_H
          )
        end
      end
      nil
    end

    private def draw_pause_menu : Nil
      Citrine.draw_rectangle(0, 0, Config::SCREEN_WIDTH, Config::SCREEN_HEIGHT, Palette::PAUSE_BACKDROP_DIM)

      if @pause_page == PAUSE_MAIN
        if @tex_pbg.valid?
          @tex_pbg.draw(Config::PAUSE_BG_X, Config::PAUSE_BG_Y, width: Config::PAUSE_BG_W, height: Config::PAUSE_BG_H, tint: Palette::PAUSE_PANEL_TINT)
        else
          Citrine.draw_rectangle(Config::PAUSE_BG_X, Config::PAUSE_BG_Y, Config::PAUSE_BG_W, Config::PAUSE_BG_H, Palette::PAUSE_PANEL_FALLBACK)
        end

        @tex_pttl.draw(Config::PAUSE_TITLE_X, Config::PAUSE_TITLE_Y, width: Config::PAUSE_TITLE_W, height: Config::PAUSE_TITLE_H) if @tex_pttl.valid?

        draw_btn_sheet_cell(Config::BTN_CELL_RESUME, Config::PAUSE_BTN_X, Config::PAUSE_BTN_RESUME_Y, Config::PAUSE_BTN_W, Config::PAUSE_BTN_H, @pause_sel == PAUSE_SEL_RESUME_OR_VOL)
        draw_btn_sheet_cell(Config::BTN_CELL_OPTIONS, Config::PAUSE_BTN_X, Config::PAUSE_BTN_OPTIONS_Y, Config::PAUSE_BTN_W, Config::PAUSE_BTN_H, @pause_sel == PAUSE_SEL_OPTIONS_SENS)
        draw_btn_sheet_cell(Config::BTN_CELL_QUIT, Config::PAUSE_BTN_X, Config::PAUSE_BTN_QUIT_Y, Config::PAUSE_BTN_W, Config::PAUSE_BTN_H, @pause_sel == PAUSE_SEL_QUIT_OR_BACK)
      else
        if @tex_obg.valid?
          @tex_obg.draw(Config::OPTIONS_BG_X, Config::OPTIONS_BG_Y, width: Config::OPTIONS_BG_W, height: Config::OPTIONS_BG_H)
        else
          Citrine.draw_rectangle(Config::OPTIONS_BG_X, Config::OPTIONS_BG_Y, Config::OPTIONS_BG_W, Config::OPTIONS_BG_H, Palette::OPTIONS_PANEL_FALLBACK)
        end

        vol = @game.master_volume_pct.clamp(0, Config::FULL_VOLUME_PCT)
        sens_m = (@game.look_sensitivity * Config::SENS_MILLI_SCALE).round.to_i32.clamp(Config::SENS_MILLI_MIN, Config::SENS_MILLI_MAX)
        sens_pct = ((sens_m - Config::SENS_MILLI_MIN) * Config::FULL_VOLUME_PCT) // Config::SENS_MILLI_SPAN
        ink = Palette::MENU_INK_DARK

        if @pause_sel == PAUSE_SEL_RESUME_OR_VOL && @pbtn_sheet.valid?
          @pbtn_sheet.draw(Config::BTN_CELL_CURSOR, Config::OPTIONS_CURSOR_X, Config::OPTIONS_VOL_CURSOR_Y, width: Config::OPTIONS_CURSOR_W, height: Config::OPTIONS_CURSOR_H)
        end
        @ui_font.draw_centered("VOLUME:", Config::OPTIONS_LABEL_CX, Config::OPTIONS_VOL_LABEL_Y, Config::OPTIONS_FONT_SIZE, ink)
        @ui_font.draw_centered("#{vol}%", Config::OPTIONS_LABEL_CX, Config::OPTIONS_VOL_VALUE_Y, Config::OPTIONS_FONT_SIZE, ink)
        @tex_ruler.draw(Config::OPTIONS_RULER_X, Config::OPTIONS_VOL_RULER_Y, width: Config::OPTIONS_RULER_W, height: Config::OPTIONS_RULER_H) if @tex_ruler.valid?
        if @tex_shand.valid?
          hx0 = Config::OPTIONS_SLIDER_BASE_X + (vol * Config::OPTIONS_SLIDER_SPAN_X) // Config::FULL_VOLUME_PCT
          @tex_shand.draw(hx0, Config::OPTIONS_VOL_HAND_Y, width: Config::OPTIONS_HAND_W, height: Config::OPTIONS_HAND_H)
        end

        if @pause_sel == PAUSE_SEL_OPTIONS_SENS && @pbtn_sheet.valid?
          @pbtn_sheet.draw(Config::BTN_CELL_CURSOR, Config::OPTIONS_CURSOR_X, Config::OPTIONS_SENS_CURSOR_Y, width: Config::OPTIONS_CURSOR_W, height: Config::OPTIONS_CURSOR_H)
        end
        @ui_font.draw_centered("SENSITIVITY:", Config::OPTIONS_LABEL_CX, Config::OPTIONS_SENS_LABEL_Y, Config::OPTIONS_FONT_SIZE, ink)
        @ui_font.draw_centered("#{sens_pct}%", Config::OPTIONS_LABEL_CX, Config::OPTIONS_SENS_VALUE_Y, Config::OPTIONS_FONT_SIZE, ink)
        @tex_ruler.draw(Config::OPTIONS_RULER_X, Config::OPTIONS_SENS_RULER_Y, width: Config::OPTIONS_RULER_W, height: Config::OPTIONS_RULER_H) if @tex_ruler.valid?
        if @tex_shand.valid?
          hx1 = Config::OPTIONS_SLIDER_BASE_X + (sens_pct * Config::OPTIONS_SLIDER_SPAN_X) // Config::FULL_VOLUME_PCT
          @tex_shand.draw(hx1, Config::OPTIONS_SENS_HAND_Y, width: Config::OPTIONS_HAND_W, height: Config::OPTIONS_HAND_H)
        end

        draw_btn_sheet_cell(Config::BTN_CELL_BACK, Config::OPTIONS_BACK_X, Config::OPTIONS_BACK_Y, Config::OPTIONS_BACK_W, Config::OPTIONS_BACK_H, @pause_sel == PAUSE_SEL_QUIT_OR_BACK)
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
      st_ms = (@game.stream_seconds * Config::MS_PER_SECOND).to_i32
      puts "[SOAK] F=#{@frame_count} STATE=#{@state} ROOM=#{@active_room} OVL=#{ovl_id} TR=#{tr_cnt} STREAM_MS=#{st_ms} LIVE_B=#{live_b} MAPPED_B=#{mapped_b} VRAM_FREE=#{vram_free} SPU_FREE=#{spu_free}"
      nil
    end
  end
end

Citrine.boot_screen(false)
Citrine.init_window(SoloOasis::Config::SCREEN_WIDTH, SoloOasis::Config::SCREEN_HEIGHT, "Solo Oasis : Unlimited Places (PS2)")
Citrine.set_target_fps(SoloOasis::Config::TARGET_FPS)

shell = SoloOasis::HostShell.new

Citrine.main_loop do
  shell.step_frame

  Citrine.begin_drawing
  shell.draw_frame
  Citrine.end_drawing
end

Citrine.close_window
