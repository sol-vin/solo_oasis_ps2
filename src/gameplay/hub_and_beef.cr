# Custom PS2 Gameplay Controllers for Hub (`R00`) & Beef Track (`R01..R08`)
# 100% GC-managed idiomatic Crystal using classes, structs, Array(T), SpriteSheet, and SoundGroup.

require "citrine"
require "citrine/system"
require "citrine/ui"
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

    private def sync_mushroom_visibility! : Nil
      unlocked = @base.state.mushroom_unlocked?
      @base.set_sprite_visible(3, unlocked)
      @base.set_zone_enabled(14, unlocked)
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      sync_mushroom_visibility!

      if @base.room_time >= 0.45_f32
        @armed = true
      end
      return unless @armed

      w = @base.world
      st = @base.state
      return if st.next_room >= 0

      if w.trigger_active?(101)
        @base.request_transition(1) # R01: unknown_caller
      elsif w.trigger_active?(102)
        @base.request_transition(10) # R10: a_sunday_drive
      elsif w.trigger_active?(103)
        @base.request_transition(23) # R23: workplace-2025-gh
      elsif st.mushroom_unlocked? && w.trigger_active?(104)
        @base.request_transition(30) # R30: the_press_conference
      end
      nil
    end

    private def draw_ring_2d(cx : Float32, cy : Float32, r_in : Float32, r_out : Float32, col : Color) : Nil
      segs = 24
      step_rad = 6.2831853_f32 / segs.to_f32
      prev_c = 1.0_f32
      prev_s = 0.0_f32
      i = 1
      while i <= segs
        ang = i == segs ? 0.0_f32 : (i.to_f32 * step_rad)
        cur_c = Math.cos(ang).to_f32
        cur_s = Math.sin(ang).to_f32
        Citrine.draw_quad(
          cx + prev_c * r_in, cy + prev_s * r_in,
          cx + prev_c * r_out, cy + prev_s * r_out,
          cx + cur_c * r_out, cy + cur_s * r_out,
          cx + cur_c * r_in, cy + cur_s * r_in,
          col
        )
        prev_c = cur_c
        prev_s = cur_s
        i += 1
      end
      nil
    end

    private def draw_track_circle(cx : Float32, cy : Float32, radius : Float32, thickness : Float32, col : Color, completed : Bool) : Nil
      sh_a = ((col.a.to_i32 * 165) // 255).clamp(0, 255).to_u8
      shadow = Color.new(12_u8, 10_u8, 16_u8, sh_a)
      if completed
        Citrine.draw_circle(cx, cy, radius + 1.1_f32, shadow)
        Citrine.draw_circle(cx, cy, radius, col)
      else
        r_in = radius - thickness
        r_in = 1.0_f32 if r_in < 1.0_f32
        draw_ring_2d(cx, cy, (r_in - 0.8_f32 > 0.5_f32 ? r_in - 0.8_f32 : 0.5_f32), radius + 0.8_f32, shadow)
        draw_ring_2d(cx, cy, r_in, radius, col)
      end
      nil
    end

    def draw_2d_extra : Nil
      st = @base.state
      cy = 422.0_f32
      rad = 7.0_f32
      thk = 2.2_f32

      # Order: Red (Beef), Green (Veggie), Yellow (Chicken), Purple (Poisonous Mushroom)
      draw_track_circle(26.0_f32, cy, rad, thk, Color.new(232_u8, 64_u8, 56_u8, 245_u8), st.has_beef)
      draw_track_circle(48.0_f32, cy, rad, thk, Color.new(72_u8, 208_u8, 104_u8, 245_u8), st.has_veggie)
      draw_track_circle(70.0_f32, cy, rad, thk, Color.new(244_u8, 204_u8, 52_u8, 245_u8), st.has_chicken)

      if st.mushroom_unlocked?
        if st.has_mushroom
          draw_track_circle(92.0_f32, cy, rad, thk, Color.new(186_u8, 84_u8, 240_u8, 248_u8), true)
        else
          pulse = (Math.sin(@base.room_time * 5.2_f32).to_f32 + 1.0_f32) * 0.5_f32
          halo_a = (60.0_f32 + pulse * 100.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
          ring_a = (165.0_f32 + pulse * 90.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
          p_rad = 6.5_f32 + pulse * 1.6_f32
          draw_ring_2d(92.0_f32, cy, p_rad, p_rad + 1.8_f32, Color.new(210_u8, 120_u8, 255_u8, halo_a))
          draw_track_circle(92.0_f32, cy, p_rad, 2.3_f32, Color.new(192_u8, 92_u8, 246_u8, ring_a), false)
        end
      end
      nil
    end

    def on_exit : Nil
    end
  end

  # ---------------------------------------------------------------------------
  # R01: unknown_caller — Interactive 2D Payphone Dialpad & 23 On-Demand SPU2 Calls
  # ---------------------------------------------------------------------------
  class UnknownCallerLogic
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
      @dial_bg = Texture.load(@base.asset_path("d_bg.cbt"))
      @dial_keys = SpriteSheet.load(@base.asset_path("d_keys.cbt"), 4, 4)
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
      while k < 12
        col = k % 3
        row = k // 3
        rx = col == 0 ? 0.065_f32 : (col == 1 ? 0.393_f32 : 0.734_f32)
        ry = row == 0 ? 0.041_f32 : (row == 1 ? 0.301_f32 : (row == 2 ? 0.552_f32 : 0.801_f32))
        @key_rects << Rect.new(rx, ry, 0.226_f32, 0.156_f32)
        k += 1
      end
      @key_rects << Rect.new(0.930_f32, 0.004_f32, 0.060_f32, 0.042_f32)

      @grid = Citrine::UI::FocusGrid.new(3, 4, true, 4, false)
      @dialpad_open = false
      @dialed = ""
      @press_key = -1
      @press_t = 0.0_f32
      @call_active = false
      @call_elapsed = 0.0_f32
      @call_target_dur = 0.0_f32
      @hangup_delay = -1.0_f32
      @active_call = Sound.new(0_u32)
    end

    def set_key_rect(idx : Int32, nx : Float32, ny : Float32, nw : Float32, nh : Float32) : Nil
      if idx >= 0 && idx < @key_rects.size
        @key_rects[idx] = Rect.new(nx, ny, nw, nh)
      end
      nil
    end

    private def restore_music_volume! : Nil
      Audio.music_volume = 1.0_f32
      vol_pct = @base.state.master_volume_pct.clamp(0, 100)
      Citrine.set_stream_volume((vol_pct * 255) // 100)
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
      @grid.reset!(4)
      @press_key = -1
      @press_t = 0.0_f32
      @base.fps.locked = true
      @base.state.hide_titlecard = true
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
      @base.state.hide_titlecard = false
      @hangup_sfx.play
      nil
    end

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
      if k == 12
        close_dialpad!
        return
      end
      return if @call_active || @hangup_delay >= 0.0_f32 || @dialed.bytesize >= 11

      @dialed = @dialed + key_char_string(k)
      @press_key = k
      @press_t = 0.14_f32
      @dtmf.stop_all
      @dtmf.play(k & 3)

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

      Audio.music_volume = 0.10_f32
      vol_pct = @base.state.master_volume_pct.clamp(0, 100)
      Citrine.set_stream_volume((vol_pct * 26) // 100)

      vfile = call_vag_filename(slot)
      Citrine.pause_stream
      @active_call = Audio.load_voice(@base.asset_path(vfile))
      Citrine.resume_stream
      Citrine.set_stream_volume((vol_pct * 26) // 100)

      if @active_call.valid?
        @active_call.play
        @call_active = true
        @call_elapsed = 0.0_f32
        dur = @active_call.duration
        @call_target_dur = (dur > 0.25_f32 ? dur : 12.0_f32) + 0.15_f32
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
          @hangup_delay = 0.50_f32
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
        if @base.fps.focused_user_id == 50 && @base.fps.primary_interact_pressed?
          open_dialpad!
        end
        return
      end

      @base.state.hand_alpha = 0

      if Citrine::Input.cancel_pressed?
        close_dialpad!
        return
      end

      if Citrine::Input.pressed?(Button::Square) && @dialed.bytesize > 0
        @dialed = @dialed[0, @dialed.bytesize - 1]
      end

      @grid.update(dt)

      if Citrine::Input.confirm_pressed?
        press_key!(@grid.index)
      end
      nil
    end

    def draw_2d : Nil
      return unless @dialpad_open

      pw = 300
      ph = 386
      px = 178
      py = 52
      @dial_bg.draw(px, py, width: pw, height: ph) if @dial_bg.valid?

      sel = @grid.index
      if @dial_keys.valid? && sel >= 0 && sel < @key_rects.size
        rc = @key_rects[sel]
        bx = px + (rc.x * pw.to_f32).round.to_i32
        by = py + (rc.y * ph.to_f32).round.to_i32
        bw = (rc.width * pw.to_f32).round.to_i32
        bh = (rc.height * ph.to_f32).round.to_i32

        cx = bx + bw // 2
        cy = by + bh // 2
        rad = ((bw > bh ? bw : bh) // 2) + 4
        Citrine.draw_circle(cx, cy, rad, Color.new(255_u8, 236_u8, 120_u8, 150_u8))

        pressed = (@press_t > 0.0_f32 && @press_key == sel)
        btint = pressed ? Color.new(128_u8, 132_u8, 148_u8, 255_u8) : Color.new(255_u8, 252_u8, 220_u8, 255_u8)
        @dial_keys.draw(sel, bx, by, width: bw, height: bh, tint: btint)
      end
      nil
    end

    def on_exit : Nil
      @dtmf.stop_all
      unload_active_call!
    end
  end

  # ---------------------------------------------------------------------------
  # R02: dungeon1 — 29 Blinking Single-Frame Dark Eyes & 72 Un-pickable Weapons
  # ---------------------------------------------------------------------------
  struct BlinkingEye
    property pos : Vector3
    property w : Float32
    property h : Float32
    property yaw : Float32

    def initialize(@pos : Vector3, @w : Float32, @h : Float32, @yaw : Float32)
    end
  end

  struct DisappearingLog
    property msg_idx : Int32
    property timer : Float32

    def initialize(@msg_idx : Int32, @timer : Float32)
    end
  end

  class Dungeon1Logic
    MAX_LOGS = 7

    @base : RoomBase
    @eyes_tex : Texture
    @eyes : Array(BlinkingEye)
    @cups : Citrine::Audio::SoundGroup
    @logs : Array(DisappearingLog)
    @rng : Random

    def initialize(@base : RoomBase)
      @base.fps.interact_radius = 0.25_f32
      @eyes_tex = Texture.load(@base.asset_path("eyes.cbt"))
      @eyes = [] of BlinkingEye
      @cups = Citrine::Audio::SoundGroup.new(Audio::Bus::SFX)
      8.times { |i| @cups.add(@base.asset_path("cup#{i}.vag")) }
      @logs = [] of DisappearingLog
      @rng = Random.new(0x116E0123)
    end

    def add_eye(x : Float32, y : Float32, z : Float32, w : Float32, h : Float32, yaw : Float32) : Nil
      @eyes << BlinkingEye.new(Vector3.new(x, y, z), w, h, yaw)
      nil
    end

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
      if @logs.size >= MAX_LOGS
        @logs.delete_at(0)
      end
      @logs << DisappearingLog.new(msg_i, 4.0_f32)
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      i = 0
      while i < @logs.size
        rem = @logs[i].timer - dt
        if rem > 0.0_f32
          @logs[i].timer = rem
          i += 1
        else
          @logs.delete_at(i)
        end
      end

      if @base.fps.focused_user_id >= 50 && @base.fps.primary_interact_pressed?
        @cups.play_random
        push_log_line!(@rng.rand(11))
      end
      nil
    end

    def draw_3d_extra : Nil
      return unless @eyes_tex.valid?
      cam = @base.fps.camera
      t = @base.room_time
      i = 0
      while i < @eyes.size
        fps_e = 3.5_f32 + ((i * 37) % 71).to_f32 * 0.1_f32
        step_i = (t * fps_e + (i * 11).to_f32).to_i32
        fr = eye_frame_for_step(step_i)
        if fr < 6
          e = @eyes[i]
          bmode = e.yaw > 500.0_f32 ? Citrine::Billboard3D::BillboardMode::YLocked : Citrine::Billboard3D::BillboardMode::FixedWall
          Citrine::Billboard3D.draw_frame(
            cam, @eyes_tex, e.pos, e.w, e.h,
            7, 1, fr,
            mode: bmode,
            wall_yaw: e.yaw > 500.0_f32 ? 0.0_f32 : e.yaw,
            alpha_cutout: true,
            nearest_filter: true
          )
        end
        i += 1
      end
      nil
    end

    def draw_2d_extra : Nil
      return if @logs.empty?
      fnt = @base.room_font
      row = 0
      while row < @logs.size
        lg = @logs[row]
        a = (lg.timer < 1.0_f32 ? (lg.timer * 255.0_f32) : 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
        msg = failure_message(lg.msg_idx)
        yy = 10 + row * 20
        out_c = Color.new(13_u8, 8_u8, 13_u8, a)
        fnt.draw_aligned(msg, 9, yy, 16, out_c, align: TextAlign::Left)
        fnt.draw_aligned(msg, 11, yy, 16, out_c, align: TextAlign::Left)
        fnt.draw_aligned(msg, 10, yy - 1, 16, out_c, align: TextAlign::Left)
        fnt.draw_aligned(msg, 10, yy + 1, 16, out_c, align: TextAlign::Left)
        fnt.draw_aligned(msg, 10, yy, 16, Color.new(255_u8, 184_u8, 12_u8, a), align: TextAlign::Left)
        row += 1
      end
      nil
    end

    def on_exit : Nil
    end
  end

  # ---------------------------------------------------------------------------
  # R03: flyaway — 64-Bird Autonomous Flock (`bird.gd` State Machine) & `%Hands`
  # ---------------------------------------------------------------------------
  struct Bird
    property x : Float32
    property y : Float32
    property z : Float32
    property tx : Float32
    property tz : Float32
    property timer : Float32
    property anim_t : Float32
    property start_x : Float32
    property start_z : Float32
    property speed_scale : Float32
    property state : Int32
    property flip_h : Bool

    def initialize(
      @x : Float32, @y : Float32, @z : Float32,
      @tx : Float32, @tz : Float32,
      @timer : Float32, @anim_t : Float32,
      @start_x : Float32, @start_z : Float32,
      @speed_scale : Float32,
      @state : Int32,
      @flip_h : Bool,
    )
    end
  end

  class FlyawayLogic
    MAX_BIRDS = 64

    @base : RoomBase
    @bird_tex : Texture
    @hands_sheet : SpriteSheet
    @bird_w : Float32
    @bird_h : Float32
    @ground_y : Float32
    @birds : Array(Bird)
    @grabbing_idx : Int32
    @grabbed_idx : Int32
    @focused_bird : Int32
    @drop_anim_t : Float32
    @rng : Random

    def initialize(@base : RoomBase, @bird_w : Float32 = 1.0_f32, @bird_h : Float32 = 1.0_f32)
      @base.auto_hand_icon = false
      @base.footsteps_enabled = false
      @bird_tex = Texture.load(@base.asset_path("bird.cbt"))
      @hands_sheet = SpriteSheet.load(@base.asset_path("hands.cbt"), 4, 2)
      @ground_y = -12.5_f32 + @bird_h * 0.5_f32
      @birds = Array(Bird).new(MAX_BIRDS)
      @grabbing_idx = -1
      @grabbed_idx = -1
      @focused_bird = -1
      @drop_anim_t = 0.0_f32
      @rng = Random.new(0x312DF10C)

      i = 0
      while i < MAX_BIRDS
        rx = (@rng.next_float - 0.5_f32) * 22.0_f32
        rz = (@rng.next_float - 0.5_f32) * 22.0_f32
        init_st = i % 3
        @birds << Bird.new(
          rx, @ground_y, rz,
          (@rng.next_float - 0.5_f32) * 22.0_f32,
          (@rng.next_float - 0.5_f32) * 22.0_f32,
          init_st == 2 ? (5.0_f32 + @rng.next_float * 5.0_f32) : (1.0_f32 + @rng.next_float * 9.0_f32),
          @rng.next_float * 4.0_f32,
          rx, rz,
          0.78_f32 + @rng.next_float * 0.32_f32,
          init_st,
          @rng.next_bool
        )
        i += 1
      end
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
        while i < @birds.size
          b = @birds[i]
          if b.state <= 2
            dx = b.x - eye.x
            dy = b.y - eye.y
            dz = b.z - eye.z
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
          gb = @birds[@grabbed_idx]
          sx = (ppos.x + fwd.x * 1.1_f32).clamp(-11.2_f32, 11.2_f32)
          sz = (ppos.z + fwd.z * 1.1_f32).clamp(-11.2_f32, 11.2_f32)
          gb.x = sx
          gb.y = @ground_y + 0.85_f32
          gb.z = sz
          gb.start_x = sx
          gb.start_z = sz
          gb.tx = (@rng.next_float - 0.5_f32) * 21.0_f32
          gb.tz = (@rng.next_float - 0.5_f32) * 21.0_f32
          gb.timer = 0.0_f32
          gb.state = 5
          @birds[@grabbed_idx] = gb
          @grabbed_idx = -1
          @drop_anim_t = 0.30_f32
        elsif @grabbing_idx < 0 && @focused_bird >= 0
          @grabbing_idx = @focused_bird
          gb = @birds[@grabbing_idx]
          gb.timer = 0.0_f32
          gb.anim_t = 0.0_f32
          gb.state = 7
          @birds[@grabbing_idx] = gb
        end
      end

      i = 0
      while i < @birds.size
        b = @birds[i]
        st = b.state
        b.anim_t = b.anim_t + dt * b.speed_scale
        prev_x = b.x
        prev_z = b.z

        if st == 8
          b.x = ppos.x
          b.y = @ground_y
          b.z = ppos.z
        elsif st == 7
          b.timer = b.timer + dt
          b.y = @ground_y
          if b.timer >= 0.32_f32
            b.state = 8
            @grabbed_idx = i
            @grabbing_idx = -1
          end
        elsif st == 4
          b.timer = b.timer + dt
          b.y = @ground_y + (b.timer / 0.38_f32) * 0.45_f32
          if b.timer >= 0.38_f32
            b.start_x = b.x
            b.start_z = b.z
            tx = (@rng.next_float - 0.5_f32) * 22.0_f32
            tz = (@rng.next_float - 0.5_f32) * 22.0_f32
            if (tx - b.x).abs + (tz - b.z).abs < 5.0_f32
              tx = -tx
              tz = -tz
            end
            b.tx = tx.clamp(-11.2_f32, 11.2_f32)
            b.tz = tz.clamp(-11.2_f32, 11.2_f32)
            b.timer = 0.0_f32
            b.state = 5
          end
        elsif st == 5 || st == 6
          tot_dx = b.tx - b.start_x
          tot_dz = b.tz - b.start_z
          tot_d = Math.sqrt(tot_dx * tot_dx + tot_dz * tot_dz).to_f32
          rx = b.tx - b.x
          rz = b.tz - b.z
          rem_d = Math.sqrt(rx * rx + rz * rz).to_f32
          step_d = 4.0_f32 * dt

          if tot_d < 0.15_f32 || rem_d <= step_d
            b.x = b.tx
            b.y = @ground_y
            b.z = b.tz
            r = @rng.next_float
            if r < 0.34_f32
              b.state = 0
              b.timer = 1.0_f32 + @rng.next_float * 9.0_f32
            elsif r < 0.67_f32
              b.state = 1
              b.tx = (@rng.next_float - 0.5_f32) * 22.0_f32
              b.tz = (@rng.next_float - 0.5_f32) * 22.0_f32
            else
              b.state = 2
              b.timer = 5.0_f32 + @rng.next_float * 5.0_f32
            end
          else
            nx = b.x + (rx / rem_d) * step_d
            nz = b.z + (rz / rem_d) * step_d
            b.x = nx
            b.z = nz
            cur_dx = nx - b.start_x
            cur_dz = nz - b.start_z
            prog = (Math.sqrt(cur_dx * cur_dx + cur_dz * cur_dz).to_f32 / tot_d).clamp(0.0_f32, 1.0_f32)
            b.y = @ground_y + 5.0_f32 * Math.sin(prog * 3.1415927_f32).to_f32
            if st == 5 && prog >= 0.80_f32
              b.state = 6
              b.anim_t = 0.0_f32
            end
          end
        else
          b.y = @ground_y
          dxp = b.x - ppos.x
          dzp = b.z - ppos.z
          dp = Math.sqrt(dxp * dxp + dzp * dzp).to_f32

          if zones_armed && !trusted && st == 3 && dp < 3.0_f32
            b.timer = 0.0_f32
            b.anim_t = 0.0_f32
            b.state = 4
          elsif zones_armed && !trusted && (fps.is_moving || fps.still_time < 0.25_f32) && st != 3 && dp < 4.0_f32
            b.state = 3
          end

          st = b.state
          if st == 3
            if dp > 5.0_f32 || trusted
              b.state = 0
              b.timer = 1.0_f32 + @rng.next_float * 6.0_f32
            elsif dp > 0.01_f32
              b.x = (b.x + (dxp / dp) * 2.0_f32 * dt).clamp(-11.4_f32, 11.4_f32)
              b.z = (b.z + (dzp / dp) * 2.0_f32 * dt).clamp(-11.4_f32, 11.4_f32)
            end
          elsif st == 1
            wx = b.tx - b.x
            wz = b.tz - b.z
            wd = Math.sqrt(wx * wx + wz * wz).to_f32
            if wd <= 1.0_f32 * dt + 0.02_f32
              b.x = b.tx
              b.z = b.tz
              b.state = 0
              b.timer = 1.0_f32 + @rng.next_float * 9.0_f32
            else
              b.x = b.x + (wx / wd) * 1.0_f32 * dt
              b.z = b.z + (wz / wd) * 1.0_f32 * dt
            end
          elsif st == 0
            b.timer = b.timer - dt
            if b.timer <= 0.0_f32
              if @rng.next_float < 0.25_f32
                b.state = 1
                b.tx = (@rng.next_float - 0.5_f32) * 22.0_f32
                b.tz = (@rng.next_float - 0.5_f32) * 22.0_f32
              else
                b.state = 2
                b.timer = 5.0_f32 + @rng.next_float * 5.0_f32
              end
            end
          elsif st == 2
            b.timer = b.timer - dt
            if b.timer <= 0.0_f32
              if @rng.next_float < 0.5_f32
                b.state = 1
                b.tx = (@rng.next_float - 0.5_f32) * 22.0_f32
                b.tz = (@rng.next_float - 0.5_f32) * 22.0_f32
              else
                b.state = 0
                b.timer = 1.0_f32 + @rng.next_float * 9.0_f32
              end
            end
          end
        end

        disp_x = b.x - prev_x
        disp_z = b.z - prev_z
        if disp_x * disp_x + disp_z * disp_z > 0.000004_f32
          dot_r = disp_x * cam_rx + disp_z * cam_rz
          if dot_r > 0.0005_f32
            b.flip_h = false
          elsif dot_r < -0.0005_f32
            b.flip_h = true
          end
        end

        @birds[i] = b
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
      return unless @bird_tex.valid?
      cam = @base.fps.camera
      i = 0
      while i < @birds.size
        b = @birds[i]
        if b.state != 8
          fr = bird_sheet_frame(b.state, b.anim_t)
          Citrine::Billboard3D.draw_frame(
            cam, @bird_tex,
            Vector3.new(b.x, b.y, b.z),
            @bird_w, @bird_h,
            8, 4, fr,
            mode: Citrine::Billboard3D::BillboardMode::YLocked,
            tint: Color::White,
            flip_h: b.flip_h,
            alpha_cutout: true
          )
        end
        i += 1
      end
      nil
    end

    def draw_2d_extra : Nil
      return unless @hands_sheet.valid?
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
      @hands_sheet.draw(hframe, 136, 92, width: 368, height: 356)
      nil
    end

    def on_exit : Nil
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
        restitution: 0.28_f32, damping: 0.84_f32, frozen: true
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

      @base.state.hand_alpha = (@focused_slot >= 0 && fps.held_rigid_slot < 0) ? 235 : 0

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
      return unless @apple_tex.valid?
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
      if @base.fps.held_rigid_slot >= 0 && @hand_ap_tex.valid?
        @hand_ap_tex.draw(410, 262, width: 86, height: 92)
      end
      @hand_tex.draw(399, 240, width: 140, height: 208) if @hand_tex.valid?
      nil
    end

    def on_exit : Nil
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
    @hurts : Citrine::Audio::SoundGroup
    @death_sfx : Sound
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
      @hurts = Citrine::Audio::SoundGroup.load([
        @base.asset_path("hurt0.vag"),
        @base.asset_path("hurt1.vag"),
        @base.asset_path("hurt2.vag"),
      ], Audio::Bus::SFX)
      @death_sfx = Audio.load_sfx(@base.asset_path("death0.vag"))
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
          fps.roll_deg = (fps.roll_deg + dt * 90.0_f32).clamp(0.0_f32, 90.0_f32)
          fps.sync_camera!
        end
        if Citrine::Input.confirm_pressed?
          @dead = false
          @hp = 10
          @red_alpha = 0.0_f32
          @red_attack = false
          fps.locked = false
          fps.roll_deg = 0.0_f32
          fps.spawn_at(@spawn_pos, @spawn_yaw, 0.0_f32)
          @base.state.hide_titlecard = false
        end
        return
      end

      if @base.room_time >= 0.25_f32 && @hurt_cooldown <= 0.0_f32 && @base.world.trigger_active?(10)
        @hp -= 1
        @hurt_cooldown = 0.45_f32
        @red_attack = true

        if @hp <= 0
          @dead = true
          @base.fps.velocity = Vector3.zero
          @base.fps.locked = true
          @base.state.hide_titlecard = true
          @death_sfx.play
        else
          @base.fps.apply_knockback(Vector3.new(-0.583_f32, @base.fps.position.y, 0.0_f32), 4.6_f32, 3.2_f32)
          @hurts.play_next
        end
      end
      nil
    end

    def draw_3d_extra : Nil
      if @seq.loaded && @weed_track >= 0 && @weed_tex.valid?
        t = @base.room_time
        wpos = @seq.sample_vec3(@weed_track, t)
        prog = t / 20.0_f32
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
      if !@dead && @hands_tex.valid?
        @hands_tex.draw(128, 256, width: 384, height: 192)
      end
      if @red_alpha > 0.01_f32
        ra = (@red_alpha * 255.0_f32).clamp(0.0_f32, 220.0_f32).to_u8
        Citrine.draw_rectangle(0, 0, 640, 448, Color.new(255_u8, 0_u8, 0_u8, ra))
      end
      if @dead
        fnt = @base.room_font
        fnt.draw_centered("YOU HAVE DIED", 320, 102, 32, Color::White, true)
        fnt.draw_centered("Your Score: 8,664,298", 320, 154, 16, Color.new(255_u8, 232_u8, 128_u8, 255_u8), true)
        @reinc_tex.draw(220, 212, width: 200, height: 70) if @reinc_tex.valid?
        fnt.draw_centered("PRESS X TO REINCARNATE", 320, 308, 16, Color::White, true)
      end
      nil
    end

    def on_exit : Nil
    end
  end

  # ---------------------------------------------------------------------------
  # R06: topple — Twisting 3D Chessboard, 13 Orbit-Spinning Pawns & Verbatim Line-by-Line Poem
  # ---------------------------------------------------------------------------
  struct FloatingPawn
    property base_pos : Vector3
    property hover_t : Float32
    property seen : Bool

    def initialize(@base_pos : Vector3)
      @hover_t = 0.0_f32
      @seen = false
    end
  end

  class ToppleLogic
    @base : RoomBase
    @pawn_mdl : Model
    @piece_mdl : Model
    @board_mdl : Model
    @clouds_tex : Texture
    @chimes : Citrine::Audio::SoundGroup
    @pawns : Array(FloatingPawn)
    @seen_total : Int32
    @revealed_lines : Int32
    @orbit_rad : Float32
    @spin_timer : Float32
    @spin_start_rad : Float32
    @spin_delta_rad : Float32
    @cloud_u : Float32
    @rng : Random

    def initialize(@base : RoomBase)
      @base.auto_hand_icon = false
      @pawn_mdl = Citrine.load_model(@base.asset_path("pawn.cbm"))
      @piece_mdl = Citrine.load_model(@base.asset_path("piece.cbm"))
      @board_mdl = Citrine.load_model(@base.asset_path("board.cbm"))
      @clouds_tex = Texture.load(@base.asset_path("clouds.cbt"))
      @chimes = Citrine::Audio::SoundGroup.load([
        @base.asset_path("look0.vag"),
        @base.asset_path("look1.vag"),
        @base.asset_path("look2.vag"),
      ], Audio::Bus::SFX)
      @pawns = [] of FloatingPawn
      @seen_total = 0
      @revealed_lines = 0
      @orbit_rad = 0.0_f32
      @spin_timer = -1.0_f32
      @spin_start_rad = 0.0_f32
      @spin_delta_rad = 0.0_f32
      @cloud_u = 0.0_f32
      @rng = Random.new(0x70991E55)
    end

    def add_pawn(x : Float32, y : Float32, z : Float32) : Nil
      @pawns << FloatingPawn.new(Vector3.new(x, y, z))
      nil
    end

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

      if !spinning && !@pawns.empty?
        best_i = -1
        best_t = 1000.0_f32
        i = 0
        while i < @pawns.size
          pw = @pawns[i]
          ox = pw.base_pos.x * cos_o + pw.base_pos.z * sin_o
          oz = -pw.base_pos.x * sin_o + pw.base_pos.z * cos_o
          cy = pw.base_pos.y + 1.75_f32 + pw.hover_t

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
          if !@pawns[best_i].seen
            @pawns[best_i].seen = true
            @seen_total += 1
            @chimes.play_next(0.85_f32)
          elsif @seen_total >= @pawns.size
            @revealed_lines = (@revealed_lines + 1).clamp(0, 5)
            @seen_total = 0
            ri = 0
            while ri < @pawns.size
              @pawns[ri].seen = false
              ri += 1
            end
            @spin_start_rad = @orbit_rad
            @spin_delta_rad = 1.5707964_f32 + @rng.next_float * 1.5707964_f32
            @spin_timer = 0.0_f32
          end
        end
      end

      i = 0
      while i < @pawns.size
        pw = @pawns[i]
        target_h = pw.seen ? 1.0_f32 : 0.0_f32
        if pw.hover_t < target_h
          pw.hover_t = (pw.hover_t + dt * 0.75_f32).clamp(0.0_f32, 1.0_f32)
          @pawns[i] = pw
        elsif pw.hover_t > target_h
          pw.hover_t = (pw.hover_t - dt * 0.90_f32).clamp(0.0_f32, 1.0_f32)
          @pawns[i] = pw
        end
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
      if @clouds_tex.valid?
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
        unit_scale = Vector3.one
        has_piece = @piece_mdl.handle > 0_u32
        t = @base.room_time
        i = 0
        while i < @pawns.size
          pw = @pawns[i]
          ox = pw.base_pos.x * cos_o + pw.base_pos.z * sin_o
          oz = -pw.base_pos.x * sin_o + pw.base_pos.z * cos_o
          # `hoverContainer` y oscillation (`0.021..1.301`, center `0.661`, speed_scale `0.5..1.0`)
          spd = 0.95_f32 + (i % 5).to_f32 * 0.14_f32
          cont_y = pw.base_pos.y + 0.661_f32 + Math.sin(t * spd + i.to_f32 * 0.7_f32).to_f32 * 0.45_f32
          eased_h = pw.hover_t * pw.hover_t * (3.0_f32 - 2.0_f32 * pw.hover_t)
          lum = (eased_h * 255.0_f32).round.clamp(0.0_f32, 255.0_f32).to_u8
          tint = Color.new(lum, lum, lum, 255_u8)
          face_rad = Math.atan2(-ox, -oz).to_f32

          if has_piece
            Citrine.draw_model_ex(
              @piece_mdl,
              Vector3.new(ox, cont_y - 0.071_f32, oz),
              up_axis, face_rad, unit_scale, Color::White
            )
          end

          Citrine.draw_model_ex(
            @pawn_mdl,
            Vector3.new(ox, cont_y + 0.042_f32 + eased_h * 0.91_f32, oz),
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
          fnt.draw_rotated(line, 321, cy + 1, wobble_deg, 18, Color.new(0_u8, 0_u8, 0_u8, 235_u8))
          fnt.draw_rotated(line, 319, cy, wobble_deg, 18, Color.new(0_u8, 0_u8, 0_u8, 200_u8))
          fnt.draw_rotated(line, 320, cy, wobble_deg, 18, Color.new(255_u8, 186_u8, 12_u8, 250_u8))
          li += 1
        end
      end
      nil
    end

    def on_exit : Nil
      Citrine.unload_model(@pawn_mdl) if @pawn_mdl.handle > 0_u32
      Citrine.unload_model(@piece_mdl) if @piece_mdl.handle > 0_u32
      Citrine.unload_model(@board_mdl) if @board_mdl.handle > 0_u32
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
      cy = -9.72_f32

      if @sun_tex.valid?
        sframe = (t * 3.0_f32).to_i32 % 20
        Citrine::Billboard3D.draw_frame(
          cam, @sun_tex, Vector3.new(0.0_f32, cy, 0.0_f32),
          3.8_f32, 3.8_f32, 5, 4, sframe,
          mode: Citrine::Billboard3D::BillboardMode::YLocked
        )
      end

      a_lava = t * (6.2831853_f32 / 20.0_f32)
      a_terra = t * (6.2831853_f32 / 40.0_f32) + 1.2_f32
      a_gas = t * (6.2831853_f32 / 60.0_f32) + 2.7_f32
      a_ice = t * (6.2831853_f32 / 10.0_f32) + 0.8_f32

      x1 = Math.sin(a_lava).to_f32 * 2.35_f32; y1 = -9.77_f32; z1 = -Math.cos(a_lava).to_f32 * 2.35_f32
      x2 = Math.sin(a_terra).to_f32 * 5.13_f32; y2 = -9.81_f32; z2 = -Math.cos(a_terra).to_f32 * 5.13_f32
      x3 = Math.sin(a_gas).to_f32 * 9.25_f32; y3 = -9.82_f32; z3 = -Math.cos(a_gas).to_f32 * 9.25_f32
      # Ice Planet orbits Gas Giant at local radius 1.98m (`Gas Giant/Gas Giant/Ice Planet` in Godot!)
      x4 = x3 - Math.cos(a_ice).to_f32 * 1.98_f32; y4 = y3; z4 = z3 + Math.sin(a_ice).to_f32 * 1.98_f32

      w1 = 0.76_f32; h1 = 0.91_f32
      w2 = 1.03_f32; h2 = 1.15_f32
      w3 = 2.03_f32; h3 = 2.18_f32
      w4 = 0.73_f32; h4 = 0.85_f32

      GL.push_matrix
      GL.load_identity
      GL.unbind_texture
      GL.blend_mode(GL::BLEND_ALPHA)
      GL.begin(GL::LINES)
      GL.color(235_u8, 240_u8, 255_u8, 210_u8); GL.vertex(x1, y1 + h1 * 0.46_f32, z1); GL.color(235_u8, 240_u8, 255_u8, 16_u8); GL.vertex(x1, y1 + 16.0_f32, z1)
      GL.color(235_u8, 240_u8, 255_u8, 210_u8); GL.vertex(x2, y2 + h2 * 0.47_f32, z2); GL.color(235_u8, 240_u8, 255_u8, 16_u8); GL.vertex(x2, y2 + 16.0_f32, z2)
      GL.color(235_u8, 240_u8, 255_u8, 210_u8); GL.vertex(x3, y3 + h3 * 0.48_f32, z3); GL.color(235_u8, 240_u8, 255_u8, 16_u8); GL.vertex(x3, y3 + 16.0_f32, z3)
      GL.color(235_u8, 240_u8, 255_u8, 210_u8); GL.vertex(x4, y4 + h4 * 0.46_f32, z4); GL.color(235_u8, 240_u8, 255_u8, 16_u8); GL.vertex(x4, y4 + 16.0_f32, z4)
      GL.end
      GL.blend_mode(GL::BLEND_NONE)
      GL.pop_matrix

      Citrine::Billboard3D.draw(cam, @lava_tex, Vector3.new(x1, y1, z1), w1, h1, mode: Citrine::Billboard3D::BillboardMode::YLocked) if @lava_tex.valid?
      Citrine::Billboard3D.draw(cam, @terra_tex, Vector3.new(x2, y2, z2), w2, h2, mode: Citrine::Billboard3D::BillboardMode::YLocked) if @terra_tex.valid?
      Citrine::Billboard3D.draw(cam, @gas_tex, Vector3.new(x3, y3, z3), w3, h3, mode: Citrine::Billboard3D::BillboardMode::YLocked) if @gas_tex.valid?
      Citrine::Billboard3D.draw(cam, @ice_tex, Vector3.new(x4, y4, z4), w4, h4, mode: Citrine::Billboard3D::BillboardMode::YLocked) if @ice_tex.valid?

      @stars.draw(cam)
      nil
    end

    def on_exit : Nil
      @stars.free!
    end
  end

  # ---------------------------------------------------------------------------
  # R08: dungeon2 — 85 Clickable Treasures & Rainbow Wave `$2,874,527` Counter
  # ---------------------------------------------------------------------------
  struct TreasureItem
    property uid : Int32
    property tex : Texture
    property has_tex : Bool
    property pos : Vector3
    property w : Float32
    property h : Float32
    property value : Int32
    property collected : Bool

    def initialize(
      @uid : Int32,
      @tex : Texture,
      @has_tex : Bool,
      @pos : Vector3,
      @w : Float32,
      @h : Float32,
      @value : Int32,
    )
      @collected = false
    end
  end

  class Dungeon2Logic
    @base : RoomBase
    @coins : Citrine::Audio::SoundGroup
    @items : Array(TreasureItem)
    @batch_texs : Array(Texture)
    @money : Int32

    def initialize(@base : RoomBase)
      @base.fps.interact_radius = 0.25_f32
      @coins = Citrine::Audio::SoundGroup.new(Audio::Bus::SFX)
      8.times { |i| @coins.add(@base.asset_path("coin#{i}.vag")) }
      @items = [] of TreasureItem
      @batch_texs = [] of Texture
      @money = 0
    end

    def add_item(uid : Int32, tex_rel : String, x : Float32, y : Float32, z : Float32, w : Float32, h : Float32, value : Int32) : Nil
      tex = tex_rel != "" ? @base.load_cached_texture(tex_rel) : Texture.new(0_u32, 0, 0)
      if tex.handle > 0_u32
        seen = false
        ti = 0
        while ti < @batch_texs.size
          if @batch_texs[ti].handle == tex.handle
            seen = true
            break
          end
          ti += 1
        end
        @batch_texs << tex unless seen
      end
      @items << TreasureItem.new(uid, tex, tex.handle > 0_u32, Vector3.new(x, y, z), w, h, value)
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      f_uid = @base.fps.focused_user_id
      if f_uid >= 50 && @base.fps.primary_interact_pressed?
        i = 0
        while i < @items.size
          it = @items[i]
          if it.uid == f_uid && !it.collected
            @items[i].collected = true
            @money += it.value
            cidx = @base.fps.focused_collider_index
            @base.world.set_collider_enabled(cidx, false) if cidx >= 0
            @coins.play_next
            break
          end
          i += 1
        end
      end
      nil
    end

    def draw_3d_extra : Nil
      return if @batch_texs.empty?
      cam = @base.fps.camera
      cx = cam.position.x
      cz = cam.position.z
      t = @base.room_time

      GL.push_matrix
      GL.load_identity
      GL.cull_face(GL::CULL_NONE)
      GL.tex_filter(false)
      GL.tex_wrap(true)
      GL.blend_mode(GL::BLEND_NONE)
      GL.depth_mask(true)
      GL.alpha_test(true, 24)

      ti = 0
      while ti < @batch_texs.size
        btex = @batch_texs[ti]
        th = btex.handle
        GL.bind_texture(btex)
        GL.begin(GL::QUADS)
        GL.color(Color::White)

        i = 0
        while i < @items.size
          it = @items[i]
          if !it.collected && it.tex.handle == th
            px = it.pos.x
            py = it.pos.y + (Math.sin(t * 2.8_f32 + i.to_f32 * 0.45_f32).to_f32 + 1.0_f32) * 0.07_f32
            pz = it.pos.z
            dx = cx - px
            dz = cz - pz
            dlen = Math.sqrt(dx * dx + dz * dz).to_f32
            hw = it.w * 0.5_f32
            hh = it.h * 0.5_f32
            rx = dlen > 0.0001_f32 ? ((dz / dlen) * hw) : hw
            rz = dlen > 0.0001_f32 ? ((-dx / dlen) * hw) : 0.0_f32

            GL.tex_coord(0.0_f32, 0.0_f32); GL.vertex(px - rx, py + hh, pz - rz)
            GL.tex_coord(0.0_f32, 1.0_f32); GL.vertex(px - rx, py - hh, pz - rz)
            GL.tex_coord(1.0_f32, 1.0_f32); GL.vertex(px + rx, py - hh, pz + rz)
            GL.tex_coord(1.0_f32, 0.0_f32); GL.vertex(px + rx, py + hh, pz + rz)
          end
          i += 1
        end

        GL.end
        ti += 1
      end

      GL.alpha_test(false)
      GL.tex_wrap(false)
      GL.tex_filter(true)
      GL.unbind_texture
      GL.pop_matrix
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
        fnt.draw_rainbow(s, 320, 22, 20, @base.room_time, 255_u8, align: TextAlign::Center)
      else
        fnt.draw_centered(s, 320, 22, 20, Color.new(250_u8, 214_u8, 86_u8, 255_u8), true)
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
