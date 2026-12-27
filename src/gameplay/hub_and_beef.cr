# Custom PS2 Gameplay Controllers for Hub (`R00`) & Beef Track (`R01..R08`)

require "citrine"
require "citrine/math"
require "citrine/draw3d"
require "citrine/gl"
require "citrine/audio"
require "citrine/billboard3d"
require "citrine/particles3d"
require "citrine/collision3d"
require "citrine/fps"
require "../shared/ipc"
require "../shared/room_base"
require "../shared/sequence_player"

module SoloOasis
  # ---------------------------------------------------------------------------
  # R00: starting_room — Apartment Hub & 4 Soup Portals (Beef, Chicken, Veggie, Mushroom)
  # ---------------------------------------------------------------------------
  class StartingRoomLogic
    @base : RoomBase
    @armed : Bool

    def initialize(@base : RoomBase)
      @base.exit_enabled = false
      @armed = false
      sync_mushroom_visibility!
    end

    private def mushroom_unlocked? : Bool
      ipc = @base.ipc
      ipc[SoloOasisIPC::IPC_HAS_BEEF] != 0 &&
        ipc[SoloOasisIPC::IPC_HAS_CHICKEN] != 0 &&
        ipc[SoloOasisIPC::IPC_HAS_VEGGIE] != 0
    end

    private def sync_mushroom_visibility! : Nil
      # Sprite 3 (`sp03.cbt`) is `Mushroom/Soup` and Zone 14 is `Mushroom/Info`
      unlocked = mushroom_unlocked?
      @base.set_sprite_visible(3, unlocked)
      @base.set_zone_enabled(14, unlocked)
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      sync_mushroom_visibility!

      # Match Godot `%Timer` arming delay so spawning never triggers a portal early
      if @base.room_time >= 0.45_f32
        @armed = true
      end
      return unless @armed

      w = @base.world
      ipc = @base.ipc
      return if ipc[SoloOasisIPC::IPC_NEXT_ROOM] >= 0

      if w.trigger_active?(101)
        ipc[SoloOasisIPC::IPC_HAS_BEEF] = 1
        @base.request_transition(1) # R01: unknown_caller
      elsif w.trigger_active?(102)
        ipc[SoloOasisIPC::IPC_HAS_CHICKEN] = 1
        @base.request_transition(10) # R10: a_sunday_drive
      elsif w.trigger_active?(103)
        ipc[SoloOasisIPC::IPC_HAS_VEGGIE] = 1
        @base.request_transition(23) # R23: workplace-2025-gh
      elsif mushroom_unlocked? && w.trigger_active?(104)
        @base.request_transition(30) # R30: the_press_conference
      end
      nil
    end

    def draw_2d_extra : Nil
      # Subtle progress pips in bottom-left showing tasted soups (Beef / Chicken / Veggie)
      ipc = @base.ipc
      b_done = ipc[SoloOasisIPC::IPC_HAS_BEEF] != 0
      c_done = ipc[SoloOasisIPC::IPC_HAS_CHICKEN] != 0
      v_done = ipc[SoloOasisIPC::IPC_HAS_VEGGIE] != 0
      Citrine.draw_circle(24, 424, 5, b_done ? Color.new(212_u8, 72_u8, 60_u8, 230_u8) : Color.new(60_u8, 56_u8, 68_u8, 160_u8))
      Citrine.draw_circle(40, 424, 5, c_done ? Color.new(236_u8, 184_u8, 58_u8, 230_u8) : Color.new(60_u8, 56_u8, 68_u8, 160_u8))
      Citrine.draw_circle(56, 424, 5, v_done ? Color.new(78_u8, 192_u8, 108_u8, 230_u8) : Color.new(60_u8, 56_u8, 68_u8, 160_u8))
      if b_done && c_done && v_done
        Citrine.draw_circle(72, 424, 6, Color.new(186_u8, 84_u8, 234_u8, 245_u8))
      end
      nil
    end

    def free! : Nil
    end
  end

  # ---------------------------------------------------------------------------
  # R01: unknown_caller — Interactive 2D Payphone Dialpad & 23 On-Demand SPU2 Calls
  # ---------------------------------------------------------------------------
  class UnknownCallerLogic
    @base : RoomBase
    @dial_bg : Texture
    @dial_keys : Texture
    @sfx_pickup : UInt32
    @sfx_hangup : UInt32
    @dtmf : Pointer(UInt32)
    @call_durs : Pointer(Float32)
    @key_rects : Pointer(Float32)

    @dialpad_open : Bool
    @sel_idx : Int32 # 0..11 = 1..9,*,0,# ; 12 = Close
    @digits : Pointer(UInt8)
    @digit_len : Int32
    @press_key : Int32
    @press_t : Float32
    @stick_cd : Float32
    @call_active : Bool
    @call_elapsed : Float32
    @call_target_dur : Float32
    @hangup_delay : Float32
    @active_call_snd : UInt32

    def initialize(@base : RoomBase)
      @dial_bg = Texture.load(@base.asset_path("d_bg.cbt"))
      @dial_keys = Texture.load(@base.asset_path("d_keys.cbt"))
      @sfx_pickup = Citrine.load_sound(@base.asset_path("pickup.vag"))
      @sfx_hangup = Citrine.load_sound(@base.asset_path("hangup.vag"))
      @dtmf = Pointer(UInt32).malloc(4)
      @dtmf[0] = Citrine.load_sound(@base.asset_path("dtmf0.vag"))
      @dtmf[1] = Citrine.load_sound(@base.asset_path("dtmf1.vag"))
      @dtmf[2] = Citrine.load_sound(@base.asset_path("dtmf2.vag"))
      @dtmf[3] = Citrine.load_sound(@base.asset_path("dtmf3.vag"))

      @call_durs = Pointer(Float32).malloc(24)
      i = 0
      while i < 24
        @call_durs[i] = 15.0_f32
        i += 1
      end

      @key_rects = Pointer(Float32).malloc(13 * 4)
      k = 0
      while k < 12
        col = k % 3
        row = k // 3
        @key_rects[k * 4 + 0] = col == 0 ? 0.065_f32 : (col == 1 ? 0.393_f32 : 0.734_f32)
        @key_rects[k * 4 + 1] = row == 0 ? 0.041_f32 : (row == 1 ? 0.301_f32 : (row == 2 ? 0.552_f32 : 0.801_f32))
        @key_rects[k * 4 + 2] = 0.226_f32
        @key_rects[k * 4 + 3] = 0.156_f32
        k += 1
      end
      @key_rects[12 * 4 + 0] = 0.930_f32
      @key_rects[12 * 4 + 1] = 0.004_f32
      @key_rects[12 * 4 + 2] = 0.060_f32
      @key_rects[12 * 4 + 3] = 0.042_f32

      @dialpad_open = false
      @sel_idx = 4 # Start centered on '5'
      @digits = Pointer(UInt8).malloc(16)
      @digit_len = 0
      @press_key = -1
      @press_t = 0.0_f32
      @stick_cd = 0.0_f32
      @call_active = false
      @call_elapsed = 0.0_f32
      @call_target_dur = 0.0_f32
      @hangup_delay = -1.0_f32
      @active_call_snd = 0_u32
    end

    def set_call_duration(slot : Int32, dur : Float32) : Nil
      if slot >= 0 && slot < 24
        @call_durs[slot] = dur
      end
      nil
    end

    def set_key_rect(idx : Int32, nx : Float32, ny : Float32, nw : Float32, nh : Float32) : Nil
      if idx >= 0 && idx < 13
        b = idx * 4
        @key_rects[b + 0] = nx
        @key_rects[b + 1] = ny
        @key_rects[b + 2] = nw
        @key_rects[b + 3] = nh
      end
      nil
    end

    private def play_sfx(h : UInt32) : Nil
      return if h == 0_u32
      vol = Audio.compute_effective_volume(Audio::Bus::SFX, 1.0_f32)
      Citrine.set_sound_volume(h, vol)
      Citrine.play_sound(h)
      nil
    end

    private def stop_all_dtmf! : Nil
      i = 0
      while i < 4
        Citrine.stop_sound(@dtmf[i]) if @dtmf[i] > 0_u32
        i += 1
      end
      nil
    end

    private def restore_music_volume! : Nil
      Audio.music_volume = 1.0_f32
      vol_pct = @base.ipc[SoloOasisIPC::IPC_VOL_PCT].clamp(0, 100)
      Citrine.set_stream_volume((vol_pct * 255) // 100)
      nil
    end

    private def unload_active_call! : Nil
      if @active_call_snd > 0_u32
        Citrine.stop_sound(@active_call_snd)
        Citrine.unload_sound(@active_call_snd)
        @active_call_snd = 0_u32
      end
      @call_active = false
      @hangup_delay = -1.0_f32
      restore_music_volume!
      nil
    end

    private def open_dialpad! : Nil
      return if @dialpad_open || @call_active || @hangup_delay >= 0.0_f32
      @dialpad_open = true
      @digit_len = 0
      @sel_idx = 4
      @press_key = -1
      @press_t = 0.0_f32
      @base.fps.locked = true
      @base.ipc[SoloOasisIPC::IPC_HIDE_TITLECARD] = 1
      @base.ipc[SoloOasisIPC::IPC_HAND_ALPHA] = 0
      play_sfx(@sfx_pickup)
      nil
    end

    private def close_dialpad! : Nil
      stop_all_dtmf!
      unload_active_call!
      @dialpad_open = false
      @digit_len = 0
      @press_key = -1
      @press_t = 0.0_f32
      @base.fps.locked = false
      @base.ipc[SoloOasisIPC::IPC_HIDE_TITLECARD] = 0
      play_sfx(@sfx_hangup)
      nil
    end

    private def current_dial_string : String
      return "" if @digit_len <= 0
      String.new(@digits, @digit_len)
    end

    # Maps exact 20 named numbers -> 0..19, else deterministic FNV hash -> 20(wrong0), 21(wrong1), 22(busy0)
    private def resolve_call_slot(s : String) : Int32
      if s == "*67"
        0
      elsif s == "*69"
        1
      elsif s == "2733487"
        2
      elsif s == "2797825"
        3
      elsif s == "2874527"
        4
      elsif s == "4839333"
        5
      elsif s == "5237483"
        6
      elsif s == "5558689"
        7
      elsif s == "5558986"
        8
      elsif s == "8432867"
        9
      elsif s == "8436397"
        10
      elsif s == "8436666"
        11
      elsif s == "8438775"
        12
      elsif s == "8664298"
        13
      elsif s == "8687867"
        14
      elsif s == "7667474"
        15
      elsif s == "174663#"
        16
      elsif s == "5707025"
        17
      elsif s == "911"
        18
      elsif s == "3621"
        19
      elsif s.bytesize >= 7
        h = 2166136261_u32
        i = 0
        while i < s.bytesize
          h = (h ^ s.byte_at(i).to_u32) &* 16777619_u32
          i += 1
        end
        20 + (h % 3_u32).to_i32
      else
        -1
      end
    end

    private def call_vag_filename(slot : Int32) : String
      if slot >= 0 && slot < 10
        "call0#{slot}.vag"
      elsif slot >= 10 && slot < 20
        "call#{slot}.vag"
      elsif slot == 20
        "wrong0.vag"
      elsif slot == 21
        "wrong1.vag"
      else
        "busy0.vag"
      end
    end

    private def press_key!(k : Int32) : Nil
      if k == 12
        close_dialpad!
        return
      end
      return if @call_active || @hangup_delay >= 0.0_f32 || @digit_len >= 11

      ch = if k < 9
             (0x31 + k).to_u8 # '1'..'9'
           elsif k == 9
             0x2A_u8 # '*'
           elsif k == 10
             0x30_u8 # '0'
           else
             0x23_u8 # '#'
           end

      @digits[@digit_len] = ch
      @digit_len += 1
      @press_key = k
      @press_t = 0.14_f32
      stop_all_dtmf!
      play_sfx(@dtmf[k & 3])

      dialed = current_dial_string
      slot = resolve_call_slot(dialed)
      if slot >= 0
        start_resolved_call!(slot)
      end
      nil
    end

    # Matches Godot `Payphone/Dialpad` (`GDScript_2vctv`):
    # Immediately closes the dialpad UI, locks the character controller until the call ends (+0.5s hangup),
    # ducks room music, and plays the call audio!
    private def start_resolved_call!(slot : Int32) : Nil
      stop_all_dtmf!
      unload_active_call!
      @dialpad_open = false
      @digit_len = 0
      @press_key = -1
      @press_t = 0.0_f32
      @base.fps.locked = true
      @base.ipc[SoloOasisIPC::IPC_HAND_ALPHA] = 0

      Audio.music_volume = 0.10_f32
      vol_pct = @base.ipc[SoloOasisIPC::IPC_VOL_PCT].clamp(0, 100)
      Citrine.set_stream_volume((vol_pct * 26) // 100)

      vfile = call_vag_filename(slot)
      Citrine.pause_stream
      @active_call_snd = Citrine.load_sound(@base.asset_path(vfile))
      Citrine.resume_stream
      Citrine.set_stream_volume((vol_pct * 26) // 100)

      if @active_call_snd > 0_u32
        vol = Audio.compute_effective_volume(Audio::Bus::Voice, 1.0_f32)
        Citrine.set_sound_volume(@active_call_snd, vol)
        Citrine.play_sound(@active_call_snd)
        @call_active = true
        @call_elapsed = 0.0_f32
        @call_target_dur = @call_durs[slot] + 0.15_f32
      else
        restore_music_volume!
        @base.fps.locked = false
        @base.ipc[SoloOasisIPC::IPC_HIDE_TITLECARD] = 0
      end
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @press_t -= dt if @press_t > 0.0_f32
      @stick_cd -= dt if @stick_cd > 0.0_f32

      # Active call playing with UI closed and character controller locked:
      if @call_active
        @base.ipc[SoloOasisIPC::IPC_HAND_ALPHA] = 0
        @base.fps.locked = true
        @call_elapsed += dt
        if @call_elapsed >= @call_target_dur
          if @active_call_snd > 0_u32
            Citrine.stop_sound(@active_call_snd)
            Citrine.unload_sound(@active_call_snd)
            @active_call_snd = 0_u32
          end
          @call_active = false
          @hangup_delay = 0.50_f32
        end
        return
      end

      if @hangup_delay >= 0.0_f32
        @base.ipc[SoloOasisIPC::IPC_HAND_ALPHA] = 0
        @base.fps.locked = true
        @hangup_delay -= dt
        if @hangup_delay <= 0.0_f32
          @hangup_delay = -1.0_f32
          restore_music_volume!
          play_sfx(@sfx_hangup)
          @base.fps.locked = false
          @base.ipc[SoloOasisIPC::IPC_HIDE_TITLECARD] = 0
        end
        return
      end

      if !@dialpad_open
        if @base.fps.focused_user_id == 50 && @base.fps.primary_interact_pressed?
          open_dialpad!
        end
        return
      end

      @base.ipc[SoloOasisIPC::IPC_HAND_ALPHA] = 0

      if Citrine.button_pressed?(0, Button::Circle) || Citrine.button_pressed?(0, Button::Triangle) ||
         Citrine.button_pressed?(1, Button::Circle) || Citrine.button_pressed?(1, Button::Triangle)
        close_dialpad!
        return
      end

      if Citrine.button_pressed?(0, Button::Square) || Citrine.button_pressed?(1, Button::Square)
        @digit_len -= 1 if @digit_len > 0
      end

      # D-Pad + Left Analog Stick navigation (`3x4` grid `0..11` + top-right `12 = Close X`)
      lx = Citrine.left_stick_x(0)
      ly = Citrine.left_stick_y(0)
      nav_l = Citrine.button_pressed?(0, Button::Left) || Citrine.button_pressed?(1, Button::Left)
      nav_r = Citrine.button_pressed?(0, Button::Right) || Citrine.button_pressed?(1, Button::Right)
      nav_u = Citrine.button_pressed?(0, Button::Up) || Citrine.button_pressed?(1, Button::Up)
      nav_d = Citrine.button_pressed?(0, Button::Down) || Citrine.button_pressed?(1, Button::Down)
      if @stick_cd <= 0.0_f32
        if lx < -0.55_f32
          nav_l = true
          @stick_cd = 0.18_f32
        elsif lx > 0.55_f32
          nav_r = true
          @stick_cd = 0.18_f32
        elsif ly < -0.55_f32
          nav_u = true
          @stick_cd = 0.18_f32
        elsif ly > 0.55_f32
          nav_d = true
          @stick_cd = 0.18_f32
        end
      end

      if nav_l
        if @sel_idx == 12
          @sel_idx = 2
        elsif @sel_idx < 12 && (@sel_idx % 3) > 0
          @sel_idx -= 1
        end
      elsif nav_r
        if @sel_idx == 2
          @sel_idx = 12
        elsif @sel_idx < 12 && (@sel_idx % 3) < 2
          @sel_idx += 1
        end
      elsif nav_u
        if @sel_idx <= 2
          @sel_idx = 12
        elsif @sel_idx < 12
          @sel_idx -= 3
        end
      elsif nav_d
        if @sel_idx == 12
          @sel_idx = 2
        elsif @sel_idx < 9
          @sel_idx += 3
        end
      end

      if Citrine.button_pressed?(0, Button::Cross) || Citrine.button_pressed?(1, Button::Cross)
        press_key!(@sel_idx)
      end
      nil
    end

    def draw_2d : Nil
      return unless @dialpad_open

      # High-res 512x512 Phone UI (`397:511` native aspect -> `300x386` bottom-anchored, zero extra text!)
      pw = 300
      ph = 386
      px = 178
      py = 52
      if @dial_bg.handle > 0_u32
        @dial_bg.draw(px, py, width: pw, height: ph)
      end

      # Draw focused / pressed button from 512x512 `4x4` tight-cropped `d_keys.cbt` (128x128 per button!)
      if @dial_keys.handle > 0_u32 && @sel_idx >= 0 && @sel_idx <= 12
        rb = @sel_idx * 4
        bx = px + (@key_rects[rb + 0] * pw.to_f32).round.to_i32
        by = py + (@key_rects[rb + 1] * ph.to_f32).round.to_i32
        bw = (@key_rects[rb + 2] * pw.to_f32).round.to_i32
        bh = (@key_rects[rb + 3] * ph.to_f32).round.to_i32

        # Subtle glowing focus ring around active button so controller cursor is unmistakable
        cx = bx + bw // 2
        cy = by + bh // 2
        rad = ((bw > bh ? bw : bh) // 2) + 4
        Citrine.draw_circle(cx, cy, rad, Color.new(255_u8, 236_u8, 120_u8, 150_u8))

        cell_w = @dial_keys.width // 4
        cell_h = @dial_keys.height // 4
        sx = (@sel_idx % 4) * cell_w
        sy = (@sel_idx // 4) * cell_h
        pressed = (@press_t > 0.0_f32 && @press_key == @sel_idx)
        btint = pressed ? Color.new(128_u8, 132_u8, 148_u8, 255_u8) : Color.new(255_u8, 252_u8, 220_u8, 255_u8)
        @dial_keys.draw(
          bx, by, width: bw, height: bh,
          src: Rect.new(sx.to_f32, sy.to_f32, cell_w.to_f32, cell_h.to_f32),
          tint: btint
        )
      end
      nil
    end

    def free! : Nil
      stop_all_dtmf!
      unload_active_call!
      @dial_bg.unload if @dial_bg.handle > 0_u32
      @dial_keys.unload if @dial_keys.handle > 0_u32
      Citrine.unload_sound(@sfx_pickup) if @sfx_pickup > 0_u32
      Citrine.unload_sound(@sfx_hangup) if @sfx_hangup > 0_u32
      i = 0
      while i < 4
        Citrine.unload_sound(@dtmf[i]) if @dtmf[i] > 0_u32
        i += 1
      end
      GC.free(@dtmf.as(Void*))
      GC.free(@call_durs.as(Void*))
      GC.free(@key_rects.as(Void*))
      GC.free(@digits.as(Void*))
    end
  end

  # ---------------------------------------------------------------------------
  # R02: dungeon1 — 29 Blinking Single-Frame Dark Eyes & 72 Un-pickable Weapons
  # ---------------------------------------------------------------------------
  class Dungeon1Logic
    MAX_EYES   = 32
    EYE_STRIDE =  6 # x, y, z, w, h, yaw(999=YLocked)
    MAX_LOGS   =  7 # stacked upper-left DisappearingLabel lines (`%Interact/Items` VBoxContainer)

    @base : RoomBase
    @eyes_tex : Texture
    @eye_count : Int32
    @eye_f : Pointer(Float32)
    @cups : Pointer(UInt32)
    @log_idx : Pointer(Int32)
    @log_timer : Pointer(Float32)
    @log_count : Int32
    @rng : UInt32

    def initialize(@base : RoomBase)
      @base.fps.interact_radius = 0.25_f32
      @eyes_tex = Texture.load(@base.asset_path("eyes.cbt"))
      @eye_count = 0
      @eye_f = Pointer(Float32).malloc(MAX_EYES * EYE_STRIDE)
      @cups = Pointer(UInt32).malloc(8)
      i = 0
      while i < 8
        @cups[i] = Citrine.load_sound(@base.asset_path("cup#{i}.vag"))
        i += 1
      end
      @log_idx = Pointer(Int32).malloc(MAX_LOGS)
      @log_timer = Pointer(Float32).malloc(MAX_LOGS)
      @log_count = 0
      @rng = 0xD16E0123_u32
    end

    def add_eye(x : Float32, y : Float32, z : Float32, w : Float32, h : Float32, yaw : Float32) : Nil
      return if @eye_count >= MAX_EYES
      b = @eye_count * EYE_STRIDE
      @eye_f[b + 0] = x
      @eye_f[b + 1] = y
      @eye_f[b + 2] = z
      @eye_f[b + 3] = w
      @eye_f[b + 4] = h
      @eye_f[b + 5] = yaw
      @eye_count += 1
      nil
    end

    private def next_rand : UInt32
      x = @rng
      x ^= x << 13
      x ^= x >> 17
      x ^= x << 5
      @rng = x
      x
    end

    # Exact 11 verbatim strings from `Z:\soupjam-2026\rooms\dungeon1\dungeon_logger.gd`
    private def failure_message(idx : Int32) : String
      case idx % 11
      when 0 then "It's stuck"
      when 1 then "Too slippery?"
      when 2 then "I don't feel like picking that up right now"
      when 3 then "Too heavy..."
      when 4 then "It's too hard to grab"
      when 5 then "There must be a better one somewhere..."
      when 6 then "You try to grab it.... FAILURE."
      when 7 then "Your hands are too clumsy to wield this"
      when 8 then "You do not have a high enough level to equip this"
      when 9 then "Not feeling it."
      else        "Your hands went straight through"
      end
    end

    # Exact 31-step Godot SpriteFrames blink cycle (`0..5` close, `19x` frame `6` closed in dark, `5..0` open)
    private def eye_frame_for_step(step : Int32) : Int32
      s = step % 31
      if s <= 5
        s
      elsif s <= 24
        6
      else
        30 - s
      end
    end

    private def push_log_line!(msg_i : Int32) : Nil
      if @log_count >= MAX_LOGS
        k = 1
        while k < MAX_LOGS
          @log_idx[k - 1] = @log_idx[k]
          @log_timer[k - 1] = @log_timer[k]
          k += 1
        end
        @log_count = MAX_LOGS - 1
      end
      @log_idx[@log_count] = msg_i
      @log_timer[@log_count] = 4.0_f32 # 3.0s solid + 1.0s fade-out (`disappearing_label.gd`)
      @log_count += 1
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      w = 0
      r_i = 0
      while r_i < @log_count
        rem = @log_timer[r_i] - dt
        if rem > 0.0_f32
          @log_idx[w] = @log_idx[r_i]
          @log_timer[w] = rem
          w += 1
        end
        r_i += 1
      end
      @log_count = w

      if @base.fps.focused_user_id >= 50 && @base.fps.primary_interact_pressed?
        r = next_rand
        snd = @cups[(r & 7_u32).to_i32]
        if snd > 0_u32
          vol = Audio.compute_effective_volume(Audio::Bus::SFX, 1.0_f32)
          Citrine.set_sound_volume(snd, vol)
          Citrine.play_sound(snd)
        end
        push_log_line!(((r >> 3) % 11_u32).to_i32)
      end
      nil
    end

    def draw_3d_extra : Nil
      return if @eyes_tex.handle == 0_u32
      cam = @base.fps.camera
      t = @base.room_time
      i = 0
      while i < @eye_count
        fps_e = 3.5_f32 + ((i * 37) % 71).to_f32 * 0.1_f32
        step_i = (t * fps_e + (i * 11).to_f32).to_i32
        fr = eye_frame_for_step(step_i)
        if fr < 6
          b = i * EYE_STRIDE
          yw = @eye_f[b + 5]
          bmode = yw > 500.0_f32 ? Citrine::Billboard3D::BillboardMode::YLocked : Citrine::Billboard3D::BillboardMode::FixedWall
          Citrine::Billboard3D.draw_frame(
            cam, @eyes_tex,
            Vector3.new(@eye_f[b], @eye_f[b + 1], @eye_f[b + 2]),
            @eye_f[b + 3], @eye_f[b + 4],
            7, 1, fr,
            mode: bmode,
            wall_yaw: yw > 500.0_f32 ? 0.0_f32 : yw,
            alpha_cutout: true,
            nearest_filter: true
          )
        end
        i += 1
      end
      nil
    end

    def draw_2d_extra : Nil
      return if @log_count <= 0
      fnt = @base.room_font
      row = 0
      while row < @log_count
        rem = @log_timer[row]
        a = (rem < 1.0_f32 ? (rem * 255.0_f32) : 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
        msg = failure_message(@log_idx[row])
        yy = 10 + row * 19
        fnt.draw_aligned(msg, 11, yy + 1, 15, Color.new(13_u8, 8_u8, 13_u8, a), align: 0)
        fnt.draw_aligned(msg, 10, yy, 15, Color.new(255_u8, 180_u8, 0_u8, a), align: 0)
        row += 1
      end
      nil
    end

    def free! : Nil
      @eyes_tex.unload if @eyes_tex.handle > 0_u32
      i = 0
      while i < 8
        Citrine.unload_sound(@cups[i]) if @cups[i] > 0_u32
        i += 1
      end
      GC.free(@eye_f.as(Void*))
      GC.free(@cups.as(Void*))
      GC.free(@log_idx.as(Void*))
      GC.free(@log_timer.as(Void*))
    end
  end

  # ---------------------------------------------------------------------------
  # R03: flyaway — 64-Bird Autonomous Flock (`bird.gd` State Machine) & `%Hands`
  # ---------------------------------------------------------------------------
  class FlyawayLogic
    MAX_BIRDS = 64
    # Bird f32 stride (10): x, y, z, tx, tz, timer, anim_t, start_x, start_z, speed_scale
    BIRD_F = 10
    # Bird i32 stride (2): state(0=stand,1=walk,2=peck,3=avoid,4=takeoff,5=fly,6=land,7=grabbing,8=held), flip_h
    BIRD_I = 2

    @base : RoomBase
    @bird_tex : Texture
    @hands_tex : Texture
    @bird_w : Float32
    @bird_h : Float32
    @ground_y : Float32
    @bird_count : Int32
    @bf : Pointer(Float32)
    @bi : Pointer(Int32)
    @grabbing_idx : Int32
    @grabbed_idx : Int32
    @focused_bird : Int32
    @drop_anim_t : Float32
    @rng : UInt32

    def initialize(@base : RoomBase, @bird_w : Float32 = 1.0_f32, @bird_h : Float32 = 1.0_f32)
      @base.auto_hand_icon = false
      @base.footsteps_enabled = false
      @bird_tex = Texture.load(@base.asset_path("bird.cbt"))
      @hands_tex = Texture.load(@base.asset_path("hands.cbt"))
      @ground_y = -12.5_f32 + @bird_h * 0.5_f32
      @bird_count = 0
      @bf = Pointer(Float32).malloc(MAX_BIRDS * BIRD_F)
      @bi = Pointer(Int32).malloc(MAX_BIRDS * BIRD_I)
      @grabbing_idx = -1
      @grabbed_idx = -1
      @focused_bird = -1
      @drop_anim_t = 0.0_f32
      @rng = 0xB12DF10C_u32

      i = 0
      while i < MAX_BIRDS
        rx = (rand_f - 0.5_f32) * 22.0_f32
        rz = (rand_f - 0.5_f32) * 22.0_f32
        spawn_bird!(rx, rz)
        i += 1
      end
    end

    private def rand_f : Float32
      x = @rng
      x ^= x << 13
      x ^= x >> 17
      x ^= x << 5
      @rng = x
      (x & 0xFFFF_u32).to_f32 / 65535.0_f32
    end

    private def spawn_bird!(x : Float32, z : Float32) : Nil
      return if @bird_count >= MAX_BIRDS
      idx = @bird_count
      fb = idx * BIRD_F
      ib = idx * BIRD_I
      init_st = (idx % 3)
      @bf[fb + 0] = x
      @bf[fb + 1] = @ground_y
      @bf[fb + 2] = z
      @bf[fb + 3] = (rand_f - 0.5_f32) * 22.0_f32
      @bf[fb + 4] = (rand_f - 0.5_f32) * 22.0_f32
      @bf[fb + 5] = init_st == 2 ? (5.0_f32 + rand_f * 5.0_f32) : (1.0_f32 + rand_f * 9.0_f32)
      @bf[fb + 6] = rand_f * 4.0_f32
      @bf[fb + 7] = x
      @bf[fb + 8] = z
      @bf[fb + 9] = 0.78_f32 + rand_f * 0.32_f32
      @bi[ib + 0] = init_st
      @bi[ib + 1] = rand_f > 0.5_f32 ? 1 : 0
      @bird_count = idx + 1
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @drop_anim_t -= dt if @drop_anim_t > 0.0_f32

      fps = @base.fps
      ppos = fps.position
      eye = fps.eye_position
      ldir = fps.look_direction
      fwd = fps.flat_forward
      cam_rx = -fwd.z
      cam_rz = fwd.x

      zones_armed = (@base.room_time >= 1.0_f32)
      trusted = (fps.still_time >= 5.0_f32)
      can_stand_grab = (!fps.is_moving && fps.still_time >= 0.20_f32)

      @focused_bird = -1
      if @grabbed_idx < 0 && @grabbing_idx < 0 && can_stand_grab
        best_d = 3.25_f32
        i = 0
        while i < @bird_count
          st = @bi[i * BIRD_I]
          # Only non-scared ground birds (0=STANDING, 1=WALKING, 2=PECKING) are grabbable!
          if st <= 2
            fb = i * BIRD_F
            dx = @bf[fb] - eye.x
            dy = @bf[fb + 1] - eye.y
            dz = @bf[fb + 2] - eye.z
            dist = Math.sqrt(dx * dx + dy * dy + dz * dz).to_f32
            if dist > 0.15_f32 && dist < best_d
              dot = (dx * ldir.x + dy * ldir.y + dz * ldir.z) / dist
              if dot > 0.78_f32
                best_d = dist
                @focused_bird = i
              end
            end
          end
          i += 1
        end
      end

      if fps.primary_interact_pressed?
        if @grabbed_idx >= 0
          gfb = @grabbed_idx * BIRD_F
          gib = @grabbed_idx * BIRD_I
          sx = (ppos.x + fwd.x * 1.1_f32).clamp(-11.2_f32, 11.2_f32)
          sz = (ppos.z + fwd.z * 1.1_f32).clamp(-11.2_f32, 11.2_f32)
          @bf[gfb + 0] = sx
          @bf[gfb + 1] = @ground_y + 0.85_f32
          @bf[gfb + 2] = sz
          @bf[gfb + 7] = sx
          @bf[gfb + 8] = sz
          @bf[gfb + 3] = (rand_f - 0.5_f32) * 21.0_f32
          @bf[gfb + 4] = (rand_f - 0.5_f32) * 21.0_f32
          @bf[gfb + 5] = 0.0_f32
          @bi[gib] = 5
          @grabbed_idx = -1
          @drop_anim_t = 0.30_f32
        elsif @grabbing_idx < 0 && @focused_bird >= 0
          @grabbing_idx = @focused_bird
          gfb = @grabbing_idx * BIRD_F
          @bf[gfb + 5] = 0.0_f32
          @bf[gfb + 6] = 0.0_f32
          @bi[@grabbing_idx * BIRD_I] = 7
        end
      end

      i = 0
      while i < @bird_count
        fb = i * BIRD_F
        ib = i * BIRD_I
        st = @bi[ib]
        spd_sc = @bf[fb + 9]
        @bf[fb + 6] = @bf[fb + 6] + dt * spd_sc
        prev_x = @bf[fb + 0]
        prev_z = @bf[fb + 2]

        if st == 8
          @bf[fb + 0] = ppos.x
          @bf[fb + 1] = @ground_y
          @bf[fb + 2] = ppos.z
        elsif st == 7
          @bf[fb + 5] = @bf[fb + 5] + dt
          @bf[fb + 1] = @ground_y
          if @bf[fb + 5] >= 0.32_f32
            @bi[ib] = 8
            @grabbed_idx = i
            @grabbing_idx = -1
          end
        elsif st == 4
          @bf[fb + 5] = @bf[fb + 5] + dt
          @bf[fb + 1] = @ground_y + (@bf[fb + 5] / 0.38_f32) * 0.45_f32
          if @bf[fb + 5] >= 0.38_f32
            @bf[fb + 7] = @bf[fb + 0]
            @bf[fb + 8] = @bf[fb + 2]
            tx = (rand_f - 0.5_f32) * 22.0_f32
            tz = (rand_f - 0.5_f32) * 22.0_f32
            if (tx - @bf[fb + 0]).abs + (tz - @bf[fb + 2]).abs < 5.0_f32
              tx = -tx
              tz = -tz
            end
            @bf[fb + 3] = tx.clamp(-11.2_f32, 11.2_f32)
            @bf[fb + 4] = tz.clamp(-11.2_f32, 11.2_f32)
            @bf[fb + 5] = 0.0_f32
            @bi[ib] = 5
          end
        elsif st == 5 || st == 6
          sx = @bf[fb + 7]
          sz = @bf[fb + 8]
          tx = @bf[fb + 3]
          tz = @bf[fb + 4]
          tot_dx = tx - sx
          tot_dz = tz - sz
          tot_d = Math.sqrt(tot_dx * tot_dx + tot_dz * tot_dz).to_f32
          rx = tx - @bf[fb + 0]
          rz = tz - @bf[fb + 2]
          rem_d = Math.sqrt(rx * rx + rz * rz).to_f32
          step_d = 4.0_f32 * dt

          if tot_d < 0.15_f32 || rem_d <= step_d
            @bf[fb + 0] = tx
            @bf[fb + 1] = @ground_y
            @bf[fb + 2] = tz
            r = rand_f
            if r < 0.34_f32
              @bi[ib] = 0
              @bf[fb + 5] = 1.0_f32 + rand_f * 9.0_f32
            elsif r < 0.67_f32
              @bi[ib] = 1
              @bf[fb + 3] = (rand_f - 0.5_f32) * 22.0_f32
              @bf[fb + 4] = (rand_f - 0.5_f32) * 22.0_f32
            else
              @bi[ib] = 2
              @bf[fb + 5] = 5.0_f32 + rand_f * 5.0_f32
            end
          else
            nx = @bf[fb + 0] + (rx / rem_d) * step_d
            nz = @bf[fb + 2] + (rz / rem_d) * step_d
            @bf[fb + 0] = nx
            @bf[fb + 2] = nz
            cur_dx = nx - sx
            cur_dz = nz - sz
            prog = (Math.sqrt(cur_dx * cur_dx + cur_dz * cur_dz).to_f32 / tot_d).clamp(0.0_f32, 1.0_f32)
            @bf[fb + 1] = @ground_y + 5.0_f32 * Math.sin(prog * 3.1415927_f32).to_f32
            if st == 5 && prog >= 0.80_f32
              @bi[ib] = 6
              @bf[fb + 6] = 0.0_f32
            end
          end
        else
          @bf[fb + 1] = @ground_y
          dxp = @bf[fb + 0] - ppos.x
          dzp = @bf[fb + 2] - ppos.z
          dp = Math.sqrt(dxp * dxp + dzp * dzp).to_f32

          if zones_armed && !trusted && st == 3 && dp < 3.0_f32
            @bf[fb + 5] = 0.0_f32
            @bf[fb + 6] = 0.0_f32
            @bi[ib] = 4
          elsif zones_armed && !trusted && (fps.is_moving || fps.still_time < 0.25_f32) && st != 3 && dp < 4.0_f32
            @bi[ib] = 3
          end

          st = @bi[ib]
          if st == 3
            if dp > 5.0_f32 || trusted
              @bi[ib] = 0
              @bf[fb + 5] = 1.0_f32 + rand_f * 6.0_f32
            elsif dp > 0.01_f32
              @bf[fb + 0] = (@bf[fb + 0] + (dxp / dp) * 2.0_f32 * dt).clamp(-11.4_f32, 11.4_f32)
              @bf[fb + 2] = (@bf[fb + 2] + (dzp / dp) * 2.0_f32 * dt).clamp(-11.4_f32, 11.4_f32)
            end
          elsif st == 1
            wx = @bf[fb + 3] - @bf[fb + 0]
            wz = @bf[fb + 4] - @bf[fb + 2]
            wd = Math.sqrt(wx * wx + wz * wz).to_f32
            if wd <= 1.0_f32 * dt + 0.02_f32
              @bf[fb + 0] = @bf[fb + 3]
              @bf[fb + 2] = @bf[fb + 4]
              @bi[ib] = 0
              @bf[fb + 5] = 1.0_f32 + rand_f * 9.0_f32
            else
              @bf[fb + 0] = @bf[fb + 0] + (wx / wd) * 1.0_f32 * dt
              @bf[fb + 2] = @bf[fb + 2] + (wz / wd) * 1.0_f32 * dt
            end
          elsif st == 0
            @bf[fb + 5] = @bf[fb + 5] - dt
            if @bf[fb + 5] <= 0.0_f32
              if rand_f < 0.25_f32
                @bi[ib] = 1
                @bf[fb + 3] = (rand_f - 0.5_f32) * 22.0_f32
                @bf[fb + 4] = (rand_f - 0.5_f32) * 22.0_f32
              else
                @bi[ib] = 2
                @bf[fb + 5] = 5.0_f32 + rand_f * 5.0_f32
              end
            end
          elsif st == 2
            @bf[fb + 5] = @bf[fb + 5] - dt
            if @bf[fb + 5] <= 0.0_f32
              if rand_f < 0.5_f32
                @bi[ib] = 1
                @bf[fb + 3] = (rand_f - 0.5_f32) * 22.0_f32
                @bf[fb + 4] = (rand_f - 0.5_f32) * 22.0_f32
              else
                @bi[ib] = 0
                @bf[fb + 5] = 1.0_f32 + rand_f * 9.0_f32
              end
            end
          end
        end

        disp_x = @bf[fb + 0] - prev_x
        disp_z = @bf[fb + 2] - prev_z
        if disp_x * disp_x + disp_z * disp_z > 0.000004_f32
          dot_r = disp_x * cam_rx + disp_z * cam_rz
          if dot_r > 0.0005_f32
            @bi[ib + 1] = 0
          elsif dot_r < -0.0005_f32
            @bi[ib + 1] = 1
          end
        end

        i += 1
      end
      nil
    end

    private def bird_sheet_frame(state : Int32, anim_t : Float32) : Int32
      case state
      when 0    then (anim_t * 7.0_f32).to_i32 % 5
      when 1, 3 then 5 + ((anim_t * 10.0_f32).to_i32 % 5)
      when 2    then 10 + ((anim_t * 4.0_f32).to_i32 % 2)
      when 4    then 12 + (anim_t * 10.5_f32).to_i32.clamp(0, 3)
      when 5    then 16 + ((anim_t * 12.0_f32).to_i32 % 4)
      when 6    then 20 + (anim_t * 14.0_f32).to_i32.clamp(0, 7)
      else           28 + (anim_t * 12.5_f32).to_i32.clamp(0, 3)
      end
    end

    def draw_3d_extra : Nil
      return if @bird_tex.handle == 0_u32
      cam = @base.fps.camera
      i = 0
      while i < @bird_count
        ib = i * BIRD_I
        st = @bi[ib]
        if st != 8
          fb = i * BIRD_F
          fr = bird_sheet_frame(st, @bf[fb + 6])
          Citrine::Billboard3D.draw_frame(
            cam, @bird_tex,
            Vector3.new(@bf[fb], @bf[fb + 1], @bf[fb + 2]),
            @bird_w, @bird_h,
            8, 4, fr,
            mode: Citrine::Billboard3D::BillboardMode::YLocked,
            tint: Color::White,
            flip_h: @bi[ib + 1] != 0,
            alpha_cutout: true
          )
        end
        i += 1
      end
      nil
    end

    def draw_2d_extra : Nil
      return if @hands_tex.handle == 0_u32
      hframe = if @drop_anim_t > 0.01_f32
                 4 + (((0.30_f32 - @drop_anim_t) * 10.0_f32).to_i32.clamp(0, 2))
               elsif @grabbed_idx >= 0
                 3
               elsif @grabbing_idx >= 0
                 2
               elsif @focused_bird >= 0
                 1
               else
                 0
               end
      cw = @hands_tex.width // 4
      ch = @hands_tex.height // 2
      sx = (hframe % 4) * cw
      sy = (hframe // 4) * ch
      # Match Godot `%Hands` (`512x512` on `1152x648` = 79% screen height, bottom-snapped via `snap_to_bottom`)
      @hands_tex.draw(
        136, 92, width: 368, height: 356,
        src: Rect.new(sx.to_f32, sy.to_f32, cw.to_f32, ch.to_f32)
      )
      nil
    end

    def free! : Nil
      @bird_tex.unload if @bird_tex.handle > 0_u32
      @hands_tex.unload if @hands_tex.handle > 0_u32
      GC.free(@bf.as(Void*))
      GC.free(@bi.as(Void*))
    end
  end

  # ---------------------------------------------------------------------------
  # R04: pineapple — Mid-Air Frozen Apples on Pine Tree & 20 m/s Physics Throw
  # ---------------------------------------------------------------------------
  class PineappleLogic
    @base : RoomBase
    @apple_tex : Texture
    @hand_tex : Texture
    @hand_ap_tex : Texture
    @pool : Citrine::Collision3D::RigidSpherePool
    @focused_slot : Int32

    def initialize(@base : RoomBase)
      @base.auto_hand_icon = false
      @apple_tex = Texture.load(@base.asset_path("apple.cbt"))
      @hand_tex = Texture.load(@base.asset_path("hand.cbt"))
      @hand_ap_tex = Texture.load(@base.asset_path("hand_ap.cbt"))
      @pool = Citrine::Collision3D::RigidSpherePool.new(28)
      @pool.gravity = 9.8_f32
      @focused_slot = -1
    end

    def spawn_apple(x : Float32, y : Float32, z : Float32, uid : Int32) : Nil
      @pool.spawn(
        @base.world, Vector3.new(x, y, z), Vector3.zero, 0.18_f32, uid,
        restitution: 0.28_f32, friction: 0.84_f32, frozen: true
      )
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      fps = @base.fps
      @pool.step(@base.world, dt)
      if fps.held_rigid_slot >= 0
        @pool.set_position(fps.held_rigid_slot, fps.hold_anchor_position(1.1_f32))
      end

      @focused_slot = -1
      if fps.held_rigid_slot < 0
        eye = fps.eye_position
        ld = fps.look_direction
        best_d = 2.5_f32
        i = 0
        while i < @pool.capacity
          if @pool.active?(i) && !@pool.held?(i)
            ap = @pool.position(i)
            dx = ap.x - eye.x
            dy = ap.y - eye.y
            dz = ap.z - eye.z
            d = Math.sqrt(dx * dx + dy * dy + dz * dz).to_f32
            if d > 0.1_f32 && d < best_d
              dot = (dx * ld.x + dy * ld.y + dz * ld.z) / d
              if dot > 0.88_f32
                best_d = d
                @focused_slot = i
              end
            end
          end
          i += 1
        end
      end

      @base.ipc[SoloOasisIPC::IPC_HAND_ALPHA] = (@focused_slot >= 0 && fps.held_rigid_slot < 0) ? 235 : 0

      if fps.primary_interact_pressed?
        if fps.held_rigid_slot >= 0
          ld = fps.look_direction
          @pool.throw_held(
            @base.world,
            fps.held_rigid_slot,
            fps.hold_anchor_position(0.85_f32),
            Vector3.new(ld.x * 20.0_f32, ld.y * 20.0_f32 + 0.6_f32, ld.z * 20.0_f32),
            false
          )
          fps.held_rigid_slot = -1
        elsif @focused_slot >= 0
          @pool.hold(@base.world, @focused_slot)
          fps.held_rigid_slot = @focused_slot
        end
      end
      nil
    end

    def draw_3d_extra : Nil
      return if @apple_tex.handle == 0_u32
      cam = @base.fps.camera
      i = 0
      while i < @pool.capacity
        if @pool.active?(i) && !@pool.held?(i)
          Citrine::Billboard3D.draw(
            cam, @apple_tex, @pool.position(i), 0.30_f32, 0.30_f32,
            mode: Citrine::Billboard3D::BillboardMode::YLocked
          )
        end
        i += 1
      end
      nil
    end

    def draw_2d_extra : Nil
      if @hand_tex.handle > 0_u32
        @hand_tex.draw(399, 240, width: 140, height: 208)
      end
      if @base.fps.held_rigid_slot >= 0 && @hand_ap_tex.handle > 0_u32
        @hand_ap_tex.draw(418, 252, width: 86, height: 86)
      end
      nil
    end

    def free! : Nil
      @apple_tex.unload if @apple_tex.handle > 0_u32
      @hand_tex.unload if @hand_tex.handle > 0_u32
      @hand_ap_tex.unload if @hand_ap_tex.handle > 0_u32
      @pool.free!
    end
  end

  # ---------------------------------------------------------------------------
  # R05: sad_cactus — Curve3D Tumbleweed + 10 HP Cactus Knockback, Transparent Red Fade & Respawn
  # ---------------------------------------------------------------------------
  class SadCactusLogic
    @base : RoomBase
    @seq : SequencePlayer
    @weed_track : Int32
    @weed_tex : Texture
    @hands_tex : Texture
    @reinc_tex : Texture
    @hurts : Pointer(UInt32)
    @death_sfx : UInt32
    @spawn_pos : Vector3
    @spawn_yaw : Float32
    @hp : Int32
    @hurt_cooldown : Float32
    @red_alpha : Float32
    @red_attack : Bool
    @dead : Bool

    def initialize(@base : RoomBase, @spawn_pos : Vector3, @spawn_yaw : Float32)
      @seq = SequencePlayer.load(@base.asset_path("curve.cseq"))
      @weed_track = @seq.find_track("weed:pos")
      @weed_tex = Texture.load(@base.asset_path("weed.cbt"))
      @hands_tex = Texture.load(@base.asset_path("hands.cbt"))
      @reinc_tex = Texture.load(@base.asset_path("reinc.cbt"))
      @hurts = Pointer(UInt32).malloc(3)
      @hurts[0] = Citrine.load_sound(@base.asset_path("hurt0.vag"))
      @hurts[1] = Citrine.load_sound(@base.asset_path("hurt1.vag"))
      @hurts[2] = Citrine.load_sound(@base.asset_path("hurt2.vag"))
      @death_sfx = Citrine.load_sound(@base.asset_path("death0.vag"))
      @hp = 10
      @hurt_cooldown = 0.0_f32
      @red_alpha = 0.0_f32
      @red_attack = false
      @dead = false
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @hurt_cooldown -= dt if @hurt_cooldown > 0.0_f32

      if @red_attack
        @red_alpha += dt * 8.5_f32
        if @red_alpha >= 0.82_f32
          @red_alpha = 0.82_f32
          @red_attack = false
        end
      elsif @dead
        @red_alpha = (@red_alpha + dt * 3.0_f32).clamp(0.0_f32, 0.78_f32) if @red_alpha < 0.78_f32
      elsif @red_alpha > 0.0_f32
        @red_alpha -= dt * 1.65_f32
        @red_alpha = 0.0_f32 if @red_alpha < 0.0_f32
      end

      if @dead
        fps = @base.fps
        if fps.roll_deg < 90.0_f32
          fps.roll_deg = (fps.roll_deg + dt * 180.0_f32).clamp(0.0_f32, 90.0_f32)
          fps.sync_camera!
        end
        if fps.primary_interact_pressed?
          @dead = false
          @hp = 10
          @red_alpha = 0.0_f32
          @red_attack = false
          fps.locked = false
          fps.roll_deg = 0.0_f32
          fps.spawn_at(@spawn_pos, @spawn_yaw, 0.0_f32)
          @base.ipc[SoloOasisIPC::IPC_HIDE_TITLECARD] = 0
        end
        return
      end

      if @base.room_time >= 0.25_f32 && @hurt_cooldown <= 0.0_f32 && @base.world.trigger_active?(10)
        @hp -= 1
        @hurt_cooldown = 0.45_f32
        @red_attack = true
        @base.fps.apply_knockback(Vector3.new(0.0_f32, @base.fps.position.y, 0.0_f32), 6.5_f32, 4.8_f32)

        if @hp <= 0
          @dead = true
          @base.fps.locked = true
          @base.ipc[SoloOasisIPC::IPC_HIDE_TITLECARD] = 1
          if @death_sfx > 0_u32
            Citrine.set_sound_volume(@death_sfx, Audio.compute_effective_volume(Audio::Bus::SFX, 1.0_f32))
            Citrine.play_sound(@death_sfx)
          end
        else
          h = @hurts[@hp % 3]
          if h > 0_u32
            Citrine.set_sound_volume(h, Audio.compute_effective_volume(Audio::Bus::SFX, 1.0_f32))
            Citrine.play_sound(h)
          end
        end
      end
      nil
    end

    def draw_3d_extra : Nil
      if @seq.loaded && @weed_track >= 0 && @weed_tex.handle > 0_u32
        t = @base.room_time
        wpos = @seq.sample_vec3(@weed_track, t)
        prog = (t / 20.0_f32)
        prog -= prog.to_i32.to_f32
        bounce = Math.sin(prog * 31.4159_f32).abs.to_f32 * 0.22_f32
        zrot = prog * -18.8495_f32
        Citrine::Billboard3D.draw(
          @base.fps.camera, @weed_tex,
          Vector3.new(wpos.x, wpos.y + bounce, wpos.z),
          1.1_f32, 1.1_f32,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          z_rotation: zrot
        )
      end
      nil
    end

    def draw_2d_extra : Nil
      if !@dead && @hands_tex.handle > 0_u32
        @hands_tex.draw(160, 268, width: 320, height: 180)
      end
      if @red_alpha > 0.01_f32
        ra = (@red_alpha * 255.0_f32).clamp(0.0_f32, 220.0_f32).to_u8
        Citrine.draw_rectangle(0, 0, 640, 448, Color.new(255_u8, 0_u8, 0_u8, ra))
      end
      if @dead
        fnt = @base.room_font
        fnt.draw_aligned("YOU HAVE DIED", 322, 110, 24, Color.new(0_u8, 0_u8, 0_u8, 220_u8), align: 1)
        fnt.draw_aligned("YOU HAVE DIED", 320, 108, 24, Color::White, align: 1)
        fnt.draw_aligned("Your Score: 8,664,298", 321, 154, 17, Color.new(0_u8, 0_u8, 0_u8, 220_u8), align: 1)
        fnt.draw_aligned("Your Score: 8,664,298", 320, 153, 17, Color.new(255_u8, 232_u8, 128_u8, 255_u8), align: 1)
        if @reinc_tex.handle > 0_u32
          @reinc_tex.draw(224, 214, width: 192, height: 72)
        end
        fnt.draw_aligned("PRESS X TO REINCARNATE", 321, 309, 14, Color.new(0_u8, 0_u8, 0_u8, 210_u8), align: 1)
        fnt.draw_aligned("PRESS X TO REINCARNATE", 320, 308, 14, Color::White, align: 1)
      end
      nil
    end

    def free! : Nil
      @seq.free!
      @weed_tex.unload if @weed_tex.handle > 0_u32
      @hands_tex.unload if @hands_tex.handle > 0_u32
      @reinc_tex.unload if @reinc_tex.handle > 0_u32
      i = 0
      while i < 3
        Citrine.unload_sound(@hurts[i]) if @hurts[i] > 0_u32
        i += 1
      end
      Citrine.unload_sound(@death_sfx) if @death_sfx > 0_u32
      GC.free(@hurts.as(Void*))
    end
  end

  # ---------------------------------------------------------------------------
  # R06: topple — Twisting 3D Chessboard, 13 Orbit-Spinning Pawns & Verbatim Line-by-Line Poem
  # ---------------------------------------------------------------------------
  class ToppleLogic
    MAX_PAWNS = 16
    PAWN_F    =  4 # base_x, base_y, base_z, hover_t(0=black .. 1=white+1m)

    @base : RoomBase
    @pawn_mdl : Model
    @board_mdl : Model
    @clouds_tex : Texture
    @chimes : Pointer(UInt32)
    @pawn_count : Int32
    @pf : Pointer(Float32)
    @seen : Pointer(Int32)
    @seen_total : Int32
    @revealed_lines : Int32
    @orbit_rad : Float32
    @spin_timer : Float32
    @spin_start_rad : Float32
    @spin_delta_rad : Float32
    @cloud_u : Float32
    @rng : UInt32

    def initialize(@base : RoomBase)
      @base.auto_hand_icon = false
      @pawn_mdl = Citrine.load_model(@base.asset_path("pawn.cbm"))
      @board_mdl = Citrine.load_model(@base.asset_path("board.cbm"))
      @clouds_tex = Texture.load(@base.asset_path("clouds.cbt"))
      @chimes = Pointer(UInt32).malloc(3)
      @chimes[0] = Citrine.load_sound(@base.asset_path("look0.vag"))
      @chimes[1] = Citrine.load_sound(@base.asset_path("look1.vag"))
      @chimes[2] = Citrine.load_sound(@base.asset_path("look2.vag"))

      @pawn_count = 0
      @pf = Pointer(Float32).malloc(MAX_PAWNS * PAWN_F)
      @seen = Pointer(Int32).malloc(MAX_PAWNS)
      @seen_total = 0
      @revealed_lines = 0
      @orbit_rad = 0.0_f32
      @spin_timer = -1.0_f32
      @spin_start_rad = 0.0_f32
      @spin_delta_rad = 0.0_f32
      @cloud_u = 0.0_f32
      @rng = 0x70991E55_u32
    end

    def add_pawn(x : Float32, y : Float32, z : Float32) : Nil
      return if @pawn_count >= MAX_PAWNS
      b = @pawn_count * PAWN_F
      @pf[b + 0] = x
      @pf[b + 1] = y
      @pf[b + 2] = z
      @pf[b + 3] = 0.0_f32
      @seen[@pawn_count] = 0
      @pawn_count += 1
      nil
    end

    private def next_rand_f : Float32
      x = @rng
      x ^= x << 13
      x ^= x >> 17
      x ^= x << 5
      @rng = x
      (x & 0xFFFF_u32).to_f32 / 65535.0_f32
    end

    # Verbatim 5 lines from `Z:\soupjam-2026\rooms\topple\floating_pawns.gd:51-61`
    private def topple_line(idx : Int32) : String
      case idx
      when 0 then "What does it mean,"
      when 1 then "to stand at the center of everything,"
      when 2 then "to see what it had done for you."
      when 3 then "I think it means you learned to see,"
      else        "you learned to see the topple."
      end
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32

      spinning = (@spin_timer >= 0.0_f32)
      if spinning
        @spin_timer += dt
        u = (@spin_timer / 4.0_f32).clamp(0.0_f32, 1.0_f32)
        eased = u < 0.5_f32 ? (4.0_f32 * u * u * u) : (1.0_f32 - ((-2.0_f32 * u + 2.0_f32) ** 3) * 0.5_f32)
        @orbit_rad = @spin_start_rad + @spin_delta_rad * eased
        @cloud_u += dt * 0.16_f32
        if @spin_timer >= 4.0_f32
          @orbit_rad = @spin_start_rad + @spin_delta_rad
          @spin_timer = -1.0_f32
          spinning = false
        end
      else
        @cloud_u += dt * 0.03_f32
      end

      cos_o = Math.cos(@orbit_rad).to_f32
      sin_o = Math.sin(@orbit_rad).to_f32
      eye = @base.fps.eye_position
      ld = @base.fps.look_direction

      if !spinning && @pawn_count > 0
        best_i = -1
        best_t = 1000.0_f32
        i = 0
        while i < @pawn_count
          b = i * PAWN_F
          bx = @pf[b + 0]
          by = @pf[b + 1]
          bz = @pf[b + 2]
          ox = bx * cos_o + bz * sin_o
          oz = -bx * sin_o + bz * cos_o
          cy = by + 1.75_f32 + @pf[b + 3] * 1.0_f32

          dx = ox - eye.x
          dy = cy - eye.y
          dz = oz - eye.z
          proj = dx * ld.x + dy * ld.y + dz * ld.z
          if proj > 1.0_f32 && proj < best_t
            perp_sq = (dx * dx + dy * dy + dz * dz) - proj * proj
            if perp_sq <= 7.8_f32
              best_t = proj
              best_i = i
            end
          end
          i += 1
        end

        if best_i >= 0
          if @seen[best_i] == 0
            @seen[best_i] = 1
            @seen_total += 1
            h = @chimes[@seen_total % 3]
            if h > 0_u32
              Citrine.set_sound_volume(h, Audio.compute_effective_volume(Audio::Bus::SFX, 0.85_f32))
              Citrine.play_sound(h)
            end
          elsif @seen_total >= @pawn_count
            # Once all 13 pawns are white, looking at a pawn spins them around the board, resets to black, and reveals 1 line!
            @revealed_lines = (@revealed_lines + 1).clamp(0, 5)
            @seen_total = 0
            ri = 0
            while ri < @pawn_count
              @seen[ri] = 0
              ri += 1
            end
            @spin_start_rad = @orbit_rad
            @spin_delta_rad = (1.5707964_f32 + next_rand_f * 1.5707964_f32)
            @spin_timer = 0.0_f32
          end
        end
      end

      i = 0
      while i < @pawn_count
        b = i * PAWN_F
        target_h = @seen[i] != 0 ? 1.0_f32 : 0.0_f32
        cur_h = @pf[b + 3]
        if cur_h < target_h
          cur_h = (cur_h + dt * 0.75_f32).clamp(0.0_f32, 1.0_f32)
        elsif cur_h > target_h
          cur_h = (cur_h - dt * 0.90_f32).clamp(0.0_f32, 1.0_f32)
        end
        @pf[b + 3] = cur_h
        i += 1
      end
      nil
    end

    private def sample_boardhover(t_sec : Float32) : Tuple(Float32, Float32, Float32, Float32)
      cyc = t_sec / 8.0_f32
      tb = (cyc - cyc.to_i32.to_f32) * 8.0_f32

      by = if tb < 2.8_f32
             u = tb / 2.8_f32
             3.805_f32 * (u * u * (3.0_f32 - 2.0_f32 * u))
           elsif tb < 4.0_f32
             u = (tb - 2.8_f32) / 1.2_f32
             3.805_f32 * (1.0_f32 - u * u * (3.0_f32 - 2.0_f32 * u))
           elsif tb < 6.4333_f32
             u = (tb - 4.0_f32) / 2.4333_f32
             3.805_f32 * (u * u * (3.0_f32 - 2.0_f32 * u))
           else
             u = (tb - 6.4333_f32) / 1.5667_f32
             3.805_f32 * (1.0_f32 - u * u * (3.0_f32 - 2.0_f32 * u))
           end

      ry_deg = tb * 45.0_f32
      rx_deg, rz_deg = if tb < 2.03_f32
                         u = tb / 2.03_f32
                         s = u * u * (3.0_f32 - 2.0_f32 * u)
                         {45.0_f32 + (-55.1_f32 - 45.0_f32) * s, -11.5_f32 * (1.0_f32 - s)}
                       elsif tb < 3.3_f32
                         u = (tb - 2.03_f32) / 1.27_f32
                         s = u * u * (3.0_f32 - 2.0_f32 * u)
                         {-55.1_f32 + (-18.5_f32 - (-55.1_f32)) * s, 0.0_f32}
                       elsif tb < 4.0_f32
                         u = (tb - 3.3_f32) / 0.7_f32
                         s = u * u * (3.0_f32 - 2.0_f32 * u)
                         {-18.5_f32 * (1.0_f32 - s), 0.0_f32}
                       elsif tb < 6.0_f32
                         u = (tb - 4.0_f32) / 2.0_f32
                         s = u * u * (3.0_f32 - 2.0_f32 * u)
                         {-55.1_f32 * s, 0.0_f32}
                       else
                         u = (tb - 6.0_f32) / 2.0_f32
                         s = u * u * (3.0_f32 - 2.0_f32 * u)
                         {-55.1_f32 + (45.0_f32 - (-55.1_f32)) * s, -11.5_f32 * s}
                       end
      {rx_deg, ry_deg, rz_deg, by}
    end

    def draw_3d_extra : Nil
      if @clouds_tex.handle > 0_u32
        p = @base.fps.position
        u_off = @cloud_u
        sky_y = p.y + 16.0_f32
        ext = 135.0_f32
        GL.push_matrix
        GL.load_identity
        GL.cull_face(GL::CULL_NONE)
        GL.bind_texture(@clouds_tex)
        GL.tex_wrap(false)
        GL.blend_mode(GL::BLEND_ALPHA)
        GL.depth_mask(false)
        GL.begin(GL::TRIANGLE_FAN)
        GL.color(118_u8, 110_u8, 136_u8, 96_u8)
        GL.tex_coord(u_off + 3.0_f32, u_off + 3.0_f32); GL.vertex(p.x, sky_y, p.z)
        GL.color(118_u8, 110_u8, 136_u8, 0_u8)
        GL.tex_coord(u_off, u_off); GL.vertex(p.x - ext, sky_y, p.z - ext)
        GL.tex_coord(u_off + 6.0_f32, u_off); GL.vertex(p.x + ext, sky_y, p.z - ext)
        GL.tex_coord(u_off + 6.0_f32, u_off + 6.0_f32); GL.vertex(p.x + ext, sky_y, p.z + ext)
        GL.tex_coord(u_off, u_off + 6.0_f32); GL.vertex(p.x - ext, sky_y, p.z + ext)
        GL.tex_coord(u_off, u_off); GL.vertex(p.x - ext, sky_y, p.z - ext)
        GL.end
        GL.depth_mask(true)
        GL.blend_mode(GL::BLEND_NONE)
        GL.unbind_texture
        GL.pop_matrix
      end

      if @board_mdl.handle > 0_u32
        rx_deg, ry_deg, rz_deg, by_local = sample_boardhover(@base.room_time)
        GL.matrix do
          GL.translate(0.0_f32, -7.90137_f32 + by_local * 0.25_f32, 0.0_f32)
          GL.rotate(ry_deg, 0.0_f32, 1.0_f32, 0.0_f32)
          GL.rotate(rx_deg, 1.0_f32, 0.0_f32, 0.0_f32)
          GL.rotate(rz_deg, 0.0_f32, 0.0_f32, 1.0_f32)
          Citrine.draw_model(@board_mdl, Vector3.zero, 1.0_f32, Color::White)
        end
      end

      if @pawn_mdl.handle > 0_u32
        cos_o = Math.cos(@orbit_rad).to_f32
        sin_o = Math.sin(@orbit_rad).to_f32
        up_axis = Vector3.up
        unit_scale = Vector3.new(1.0_f32, 1.0_f32, 1.0_f32)
        t = @base.room_time
        i = 0
        while i < @pawn_count
          b = i * PAWN_F
          bx = @pf[b + 0]
          by = @pf[b + 1]
          bz = @pf[b + 2]
          ht = @pf[b + 3]
          ox = bx * cos_o + bz * sin_o
          oz = -bx * sin_o + bz * cos_o
          idle_bob = Math.sin(t * 1.5707964_f32 + i.to_f32 * 0.7_f32).to_f32 * 0.24_f32
          eased_h = ht * ht * (3.0_f32 - 2.0_f32 * ht)
          lum = (eased_h * 255.0_f32).round.clamp(0.0_f32, 255.0_f32).to_u8
          tint = Color.new(lum, lum, lum, 255_u8)
          face_rad = Math.atan2(-ox, -oz).to_f32
          Citrine.draw_model_ex(
            @pawn_mdl,
            Vector3.new(ox, by + idle_bob + eased_h * 1.0_f32, oz),
            up_axis, face_rad, unit_scale, tint
          )
          i += 1
        end
      end
      nil
    end

    def draw_2d_extra : Nil
      if @revealed_lines > 0
        fnt = @base.room_font
        t = @base.room_time
        li = 0
        while li < @revealed_lines
          line = topple_line(li)
          cy = 158 + li * 28
          wobble_deg = Math.sin(t * 1.6_f32 + li.to_f32 * 0.85_f32).to_f32 * 2.5_f32
          fnt.draw_rotated(line, 321, cy + 1, wobble_deg, 17, Color.new(0_u8, 0_u8, 0_u8, 225_u8))
          fnt.draw_rotated(line, 320, cy, wobble_deg, 17, Color.new(255_u8, 179_u8, 0_u8, 248_u8))
          li += 1
        end
      end
      nil
    end

    def free! : Nil
      Citrine.unload_model(@pawn_mdl) if @pawn_mdl.handle > 0_u32
      Citrine.unload_model(@board_mdl) if @board_mdl.handle > 0_u32
      @clouds_tex.unload if @clouds_tex.handle > 0_u32
      i = 0
      while i < 3
        Citrine.unload_sound(@chimes[i]) if @chimes[i] > 0_u32
        i += 1
      end
      GC.free(@chimes.as(Void*))
      GC.free(@pf.as(Void*))
      GC.free(@seen.as(Void*))
    end
  end

  # ---------------------------------------------------------------------------
  # R07: space_room — Animated Sun, 4 Nested Orbital Planets & Falling Star Particles
  # ---------------------------------------------------------------------------
  class SpaceRoomLogic
    @base : RoomBase
    @sun_tex : Texture
    @lava_tex : Texture
    @terra_tex : Texture
    @gas_tex : Texture
    @ice_tex : Texture
    @star_tex : Texture
    @stars : Citrine::Particles3D::ParticleEmitter3D

    def initialize(@base : RoomBase)
      @sun_tex = Texture.load(@base.asset_path("sun.cbt"))
      @lava_tex = Texture.load(@base.asset_path("lava.cbt"))
      @terra_tex = Texture.load(@base.asset_path("terra.cbt"))
      @gas_tex = Texture.load(@base.asset_path("gas.cbt"))
      @ice_tex = Texture.load(@base.asset_path("ice.cbt"))
      @star_tex = Texture.load(@base.asset_path("star.cbt"))

      @stars = Citrine::Particles3D::ParticleEmitter3D.new(
        capacity: 140,
        origin: Vector3.new(0.0_f32, 7.88_f32, 0.0_f32),
        shape: Citrine::Particles3D::EmissionShape::Box,
        box_extents: Vector3.new(12.5_f32, 1.0_f32, 12.5_f32),
        velocity_base: Vector3.new(0.0_f32, -0.25_f32, 0.0_f32),
        velocity_spread: Vector3.new(0.10_f32, 0.08_f32, 0.10_f32),
        gravity: Vector3.new(0.0_f32, -0.5_f32, 0.0_f32),
        spawn_rate: 15.0_f32,
        lifetime_min: 8.5_f32,
        lifetime_max: 10.5_f32,
        size_start: 0.30_f32,
        size_end: 0.24_f32,
        color_start: Color::White,
        color_end: Color.new(255_u8, 255_u8, 255_u8, 48_u8),
        texture: @star_tex,
        additive: false,
        alpha_cutout: true,
        nearest_filter: true
      )
      @stars.prewarm(9.5_f32, 0.25_f32)
    end

    def step(dt : Float32) : Nil
      @stars.step(dt) if dt > 0.0_f32
      nil
    end

    def draw_3d_extra : Nil
      cam = @base.fps.camera
      t = @base.room_time
      cy = -9.2_f32

      if @sun_tex.handle > 0_u32
        sframe = (t * 3.0_f32).to_i32 % 20
        Citrine::Billboard3D.draw_frame(
          cam, @sun_tex, Vector3.new(0.0_f32, cy, 0.0_f32),
          3.4_f32, 3.4_f32, 5, 4, sframe,
          mode: Citrine::Billboard3D::BillboardMode::FullView
        )
      end

      a1 = t * (6.2831853_f32 / 10.0_f32)
      a2 = t * (6.2831853_f32 / 20.0_f32) + 1.2_f32
      a3 = t * (6.2831853_f32 / 40.0_f32) + 2.7_f32
      a4 = t * (6.2831853_f32 / 60.0_f32) + 4.4_f32

      x1 = Math.cos(a1).to_f32 * 3.2_f32; y1 = cy + 0.2_f32; z1 = Math.sin(a1).to_f32 * 3.2_f32
      x2 = Math.cos(a2).to_f32 * 5.2_f32; y2 = cy - 0.1_f32; z2 = Math.sin(a2).to_f32 * 5.2_f32
      x3 = Math.cos(a3).to_f32 * 7.6_f32; y3 = cy + 0.35_f32; z3 = Math.sin(a3).to_f32 * 7.6_f32
      x4 = Math.cos(a4).to_f32 * 10.0_f32; y4 = cy - 0.25_f32; z4 = Math.sin(a4).to_f32 * 10.0_f32

      GL.push_matrix
      GL.load_identity
      GL.unbind_texture
      GL.blend_mode(GL::BLEND_ALPHA)
      GL.begin(GL::LINES)
      GL.color(235_u8, 240_u8, 255_u8, 175_u8); GL.vertex(x1, y1 + 0.45_f32, z1); GL.color(235_u8, 240_u8, 255_u8, 12_u8); GL.vertex(x1, y1 + 14.0_f32, z1)
      GL.color(235_u8, 240_u8, 255_u8, 175_u8); GL.vertex(x2, y2 + 0.60_f32, z2); GL.color(235_u8, 240_u8, 255_u8, 12_u8); GL.vertex(x2, y2 + 14.0_f32, z2)
      GL.color(235_u8, 240_u8, 255_u8, 175_u8); GL.vertex(x3, y3 + 0.95_f32, z3); GL.color(235_u8, 240_u8, 255_u8, 12_u8); GL.vertex(x3, y3 + 14.0_f32, z3)
      GL.color(235_u8, 240_u8, 255_u8, 175_u8); GL.vertex(x4, y4 + 0.65_f32, z4); GL.color(235_u8, 240_u8, 255_u8, 12_u8); GL.vertex(x4, y4 + 14.0_f32, z4)
      GL.end
      GL.blend_mode(GL::BLEND_NONE)
      GL.pop_matrix

      if @lava_tex.handle > 0_u32
        Citrine::Billboard3D.draw(cam, @lava_tex, Vector3.new(x1, y1, z1), 0.95_f32, 0.95_f32, mode: Citrine::Billboard3D::BillboardMode::FullView)
      end
      if @terra_tex.handle > 0_u32
        Citrine::Billboard3D.draw(cam, @terra_tex, Vector3.new(x2, y2, z2), 1.25_f32, 1.25_f32, mode: Citrine::Billboard3D::BillboardMode::FullView)
      end
      if @gas_tex.handle > 0_u32
        Citrine::Billboard3D.draw(cam, @gas_tex, Vector3.new(x3, y3, z3), 1.95_f32, 1.95_f32, mode: Citrine::Billboard3D::BillboardMode::FullView)
      end
      if @ice_tex.handle > 0_u32
        Citrine::Billboard3D.draw(cam, @ice_tex, Vector3.new(x4, y4, z4), 1.35_f32, 1.35_f32, mode: Citrine::Billboard3D::BillboardMode::FullView)
      end

      @stars.draw(cam)
      nil
    end

    def free! : Nil
      @sun_tex.unload if @sun_tex.handle > 0_u32
      @lava_tex.unload if @lava_tex.handle > 0_u32
      @terra_tex.unload if @terra_tex.handle > 0_u32
      @gas_tex.unload if @gas_tex.handle > 0_u32
      @ice_tex.unload if @ice_tex.handle > 0_u32
      @star_tex.unload if @star_tex.handle > 0_u32
      @stars.free!
    end
  end

  # ---------------------------------------------------------------------------
  # R08: dungeon2 — 85 Clickable Treasures & Rainbow Wave `$2,874,527` Counter
  # ---------------------------------------------------------------------------
  class Dungeon2Logic
    MAX_ITEMS = 96
    ITEM_F    =  5 # x, y, z, w, h
    ITEM_I    =  4 # uid, tex_slot(-1=chest mesh), value, collected(0/1)

    @base : RoomBase
    @coins : Pointer(UInt32)
    @item_count : Int32
    @if32 : Pointer(Float32)
    @ii32 : Pointer(Int32)
    @money : Int32

    def initialize(@base : RoomBase)
      @base.fps.interact_radius = 0.25_f32
      @coins = Pointer(UInt32).malloc(8)
      i = 0
      while i < 8
        @coins[i] = Citrine.load_sound(@base.asset_path("coin#{i}.vag"))
        i += 1
      end
      @item_count = 0
      @if32 = Pointer(Float32).malloc(MAX_ITEMS * ITEM_F)
      @ii32 = Pointer(Int32).malloc(MAX_ITEMS * ITEM_I)
      @money = 0
    end

    def add_item(uid : Int32, tex_rel : String, x : Float32, y : Float32, z : Float32, w : Float32, h : Float32, value : Int32) : Nil
      return if @item_count >= MAX_ITEMS
      tslot = tex_rel != "" ? @base.load_cached_tex_slot(tex_rel) : -1
      fb = @item_count * ITEM_F
      ib = @item_count * ITEM_I
      @if32[fb + 0] = x
      @if32[fb + 1] = y
      @if32[fb + 2] = z
      @if32[fb + 3] = w
      @if32[fb + 4] = h
      @ii32[ib + 0] = uid
      @ii32[ib + 1] = tslot
      @ii32[ib + 2] = value
      @ii32[ib + 3] = 0
      @item_count += 1
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      f_uid = @base.fps.focused_user_id
      if f_uid >= 50 && @base.fps.primary_interact_pressed?
        i = 0
        while i < @item_count
          ib = i * ITEM_I
          if @ii32[ib] == f_uid && @ii32[ib + 3] == 0
            @ii32[ib + 3] = 1
            @money += @ii32[ib + 2]
            cidx = @base.fps.focused_collider_index
            if cidx >= 0
              @base.world.set_collider_enabled(cidx, false)
            end
            snd = @coins[i & 7]
            if snd > 0_u32
              Citrine.set_sound_volume(snd, Audio.compute_effective_volume(Audio::Bus::SFX, 1.0_f32))
              Citrine.play_sound(snd)
            end
            break
          end
          i += 1
        end
      end
      nil
    end

    def draw_3d_extra : Nil
      cam = @base.fps.camera
      t = @base.room_time
      i = 0
      while i < @item_count
        ib = i * ITEM_I
        if @ii32[ib + 3] == 0 && @ii32[ib + 1] >= 0
          fb = i * ITEM_F
          tex = @base.cached_texture(@ii32[ib + 1])
          bob = (Math.sin(t * 2.8_f32 + i.to_f32 * 0.45_f32).to_f32 + 1.0_f32) * 0.07_f32
          Citrine::Billboard3D.draw(
            cam, tex,
            Vector3.new(@if32[fb], @if32[fb + 1] + bob, @if32[fb + 2]),
            @if32[fb + 3], @if32[fb + 4],
            mode: Citrine::Billboard3D::BillboardMode::YLocked
          )
        end
        i += 1
      end
      nil
    end

    private def format_dollars(v : Int32) : String
      if v >= 1_000_000
        m = v // 1_000_000
        rem = v % 1_000_000
        k = rem // 1_000
        u = rem % 1_000
        ks = k < 10 ? "00#{k}" : (k < 100 ? "0#{k}" : "#{k}")
        us = u < 10 ? "00#{u}" : (u < 100 ? "0#{u}" : "#{u}")
        "$#{m},#{ks},#{us}"
      elsif v >= 1_000
        k = v // 1_000
        u = v % 1_000
        us = u < 10 ? "00#{u}" : (u < 100 ? "0#{u}" : "#{u}")
        "$#{k},#{us}"
      else
        "$#{v}"
      end
    end

    def draw_2d_extra : Nil
      s = format_dollars(@money)
      fnt = @base.room_font
      if @money >= 2_874_527
        fnt.draw_rainbow(s, 320, 22, 20, @base.room_time, 255_u8, align: 1)
      else
        fnt.draw_aligned(s, 321, 23, 20, Color::Black, align: 1)
        fnt.draw_aligned(s, 320, 22, 20, Color.new(250_u8, 214_u8, 86_u8, 255_u8), align: 1)
      end
      nil
    end

    def free! : Nil
      i = 0
      while i < 8
        Citrine.unload_sound(@coins[i]) if @coins[i] > 0_u32
        i += 1
      end
      GC.free(@coins.as(Void*))
      GC.free(@if32.as(Void*))
      GC.free(@ii32.as(Void*))
    end
  end
end
