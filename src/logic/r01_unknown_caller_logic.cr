# R01: `unknown_caller` — Interactive 2D Payphone Dialpad & 23 On-Demand SPU2 Calls

require "citrine"
require "citrine/ui"
require "citrine/audio"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"

module SoloOasis
  class UnknownCallerLogic
    DIAL_KEYS_SHEET_COLS = 4
    DIAL_KEYS_SHEET_ROWS = 4

    KEY_COL_0_X   = 0.065_f32
    KEY_COL_1_X   = 0.393_f32
    KEY_COL_2_X   = 0.734_f32
    KEY_ROW_0_Y   = 0.041_f32
    KEY_ROW_1_Y   = 0.301_f32
    KEY_ROW_2_Y   = 0.552_f32
    KEY_ROW_3_Y   = 0.801_f32
    KEY_NORM_W    = 0.226_f32
    KEY_NORM_H    = 0.156_f32
    HANGUP_NORM_X = 0.930_f32
    HANGUP_NORM_Y = 0.004_f32
    HANGUP_NORM_W = 0.060_f32
    HANGUP_NORM_H = 0.042_f32

    KEY_PRESS_FLASH_SEC   =  0.14_f32
    MUSIC_DUCK_CALL_PCT   =        10
    MUSIC_DUCK_CALL_VOL   =  0.10_f32
    MIN_CALL_DUR_SEC      =  0.25_f32
    FALLBACK_CALL_DUR_SEC = 12.00_f32
    CALL_TAIL_PAD_SEC     =  0.15_f32
    HANGUP_PAUSE_SEC      =  0.50_f32

    FNV_OFFSET_BASIS       = 2166136261_u32
    FNV_PRIME              =   16777619_u32
    FALLBACK_CALL_VARIANTS =          3_u32
    SINGLE_DIGIT_SLOT_MAX  =             10
    NUMBERED_CALL_SLOT_MAX =             20

    DIALPAD_PANEL_X   = 178
    DIALPAD_PANEL_Y   =  52
    DIALPAD_PANEL_W   = 300
    DIALPAD_PANEL_H   = 386
    FOCUS_HALO_PAD_PX =   4

    @base : RoomBase
    @dial_bg : Texture
    @dial_keys : SpriteSheet
    @pickup_sfx : Sound
    @hangup_sfx : Sound
    @dtmf : Citrine::Audio::SoundGroup
    @key_rects : Array(Rect)
    @grid : Citrine::UI::FocusGrid

    @dialpad_open : Bool
    @dialed : String
    @press_key : Int32
    @press_t : Float32
    @call_active : Bool
    @call_elapsed : Float32
    @call_target_dur : Float32
    @hangup_delay : Float32
    @active_call : Sound

    def initialize(@base : RoomBase)
      @base.register_interact_prop(UnknownCallerItems::PROP_PAYPHONE_RECEIVER, "payphone_receiver")

      @dial_bg = Texture.load(@base.asset_path("d_bg.cbt"))
      @dial_keys = SpriteSheet.load(@base.asset_path("d_keys.cbt"), DIAL_KEYS_SHEET_COLS, DIAL_KEYS_SHEET_ROWS)
      @pickup_sfx = Audio.load_sfx(@base.asset_path("pickup.vag"))
      @hangup_sfx = Audio.load_sfx(@base.asset_path("hangup.vag"))
      @dtmf = Citrine::Audio::SoundGroup.load([
        @base.asset_path("dtmf0.vag"),
        @base.asset_path("dtmf1.vag"),
        @base.asset_path("dtmf2.vag"),
        @base.asset_path("dtmf3.vag"),
      ], Audio::Bus::SFX)

      @key_rects = [] of Rect
      k = 0
      while k < UnknownCallerItems::DIAL_GRID_KEY_COUNT
        col = k % UnknownCallerItems::DIAL_GRID_COLS
        row = k // UnknownCallerItems::DIAL_GRID_COLS
        rx = col == 0 ? KEY_COL_0_X : (col == 1 ? KEY_COL_1_X : KEY_COL_2_X)
        ry = row == 0 ? KEY_ROW_0_Y : (row == 1 ? KEY_ROW_1_Y : (row == 2 ? KEY_ROW_2_Y : KEY_ROW_3_Y))
        @key_rects << Rect.new(rx, ry, KEY_NORM_W, KEY_NORM_H)
        k += 1
      end
      @key_rects << Rect.new(HANGUP_NORM_X, HANGUP_NORM_Y, HANGUP_NORM_W, HANGUP_NORM_H)

      @grid = Citrine::UI::FocusGrid.new(
        UnknownCallerItems::DIAL_GRID_COLS,
        UnknownCallerItems::DIAL_GRID_ROWS,
        true,
        UnknownCallerItems::DEFAULT_FOCUS_KEY,
        false
      )
      @dialpad_open = false
      @dialed = ""
      @press_key = -1
      @press_t = 0.0_f32
      @call_active = false
      @call_elapsed = 0.0_f32
      @call_target_dur = 0.0_f32
      @hangup_delay = -1.0_f32
      @active_call = Sound.new(0_u32)

      @base.fps.on_primary_interact do |_ctrl, hit|
        if !@dialpad_open && hit.user_id == UnknownCallerItems::PROP_PAYPHONE_RECEIVER
          open_dialpad!
        end
      end
    end

    def set_key_rect(idx : Int32, nx : Float32, ny : Float32, nw : Float32, nh : Float32) : Nil
      if idx >= 0 && idx < @key_rects.size
        @key_rects[idx] = Rect.new(nx, ny, nw, nh)
      end
      nil
    end

    private def restore_music_volume! : Nil
      @base.state.music_duck_pct = Config::FULL_VOLUME_PCT
      vol_pct = @base.state.master_volume_pct.clamp(0, Config::FULL_VOLUME_PCT)
      Audio.master_volume = vol_pct.to_f32 * Config::PERCENT_TO_UNIT
      Audio.music_volume = 1.0_f32
      nil
    end

    private def unload_active_call! : Nil
      if @active_call.valid?
        @active_call.stop
        @active_call.unload
      end
      @call_active = false
      @hangup_delay = -1.0_f32
      restore_music_volume!
      nil
    end

    private def open_dialpad! : Nil
      return if @dialpad_open || @call_active || @hangup_delay >= 0.0_f32
      @dialpad_open = true
      @dialed = ""
      @grid.reset!(UnknownCallerItems::DEFAULT_FOCUS_KEY)
      @press_key = -1
      @press_t = 0.0_f32
      @base.fps.locked = true
      @base.state.hand_alpha = 0
      @pickup_sfx.play
      nil
    end

    private def close_dialpad! : Nil
      @dtmf.stop_all
      unload_active_call!
      @dialpad_open = false
      @dialed = ""
      @press_key = -1
      @press_t = 0.0_f32
      @base.fps.locked = false
      @hangup_sfx.play
      nil
    end

    private def resolve_call_slot(s : String) : Int32
      if s == "*67"
        UnknownCallerItems::CALL_STAR_67
      elsif s == "*69"
        UnknownCallerItems::CALL_STAR_69
      elsif s == "2733487"
        UnknownCallerItems::CALL_CREEP_2733487
      elsif s == "2797825"
        UnknownCallerItems::CALL_CRYSTAL_2797825
      elsif s == "2874527"
        UnknownCallerItems::CALL_DUNGEON_2874527
      elsif s == "4839333"
        UnknownCallerItems::CALL_4839333
      elsif s == "5237483"
        UnknownCallerItems::CALL_5237483
      elsif s == "5558689"
        UnknownCallerItems::CALL_5558689
      elsif s == "5558986"
        UnknownCallerItems::CALL_5558986
      elsif s == "8432867"
        UnknownCallerItems::CALL_8432867
      elsif s == "8436397"
        UnknownCallerItems::CALL_8436397
      elsif s == "8436666"
        UnknownCallerItems::CALL_8436666
      elsif s == "8438775"
        UnknownCallerItems::CALL_8438775
      elsif s == "8664298"
        UnknownCallerItems::CALL_CACTUS_8664298
      elsif s == "8687867"
        UnknownCallerItems::CALL_8687867
      elsif s == "7667474"
        UnknownCallerItems::CALL_7667474
      elsif s == "174663#"
        UnknownCallerItems::CALL_SECRET_174663
      elsif s == "5707025"
        UnknownCallerItems::CALL_5707025
      elsif s == "911"
        UnknownCallerItems::CALL_EMERGENCY_911
      elsif s == "3621"
        UnknownCallerItems::CALL_3621
      elsif s.bytesize >= UnknownCallerItems::MIN_HASH_DIGITS
        h = FNV_OFFSET_BASIS
        i = 0
        while i < s.bytesize
          h = (h ^ s.byte_at(i).to_u32) &* FNV_PRIME
          i += 1
        end
        UnknownCallerItems::CALL_WRONG_NUMBER_A + (h % FALLBACK_CALL_VARIANTS).to_i32
      else
        UnknownCallerItems::CALL_UNRESOLVED
      end
    end

    private def call_vag_filename(slot : Int32) : String
      if slot >= 0 && slot < SINGLE_DIGIT_SLOT_MAX
        "call0#{slot}.vag"
      elsif slot >= SINGLE_DIGIT_SLOT_MAX && slot < NUMBERED_CALL_SLOT_MAX
        "call#{slot}.vag"
      elsif slot == UnknownCallerItems::CALL_WRONG_NUMBER_A
        "wrong0.vag"
      elsif slot == UnknownCallerItems::CALL_WRONG_NUMBER_B
        "wrong1.vag"
      else
        "busy0.vag"
      end
    end

    private def key_char_string(k : Int32) : String
      case k
      when  0 then "1"
      when  1 then "2"
      when  2 then "3"
      when  3 then "4"
      when  4 then "5"
      when  5 then "6"
      when  6 then "7"
      when  7 then "8"
      when  8 then "9"
      when  9 then "*"
      when 10 then "0"
      else         "#"
      end
    end

    private def press_key!(k : Int32) : Nil
      if k == UnknownCallerItems::DIAL_KEY_HANGUP
        close_dialpad!
        return
      end
      return if @call_active || @hangup_delay >= 0.0_f32 || @dialed.bytesize >= UnknownCallerItems::MAX_DIAL_DIGITS

      @dialed = @dialed + key_char_string(k)
      @press_key = k
      @press_t = KEY_PRESS_FLASH_SEC
      @dtmf.stop_all
      @dtmf.play(k & UnknownCallerItems::DTMF_TONE_MASK)

      slot = resolve_call_slot(@dialed)
      if slot >= 0
        start_resolved_call!(slot)
      end
      nil
    end

    private def start_resolved_call!(slot : Int32) : Nil
      @dtmf.stop_all
      unload_active_call!
      @dialpad_open = false
      @dialed = ""
      @press_key = -1
      @press_t = 0.0_f32
      @base.fps.locked = true
      @base.state.hand_alpha = 0

      @base.state.music_duck_pct = MUSIC_DUCK_CALL_PCT
      vol_pct = @base.state.master_volume_pct.clamp(0, Config::FULL_VOLUME_PCT)
      Audio.master_volume = vol_pct.to_f32 * Config::PERCENT_TO_UNIT
      Audio.music_volume = MUSIC_DUCK_CALL_VOL

      vfile = call_vag_filename(slot)
      Citrine.pause_stream
      @active_call = Audio.load_voice(@base.asset_path(vfile))
      Citrine.resume_stream

      if @active_call.valid?
        @active_call.play
        @call_active = true
        @call_elapsed = 0.0_f32
        dur = @active_call.duration
        @call_target_dur = (dur > MIN_CALL_DUR_SEC ? dur : FALLBACK_CALL_DUR_SEC) + CALL_TAIL_PAD_SEC
      else
        restore_music_volume!
        @base.fps.locked = false
        @base.state.hide_titlecard = false
      end
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @press_t -= dt if @press_t > 0.0_f32

      if @call_active
        @base.state.hand_alpha = 0
        @base.fps.locked = true
        @call_elapsed += dt
        if @call_elapsed >= @call_target_dur
          if @active_call.valid?
            @active_call.stop
            @active_call.unload
          end
          @call_active = false
          @hangup_delay = HANGUP_PAUSE_SEC
        end
        return
      end

      if @hangup_delay >= 0.0_f32
        @base.state.hand_alpha = 0
        @base.fps.locked = true
        @hangup_delay -= dt
        if @hangup_delay <= 0.0_f32
          @hangup_delay = -1.0_f32
          restore_music_volume!
          @hangup_sfx.play
          @base.fps.locked = false
          @base.state.hide_titlecard = false
        end
        return
      end

      if !@dialpad_open
        if @base.fps.focused_user_id == UnknownCallerItems::PROP_PAYPHONE_RECEIVER && @base.interact_pressed?
          open_dialpad!
        end
        return
      end

      @base.state.hand_alpha = 0
      @grid.update(dt)

      if Controls.interact_pressed?
        press_key!(@grid.index)
      end
      nil
    end

    def draw_2d : Nil
      return unless @dialpad_open

      @dial_bg.draw(DIALPAD_PANEL_X, DIALPAD_PANEL_Y, width: DIALPAD_PANEL_W, height: DIALPAD_PANEL_H) if @dial_bg.valid?

      sel = @grid.index
      if @dial_keys.valid? && sel >= 0 && sel < @key_rects.size
        rc = @key_rects[sel]
        bx = DIALPAD_PANEL_X + (rc.x * DIALPAD_PANEL_W.to_f32).round.to_i32
        by = DIALPAD_PANEL_Y + (rc.y * DIALPAD_PANEL_H.to_f32).round.to_i32
        bw = (rc.width * DIALPAD_PANEL_W.to_f32).round.to_i32
        bh = (rc.height * DIALPAD_PANEL_H.to_f32).round.to_i32

        cx = bx + bw // 2
        cy = by + bh // 2
        rad = ((bw > bh ? bw : bh) // 2) + FOCUS_HALO_PAD_PX
        Citrine.draw_circle(cx, cy, rad, Palette::DIALPAD_FOCUS_HALO)

        pressed = (@press_t > 0.0_f32 && @press_key == sel)
        btint = pressed ? Palette::DIALPAD_KEY_PRESSED : Palette::DIALPAD_KEY_IDLE
        @dial_keys.draw(sel, bx, by, width: bw, height: bh, tint: btint)
      end
      nil
    end

    def on_exit : Nil
      @dtmf.stop_all
      unload_active_call!
    end
  end
end
