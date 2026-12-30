# Idiomatic GC-Managed 3D Room Base for All 32 `COV1` Overlays
# Inherits `Citrine::OverlayScene(SoloOasis::GameState)` with zero raw pointers:
# - `room.cbm` perspective-correct STQ model + `world.ccol` 3D collision & trigger world
# - `FPSController3D` physics, DualShock 2 + USB Keyboard/Mouse look & interaction
# - Room `tc.cbt` TitleCard HUD (0.25s delay -> 1.0s fade-in -> 4.0s hold -> 1.0s fade-out + 0.3s peek)
# - Room entry white `%Flash` fade-in (0.35s) & exit-wall trigger (`uid=1`) transition dispatch
# - Typed `Array(SpriteProp)` 3D billboard props & `Array(ZoneOverlay)` 2D proximity cards
# - Custom room `.vag` footsteps via `Audio::SoundGroup` (or Host global footsteps)
# - Automatic GS VRAM texture, SPU2 `.vag` SFX, and Tier-2 Heap reclamation on overlay unload!

require "citrine"
require "citrine/overlay"
require "citrine/math"
require "citrine/draw3d"
require "citrine/gl"
require "citrine/audio"
require "citrine/billboard3d"
require "citrine/collision3d"
require "citrine/fps"
require "./ipc"

module SoloOasis
  struct SpriteProp
    property tex : Texture
    property pos : Vector3
    property w : Float32
    property h : Float32
    property mode : Int32
    property yaw : Float32
    property bob_amp : Float32
    property bob_period : Float32
    property phase : Float32
    property alpha : Int32
    property visible : Bool

    def initialize(
      @tex : Texture,
      @pos : Vector3,
      @w : Float32,
      @h : Float32,
      @mode : Int32,
      @yaw : Float32,
      @bob_amp : Float32,
      @bob_period : Float32,
      @phase : Float32,
      @alpha : Int32,
      @visible : Bool = true,
    )
    end
  end

  class ZoneOverlay
    property uid : Int32
    property bg1 : Texture
    property bg2 : Texture
    property has_bg1 : Bool
    property has_bg2 : Bool
    property text : String
    property title_text : String
    property body_text : String
    property sfx : Sound
    property rev_sfx : Sound
    property alpha : Float32
    property fade_speed : Float32
    property x1 : Int32
    property y1 : Int32
    property w1 : Int32
    property h1 : Int32
    property x2 : Int32
    property y2 : Int32
    property w2 : Int32
    property h2 : Int32
    property tx : Int32
    property ty : Int32
    property tw : Int32
    property th : Int32
    property font_size : Int32
    property text_align : Int32
    property text_black : Bool
    property enabled : Bool

    def initialize(
      @uid : Int32,
      @bg1 : Texture,
      @has_bg1 : Bool,
      @bg2 : Texture,
      @has_bg2 : Bool,
      @text : String,
      @title_text : String,
      @body_text : String,
      @sfx : Sound,
      @rev_sfx : Sound,
      @fade_speed : Float32,
      @x1 : Int32, @y1 : Int32, @w1 : Int32, @h1 : Int32,
      @x2 : Int32, @y2 : Int32, @w2 : Int32, @h2 : Int32,
      @tx : Int32, @ty : Int32, @tw : Int32, @th : Int32,
      @font_size : Int32,
      @text_align : Int32,
      @text_black : Bool,
    )
      @alpha = 0.0_f32
      @enabled = true
    end
  end

  class RoomBase < Citrine::OverlayScene(SoloOasis::GameState)
    getter room_id : Int32
    getter next_room_id : Int32
    getter dir_name : String
    getter world : Citrine::Collision3D::CollisionWorld3D
    getter fps : Citrine::FPS::FPSController3D
    getter room_model : Model
    getter room_font : Font
    getter has_font : Bool
    getter room_time : Float32
    getter frame_count : Int32
    property clear_color : Color
    property exit_enabled : Bool
    property auto_hand_icon : Bool
    property footsteps_enabled : Bool
    property footstep_volume : Float32
    property unfogged_sprite_idx : Int32
    property rainbow_zones : Bool

    @has_model : Bool
    @has_tc : Bool
    @tc_tex : Texture
    @tc_peek_alpha : Float32
    @flash_alpha : Float32
    @music_file : String
    @music_loop : Bool
    @music_armed : Bool
    @has_music : Bool
    @fog_enabled : Bool
    @fog_height_mode : Bool
    @fog_color : Color
    @fog_start : Float32
    @fog_end : Float32

    @tex_cache : Hash(String, Texture)
    @sprites : Array(SpriteProp)
    @zones : Array(ZoneOverlay)
    @footsteps : Citrine::Audio::SoundGroup

    def initialize(
      state : GameState,
      @room_id : Int32,
      @dir_name : String,
      spawn_pos : Vector3,
      spawn_yaw : Float32 = -1.5707964_f32,
      @next_room_id : Int32 = -1,
      has_titlecard : Bool = true,
      music_file : String = "music.cas",
      @music_loop : Bool = true,
      extra_colliders : Int32 = 32,
    )
      super(state)
      if @next_room_id < 0
        @next_room_id = GameState.next_room_for(@room_id)
      end

      @room_time = 0.0_f32
      @frame_count = 0
      @clear_color = Color.new(6_u8, 6_u8, 8_u8, 255_u8)
      @exit_enabled = (@room_id != 0)
      @auto_hand_icon = true
      @footsteps_enabled = true
      @footstep_volume = 0.85_f32
      @unfogged_sprite_idx = -1
      @rainbow_zones = false
      @fog_enabled = false
      @fog_height_mode = false
      @fog_color = Color::Black
      @fog_start = 2.0_f32
      @fog_end = 20.0_f32
      @room_font = Font.default
      @has_font = false
      @flash_alpha = 1.0_f32
      @tc_peek_alpha = 0.0_f32

      GL.force_nearest_filter(true)
      GL.lighting(false)

      vol_pct = @state.master_volume_pct.clamp(0, 100)
      @state.music_duck_pct = 100
      Audio.reset_buses
      Audio.master_volume = vol_pct.to_f32 * 0.01_f32

      @tex_cache = Hash(String, Texture).new
      @sprites = [] of SpriteProp
      @zones = [] of ZoneOverlay
      @footsteps = Citrine::Audio::SoundGroup.new(Audio::Bus::SFX)

      @room_model = Citrine.load_model(asset_path("room.cbm"))
      @has_model = (@room_model.handle > 0_u32)
      @world = Citrine::Collision3D::CollisionWorld3D.load(asset_path("world.ccol"), extra_colliders)

      @fps = Citrine::FPS::FPSController3D.new(spawn_pos, spawn_yaw, 0.0_f32)
      @fps.dpad_turn = true
      @fps.look_sensitivity = @state.look_sensitivity.clamp(0.4_f32, 9.0_f32)
      @fps.sync_camera!

      if has_titlecard
        @tc_tex = Texture.load(asset_path("tc.cbt"))
        @has_tc = @tc_tex.valid?
      else
        @tc_tex = Texture.new(0_u32, 0, 0)
        @has_tc = false
      end

      @music_file = music_file
      @music_armed = false
      @has_music = false

      @state.current_room = @room_id
      @state.next_room = -1
      @state.hand_alpha = 0
      @state.hide_titlecard = false
      @state.room_frames = 0
      @state.player_pos = @fps.position
    end

    def start_music! : Nil
      @music_armed = true if @music_file != ""
      nil
    end

    def load_room_font!(nearest : Bool = true) : Nil
      return if @has_font
      @room_font = Font.load(asset_path("font.cbf"), nearest)
      @has_font = @room_font.loaded?
      nil
    end

    def enable_fog!(color : Color, start_dist : Float32, end_dist : Float32) : Nil
      @fog_enabled = true
      @fog_height_mode = false
      @fog_color = color
      @fog_start = start_dist
      @fog_end = end_dist
      nil
    end

    def enable_height_fog!(color : Color, y_start : Float32, y_end : Float32) : Nil
      @fog_enabled = true
      @fog_height_mode = true
      @fog_color = color
      @fog_start = y_start
      @fog_end = y_end
      nil
    end

    def asset_path(rel : String) : String
      "assets/rooms/#{@dir_name}/#{rel}"
    end

    def load_cached_texture(rel : String) : Texture
      return Texture.new(0_u32, 0, 0) if rel == ""
      if existing = @tex_cache[rel]?
        return existing
      end
      tex = Texture.load(asset_path(rel))
      @tex_cache[rel] = tex if tex.handle > 0_u32
      tex
    end

    def add_sprite(
      tex_rel : String,
      x : Float32, y : Float32, z : Float32,
      w : Float32, h : Float32,
      mode : Int32 = 2,
      yaw : Float32 = 0.0_f32,
      bob_amp : Float32 = 0.0_f32,
      bob_period : Float32 = 0.0_f32,
      alpha : Int32 = 255,
      visible : Bool = true,
    ) : Int32
      tex = load_cached_texture(tex_rel)
      return -1 if tex.handle == 0_u32
      idx = @sprites.size
      @sprites << SpriteProp.new(
        tex,
        Vector3.new(x, y, z),
        w, h, mode, yaw,
        bob_amp, bob_period,
        idx.to_f32 * 0.37_f32,
        alpha.clamp(0, 255),
        visible
      )
      idx
    end

    def set_sprite_visible(idx : Int32, vis : Bool) : Nil
      return if idx < 0 || idx >= @sprites.size
      @sprites[idx].visible = vis
      nil
    end

    def set_sprite_alpha(idx : Int32, alpha : Int32) : Nil
      return if idx < 0 || idx >= @sprites.size
      @sprites[idx].alpha = alpha.clamp(0, 255)
      nil
    end

    private def wrap_single_block(raw : String, fsz : Int32, max_w : Int32) : String
      return "" if raw.bytesize == 0
      limit_w = max_w > 32 ? max_w : 32
      space_w = @has_font ? @room_font.measure(" ", fsz) : (fsz // 3)
      space_w = 4 if space_w < 3

      out = ""
      n = raw.bytesize
      ls = 0
      first_out_line = true

      while ls <= n
        le = ls
        while le < n && raw.byte_at(le) != 10_u8
          le += 1
        end

        # Trim trailing CR/spaces on this input line
        te = le
        while te > ls && (raw.byte_at(te - 1) == 13_u8 || raw.byte_at(te - 1) == 32_u8)
          te -= 1
        end
        ts = ls
        while ts < te && raw.byte_at(ts) == 32_u8
          ts += 1
        end

        if ts >= te
          out = first_out_line ? "" : (out + "\n")
          first_out_line = false
        else
          cur_line = ""
          cur_w = 0
          ws = ts
          while ws < te
            while ws < te && raw.byte_at(ws) == 32_u8
              ws += 1
            end
            break if ws >= te
            we = ws
            while we < te && raw.byte_at(we) != 32_u8
              we += 1
            end
            word = raw[ws, we - ws]
            ww = @has_font ? @room_font.measure_slice(raw, ws, we, fsz) : (((we - ws) * fsz) // 2)
            if cur_line.bytesize == 0
              cur_line = word
              cur_w = ww
            elsif cur_w + space_w + ww <= limit_w
              cur_line = cur_line + " " + word
              cur_w += space_w + ww
            else
              out = first_out_line ? cur_line : (out + "\n" + cur_line)
              first_out_line = false
              cur_line = word
              cur_w = ww
            end
            ws = we
          end

          if cur_line.bytesize > 0
            out = first_out_line ? cur_line : (out + "\n" + cur_line)
            first_out_line = false
          end
        end

        break if le >= n
        ls = le + 1
      end
      out
    end

    private def split_double_newline_index(s : String) : Int32
      n = s.bytesize
      i = 0
      while i + 1 < n
        if s.byte_at(i) == 10_u8 && s.byte_at(i + 1) == 10_u8
          return i
        end
        i += 1
      end
      -1
    end

    def add_zone(
      uid : Int32,
      bg1_rel : String = "",
      bg2_rel : String = "",
      text : String = "",
      sfx_rel : String = "",
      rev_sfx_rel : String = "",
      fade_time : Float32 = 0.5_f32,
      x1 : Int32 = 180, y1 : Int32 = 110, w1 : Int32 = 280, h1 : Int32 = 220,
      x2 : Int32 = 180, y2 : Int32 = 110, w2 : Int32 = 280, h2 : Int32 = 220,
      tx : Int32 = 120, ty : Int32 = 180, tw : Int32 = 400, th : Int32 = 100,
      font_size : Int32 = 16,
      text_align : Int32 = 1,
      text_black : Bool = false,
    ) : Int32
      t1 = load_cached_texture(bg1_rel)
      t2 = load_cached_texture(bg2_rel)
      s1 = sfx_rel != "" ? Audio.load_sfx(asset_path(sfx_rel)) : Sound.new(0_u32)
      s2 = rev_sfx_rel != "" ? Audio.load_sfx(asset_path(rev_sfx_rel)) : Sound.new(0_u32)
      spd = fade_time > 0.05_f32 ? (1.0_f32 / fade_time) : 4.0_f32
      fsz = font_size.clamp(8, 64)

      has_b1 = t1.handle > 0_u32
      wrapped_full = text != "" ? wrap_single_block(text, fsz, tw) : ""
      ttl_part = ""
      bdy_part = ""
      if text_black && has_b1 && text != ""
        sep_i = split_double_newline_index(text)
        if sep_i > 0
          raw_ttl = text[0, sep_i]
          rest_i = sep_i + 2
          while rest_i < text.bytesize && text.byte_at(rest_i) == 10_u8
            rest_i += 1
          end
          raw_bdy = rest_i < text.bytesize ? text[rest_i, text.bytesize - rest_i] : ""
          ttl_part = wrap_single_block(raw_ttl, fsz, tw - 8)
          bdy_part = wrap_single_block(raw_bdy, fsz, tw)
        end
      end

      idx = @zones.size
      @zones << ZoneOverlay.new(
        uid,
        t1, has_b1,
        t2, t2.handle > 0_u32,
        wrapped_full, ttl_part, bdy_part, s1, s2, spd,
        x1, y1, w1, h1,
        x2, y2, w2, h2,
        tx, ty, tw, th,
        fsz,
        text_align.clamp(0, 2),
        text_black
      )
      idx
    end

    def set_zone_enabled(uid : Int32, enabled : Bool) : Nil
      i = 0
      while i < @zones.size
        z = @zones[i]
        if z.uid == uid
          z.enabled = enabled
          z.alpha = 0.0_f32 unless enabled
        end
        i += 1
      end
      nil
    end

    def add_footstep(vag_rel : String) : Nil
      return if vag_rel == ""
      @footsteps.add(asset_path(vag_rel))
      nil
    end

    def request_transition(target_room : Int32) : Nil
      @state.next_room = target_room.clamp(0, 31)
      nil
    end

    def interact_pressed? : Bool
      return false if @fps.locked
      key_ez = Citrine::Input::Keyboard.connected? && (
        Citrine::Input::Keyboard.key_pressed?(Citrine::Input::Keyboard::KEY_E) ||
        Citrine::Input::Keyboard.key_pressed?(Citrine::Input::Keyboard::KEY_Z)
      )
      Controls.interact_pressed? || @fps.mouse_lmb_just_pressed || key_ez
    end

    def show_room_card_down? : Bool
      mouse_rmb = Citrine::Input::Mouse.connected? && Citrine::Input::Mouse.button_down?(1)
      key_tab = Citrine::Input::Keyboard.connected? && Citrine::Input::Keyboard.key_down?(Citrine::Input::Keyboard::KEY_TAB)
      Controls.show_room_card_down? || mouse_rmb || key_tab
    end

    # Subclass extension hooks
    def update_room(dt : Float32) : Nil
    end

    def draw_3d_extra : Nil
    end

    def draw_2d_before_hud : Nil
    end

    def draw_2d_after_hud : Nil
    end

    def on_exit : Nil
    end

    def update(dt_raw : Float32) : Nil
      return if @state.paused

      dt = @state.dt > 0.0_f32 ? @state.dt : dt_raw
      dt = 0.016667_f32 if dt <= 0.0_f32
      dt = 0.05_f32 if dt > 0.05_f32

      @room_time += dt
      @frame_count += 1
      @state.room_frames = @frame_count

      Audio.master_volume = @state.master_volume_pct.clamp(0, 100).to_f32 * 0.01_f32
      @fps.look_sensitivity = @state.look_sensitivity.clamp(0.4_f32, 9.0_f32)

      if @music_armed && !@has_music
        @has_music = true
        Audio.play_music(asset_path(@music_file), loop: @music_loop)
      else
        Audio.update_stream_clock(dt)
      end
      @state.stream_seconds = Audio.stream_elapsed_seconds

      if @flash_alpha > 0.0_f32
        @flash_alpha -= dt * 2.85_f32
        @flash_alpha = 0.0_f32 if @flash_alpha < 0.0_f32
      end

      @fps.step(@world, dt)

      tour_val = @state.auto_tour
      if tour_val != 0
        if tour_val > 1
          @fps.yaw = @fps.yaw + 4.2_f32 * dt
          @fps.sync_camera!
        end
        tour_dwell = tour_val > 1 ? tour_val : 12
        if @frame_count >= tour_dwell && @state.next_room < 0
          if @room_id == 0
            @state.has_beef = true
            @state.has_chicken = true
            @state.has_veggie = true
          end
          request_transition((@room_id + 1) % 32)
        end
      end

      if @footsteps_enabled && @fps.footstep_triggered
        if !@footsteps.empty?
          @footsteps.play_next(@footstep_volume)
        else
          @state.play_footstep = true
        end
      end

      if @auto_hand_icon
        target_hand = @fps.focused_user_id >= 50 ? 235 : 0
        cur_hand = @state.hand_alpha
        if cur_hand < target_hand
          cur_hand = (cur_hand + (dt * 1200.0_f32).to_i32).clamp(0, target_hand)
        elsif cur_hand > target_hand
          cur_hand = (cur_hand - (dt * 1200.0_f32).to_i32).clamp(target_hand, 255)
        end
        @state.hand_alpha = cur_hand
      end

      zi = 0
      while zi < @zones.size
        z = @zones[zi]
        active = z.enabled && @world.trigger_active?(z.uid)
        if z.enabled && @world.trigger_entered?(z.uid) && z.sfx.valid?
          z.rev_sfx.stop if z.rev_sfx.valid?
          z.sfx.play
        elsif z.enabled && @world.trigger_exited?(z.uid) && z.rev_sfx.valid?
          z.sfx.stop if z.sfx.valid?
          z.rev_sfx.play
        end

        if active
          z.alpha = (z.alpha + z.fade_speed * dt).clamp(0.0_f32, 1.0_f32)
        else
          z.alpha = (z.alpha - z.fade_speed * dt).clamp(0.0_f32, 1.0_f32)
        end
        zi += 1
      end

      if @has_tc && !@state.hide_titlecard && show_room_card_down?
        @tc_peek_alpha = (@tc_peek_alpha + dt * 3.4_f32).clamp(0.0_f32, 1.0_f32)
      else
        @tc_peek_alpha = (@tc_peek_alpha - dt * 3.4_f32).clamp(0.0_f32, 1.0_f32)
      end

      if @exit_enabled && @room_time >= 0.35_f32 && @state.next_room < 0
        if @world.trigger_active?(1)
          request_transition(@next_room_id)
        end
      end

      @state.player_pos = @fps.position
      update_room(dt)
      nil
    end

    def draw : Nil
      Citrine.clear_background(@clear_color)
      Citrine.begin_mode_3d(@fps.camera)
      draw_3d_world_and_sprites
      draw_3d_extra
      Citrine.end_mode_3d
      draw_2d_before_hud
      draw_2d_overlays_and_hud(@rainbow_zones)
      draw_2d_after_hud
      nil
    end

    def draw_3d_world_and_sprites : Nil
      if @fog_enabled
        if @fog_height_mode
          GL.height_fog(true, @fog_color, @fog_start, @fog_end)
        else
          GL.fog(true, @fog_color, @fog_start, @fog_end)
        end
      end

      if @has_model
        Citrine.draw_model(@room_model, Vector3.zero, 1.0_f32, Color::White)
      end

      cam = @fps.camera
      si = 0
      while si < @sprites.size
        sp = @sprites[si]
        if sp.visible && sp.alpha > 0
          py = sp.pos.y
          if sp.bob_amp > 0.001_f32 && sp.bob_period > 0.05_f32
            cyc = (@room_time / sp.bob_period) + sp.phase
            cyc_i = cyc.to_i32
            frac = cyc - cyc_i.to_f32
            u = (cyc_i & 1) == 0 ? frac : (1.0_f32 - frac)
            eased = u * u * (3.0_f32 - 2.0_f32 * u)
            py += sp.bob_amp * eased
          end

          bmode = sp.mode == 0 ? Citrine::Billboard3D::BillboardMode::FixedWall : (sp.mode == 1 ? Citrine::Billboard3D::BillboardMode::FullView : Citrine::Billboard3D::BillboardMode::YLocked)
          tint = Color.new(255_u8, 255_u8, 255_u8, sp.alpha.to_u8)

          skip_fog = (@fog_enabled && si == @unfogged_sprite_idx)
          GL.fog_enabled(false) if skip_fog

          if sp.alpha < 250
            Citrine::Billboard3D.draw(
              cam, sp.tex, Vector3.new(sp.pos.x, py, sp.pos.z), sp.w, sp.h,
              mode: bmode, tint: tint, wall_yaw: sp.yaw,
              alpha_cutout: false, blend_mode: GL::BLEND_ALPHA, depth_write: false
            )
          else
            Citrine::Billboard3D.draw(
              cam, sp.tex, Vector3.new(sp.pos.x, py, sp.pos.z), sp.w, sp.h,
              mode: bmode, tint: tint, wall_yaw: sp.yaw,
              alpha_cutout: true
            )
          end

          GL.fog_enabled(true) if skip_fog
        end
        si += 1
      end
      nil
    end

    def draw_2d_overlays_and_hud(rainbow_text : Bool = false) : Nil
      zi = 0
      while zi < @zones.size
        z = @zones[zi]
        if z.alpha > 0.01_f32
          a_u8 = (z.alpha * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
          tint = Color.new(255_u8, 255_u8, 255_u8, a_u8)
          if z.has_bg1
            z.bg1.draw(z.x1, z.y1, width: z.w1, height: z.h1, tint: tint)
          end
          if z.has_bg2
            z.bg2.draw(z.x2, z.y2, width: z.w2, height: z.h2, tint: tint)
          end
          if z.text != ""
            draw_zone_text_formatted(z, a_u8, rainbow_text)
          end
        end
        zi += 1
      end

      if @has_tc && !@state.hide_titlecard
        auto_a = 0.0_f32
        if @room_time >= 0.25_f32 && @room_time < 1.25_f32
          auto_a = @room_time - 0.25_f32
        elsif @room_time >= 1.25_f32 && @room_time < 5.25_f32
          auto_a = 1.0_f32
        elsif @room_time >= 5.25_f32 && @room_time < 6.25_f32
          auto_a = 1.0_f32 - (@room_time - 5.25_f32)
        end
        eff_a = @tc_peek_alpha > auto_a ? @tc_peek_alpha : auto_a
        if eff_a > 0.01_f32
          ta = (eff_a * 245.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
          tw = @tc_tex.width > 0 ? @tc_tex.width : 256
          th = @tc_tex.height > 0 ? @tc_tex.height : 64
          dw = 256
          dh = ((dw * th) // tw).clamp(48, 160)
          @tc_tex.draw(640 - dw - 16, 16, width: dw, height: dh, tint: Color.new(255_u8, 255_u8, 255_u8, ta))
        end
      end

      if @flash_alpha > 0.01_f32
        fa = (@flash_alpha * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
        Citrine.draw_rectangle(0, 0, 640, 448, Color.new(255_u8, 255_u8, 255_u8, fa))
      end
      nil
    end

    private def draw_black_ink_with_paper_halo(text : String, ax : Int32, ay : Int32, fsz : Int32, alpha : UInt8, align : Int32, gap : Int32) : Nil
      halo_a = ((alpha.to_i32 * 210) // 255).clamp(0, 255).to_u8
      halo = Color.new(238_u8, 238_u8, 234_u8, halo_a)
      ink = Color.new(12_u8, 10_u8, 14_u8, alpha)
      @room_font.draw_aligned(text, ax - 1, ay, fsz, halo, align: align, extra_line_gap: gap)
      @room_font.draw_aligned(text, ax + 1, ay, fsz, halo, align: align, extra_line_gap: gap)
      @room_font.draw_aligned(text, ax, ay - 1, fsz, halo, align: align, extra_line_gap: gap)
      @room_font.draw_aligned(text, ax, ay + 1, fsz, halo, align: align, extra_line_gap: gap)
      @room_font.draw_aligned(text, ax, ay, fsz, ink, align: align, extra_line_gap: gap)
      nil
    end

    private def draw_light_text_with_outline(text : String, ax : Int32, ay : Int32, fsz : Int32, alpha : UInt8, align : Int32, gap : Int32) : Nil
      out_a = ((alpha.to_i32 * 235) // 255).clamp(0, 255).to_u8
      out_col = Color.new(12_u8, 8_u8, 14_u8, out_a)
      fg_col = Color.new(255_u8, 249_u8, 232_u8, alpha)
      @room_font.draw_aligned(text, ax - 1, ay, fsz, out_col, align: align, extra_line_gap: gap)
      @room_font.draw_aligned(text, ax + 1, ay, fsz, out_col, align: align, extra_line_gap: gap)
      @room_font.draw_aligned(text, ax, ay - 1, fsz, out_col, align: align, extra_line_gap: gap)
      @room_font.draw_aligned(text, ax, ay + 1, fsz, out_col, align: align, extra_line_gap: gap)
      @room_font.draw_aligned(text, ax + 1, ay + 1, fsz, out_col, align: align, extra_line_gap: gap)
      @room_font.draw_aligned(text, ax, ay, fsz, fg_col, align: align, extra_line_gap: gap)
      nil
    end

    private def draw_zone_text_formatted(z : ZoneOverlay, alpha : UInt8, rainbow : Bool) : Nil
      raw_lh = @has_font ? @room_font.scaled_line_height(z.font_size) : (z.font_size + 4)
      max_step = (z.font_size * 3) // 2
      eff_step = raw_lh > max_step ? max_step : (raw_lh + 2)
      eff_gap = eff_step - raw_lh

      # Dedicated index-card layout (`starting_room` notecards): center title in upper header band and body on ruled lines!
      if z.text_black && z.has_bg1 && z.title_text != ""
        cx = z.x1 + z.w1 // 2
        ttl_lines = @room_font.line_count(z.title_text)
        ttl_lines = 1 if ttl_lines < 1
        ttl_step = z.font_size + 4
        ttl_gap = ttl_step - raw_lh
        ttl_y = z.y1 + (ttl_lines > 1 ? 8 : 11)
        draw_black_ink_with_paper_halo(z.title_text, cx, ttl_y, z.font_size, alpha, TextAlign::Center, ttl_gap)

        if z.body_text != ""
          bdy_lines = @room_font.line_count(z.body_text)
          bdy_lines = 1 if bdy_lines < 1
          body_top = z.y1 + (ttl_lines > 1 ? 58 : 46)
          body_bot = z.y1 + z.h1 - 10
          avail_h = body_bot - body_top
          bdy_h = bdy_lines * eff_step
          bdy_y = avail_h > bdy_h ? (body_top + (avail_h - bdy_h) // 2 - 2) : body_top
          draw_black_ink_with_paper_halo(z.body_text, cx, bdy_y, z.font_size, alpha, TextAlign::Center, eff_gap)
        end
        return
      end

      nl_cnt = @room_font.line_count(z.text)
      nl_cnt = 1 if nl_cnt < 1
      est_h = (nl_cnt - 1) * eff_step + raw_lh
      draw_y = z.th > est_h ? (z.ty + (z.th - est_h) // 2) : z.ty
      anchor_x = if z.text_align == TextAlign::Center
                   z.tx + z.tw // 2
                 elsif z.text_align == TextAlign::Right
                   z.tx + z.tw
                 else
                   z.tx
                 end

      if @has_font
        if rainbow
          @room_font.draw_rainbow(z.text, anchor_x, draw_y, z.font_size, @room_time, alpha, align: z.text_align)
        elsif z.text_black
          draw_black_ink_with_paper_halo(z.text, anchor_x, draw_y, z.font_size, alpha, z.text_align, eff_gap)
        else
          draw_light_text_with_outline(z.text, anchor_x, draw_y, z.font_size, alpha, z.text_align, eff_gap)
        end
      else
        fg = z.text_black ? Color.new(12_u8, 10_u8, 10_u8, alpha) : Color.new(248_u8, 244_u8, 236_u8, alpha)
        @room_font.draw_aligned(z.text, anchor_x, draw_y, z.font_size, fg, align: z.text_align, extra_line_gap: 2)
      end
      nil
    end

    def exit : Nil
      on_exit
      Audio.stop_all_sounds
      Audio.stop_music if @has_music
      if @has_model
        Citrine.unload_model(@room_model)
        @has_model = false
      end
      @world.free!
      nil
    end
  end
end
