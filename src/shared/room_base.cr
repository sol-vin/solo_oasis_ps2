# Reusable Zero-Allocation 3D Room Base for All 32 `COV1` Overlays
# Handles:
# - `room.cbm` perspective-correct STQ model + `world.ccol` 3D collision & trigger world
# - `FPSController3D` physics, DualShock 2 + USB Keyboard/Mouse look & interaction
# - Room `tc.cbt` TitleCard HUD (0.25s delay -> 1.0s fade-in -> 4.0s hold -> 1.0s fade-out + 0.3s peek)
# - Room entry white `%Flash` fade-in (0.35s) & exit-wall trigger (`uid=1`) transition dispatch
# - Deduplicated 3D `SpriteProp` billboard pool (`FixedWall`, `FullView`, `YLocked`, cubic Y-bobbing)
# - 2D `ZoneOverlay` proximity fade cards (`bg1`, `bg2`, multi-line centered text, enter/exit `.vag` SFX)
# - Custom room `.vag` footsteps (or Host global footsteps via `IPC_PLAY_FOOTSTEP`)
# - Deterministic resource teardown in `shutdown!` (`unload_model`, `Texture#unload`, `Sound#unload`, `world.free!`)

require "citrine"
require "citrine/math"
require "citrine/draw3d"
require "citrine/gl"
require "citrine/audio"
require "citrine/billboard3d"
require "citrine/collision3d"
require "citrine/fps"
require "./ipc"

module SoloOasis
  class RoomBase
    MAX_SPRITES   = 16
    MAX_ZONES     =  8
    MAX_FOOTSTEPS =  4
    MAX_SHARED_TX = 16

    SPR_F_STRIDE = 9 # x, y, z, w, h, yaw, bob_amp, bob_period, phase
    SPR_I_STRIDE = 4 # tex_slot, mode, alpha, visible

    ZONE_F_STRIDE =  2 # alpha(0..1), fade_speed
    ZONE_I_STRIDE = 16 # uid, bg1, bg2, x1, y1, w1, h1, x2, y2, w2, h2, tx, ty, tw, th, flags

    getter room_id : Int32
    getter next_room_id : Int32
    getter dir_name : String
    getter ipc : Pointer(Int32)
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
    @fog_color : Color
    @fog_start : Float32
    @fog_end : Float32

    # Deduplicated texture table for sprites & zone overlays
    @tex_count : Int32
    @tex_handles : Pointer(UInt32)
    @tex_widths : Pointer(Int32)
    @tex_heights : Pointer(Int32)
    @tex_names : Array(String)

    # SoA Sprite Prop Pool
    @spr_count : Int32
    @spr_f32 : Pointer(Float32)
    @spr_i32 : Pointer(Int32)

    # Zone Overlay Pool
    @zone_count : Int32
    @zone_i32 : Pointer(Int32)
    @zone_sfx : Pointer(UInt32)
    @zone_rev_sfx : Pointer(UInt32)
    @zone_f32 : Pointer(Float32)
    @zone_texts : Array(String)

    # Custom Footsteps
    @fs_count : Int32
    @fs_handles : Pointer(UInt32)
    @fs_cursor : Int32

    @freed : Bool

    def initialize(
      @room_id : Int32,
      @dir_name : String,
      ipc_addr : UInt32,
      spawn_pos : Vector3,
      spawn_yaw : Float32 = -1.5707964_f32,
      @next_room_id : Int32 = -1,
      has_titlecard : Bool = true,
      music_file : String = "music.cas",
      @music_loop : Bool = true,
      extra_colliders : Int32 = 32,
    )
      @ipc = Pointer(Int32).new(ipc_addr.to_u64)
      if @next_room_id < 0
        @next_room_id = SoloOasisIPC.next_room_for(@room_id)
      end

      @room_time = 0.0_f32
      @frame_count = 0
      @clear_color = Color.new(6_u8, 6_u8, 8_u8, 255_u8)
      @exit_enabled = (@room_id != 0)
      @auto_hand_icon = true
      @footsteps_enabled = true
      @footstep_volume = 0.85_f32
      @unfogged_sprite_idx = -1
      @fog_enabled = false
      @fog_color = Color::Black
      @fog_start = 2.0_f32
      @fog_end = 20.0_f32
      @room_font = Font.default
      @has_font = false
      @flash_alpha = 1.0_f32
      @tc_peek_alpha = 0.0_f32
      @freed = false

      # Enforce crisp pixelated nearest-neighbor texture sampling across all 2D & 3D draws!
      GL.force_nearest_filter(true)

      # Sync master volume from persistent Host IPC
      vol_pct = @ipc[SoloOasisIPC::IPC_VOL_PCT]
      vol_pct = 85 if vol_pct <= 0 || vol_pct > 100
      Audio.reset_buses
      Audio.master_volume = vol_pct.to_f32 * 0.01_f32

      # Allocate compact SoA pools
      @tex_count = 0
      @tex_handles = Pointer(UInt32).malloc(MAX_SHARED_TX)
      @tex_widths = Pointer(Int32).malloc(MAX_SHARED_TX)
      @tex_heights = Pointer(Int32).malloc(MAX_SHARED_TX)
      @tex_names = Array(String).new(MAX_SHARED_TX)

      @spr_count = 0
      @spr_f32 = Pointer(Float32).malloc(MAX_SPRITES * SPR_F_STRIDE)
      @spr_i32 = Pointer(Int32).malloc(MAX_SPRITES * SPR_I_STRIDE)

      @zone_count = 0
      @zone_i32 = Pointer(Int32).malloc(MAX_ZONES * ZONE_I_STRIDE)
      @zone_sfx = Pointer(UInt32).malloc(MAX_ZONES)
      @zone_rev_sfx = Pointer(UInt32).malloc(MAX_ZONES)
      @zone_f32 = Pointer(Float32).malloc(MAX_ZONES * ZONE_F_STRIDE)
      @zone_texts = Array(String).new(MAX_ZONES)

      @fs_count = 0
      @fs_handles = Pointer(UInt32).malloc(MAX_FOOTSTEPS)
      @fs_cursor = 0

      # Load Room 3D Model, Binary Collision World, & FPS Controller
      cbm_path = asset_path("room.cbm")
      @room_model = Citrine.load_model(cbm_path)
      @has_model = (@room_model.handle > 0_u32)

      ccol_path = asset_path("world.ccol")
      @world = Citrine::Collision3D::CollisionWorld3D.load(ccol_path, extra_colliders)

      @fps = Citrine::FPS::FPSController3D.new(spawn_pos, spawn_yaw, 0.0_f32)
      sens_m = @ipc[SoloOasisIPC::IPC_SENS_MILLI]
      sens_m = 2650 if sens_m < 400 || sens_m > 9000
      @fps.look_sensitivity = sens_m.to_f32 * 0.001_f32
      @fps.sync_camera!

      # Load Room TitleCard (`tc.cbt`) inside overlay lifetime so GS VRAM bitmap diff is 100% exact
      if has_titlecard
        @tc_tex = Texture.load(asset_path("tc.cbt"))
        @has_tc = (@tc_tex.handle > 0_u32)
      else
        @tc_tex = Texture.new(0_u32, 0, 0)
        @has_tc = false
      end

      # Defer `.cas` optical stream startup until frame 1 of `step_common` (once LoadingScreen has finished
      # and `STATE_PLAYING` begins) so S.IRX never plays ahead of `.cseq` animation clocks during loading!
      @music_file = music_file
      @music_armed = false
      @has_music = false

      @ipc[SoloOasisIPC::IPC_CUR_ROOM] = @room_id
      @ipc[SoloOasisIPC::IPC_NEXT_ROOM] = -1
      @ipc[SoloOasisIPC::IPC_HAND_ALPHA] = 0
      @ipc[SoloOasisIPC::IPC_HIDE_TITLECARD] = 0
      @ipc[SoloOasisIPC::IPC_ROOM_FRAMES] = 0
      sync_telemetry_ipc!
    end

    def start_music! : Nil
      if @music_file != ""
        @music_armed = true
      end
      nil
    end

    def load_room_font!(nearest : Bool = true) : Nil
      return if @has_font
      @room_font = Font.load(asset_path("font.cbf"), true)
      @has_font = @room_font.loaded?
      nil
    end

    def enable_fog!(color : Color, start_dist : Float32, end_dist : Float32) : Nil
      @fog_enabled = true
      @fog_color = color
      @fog_start = start_dist
      @fog_end = end_dist
      nil
    end

    def asset_path(rel : String) : String
      "assets/rooms/#{@dir_name}/#{rel}"
    end

    def load_cached_tex_slot(rel : String) : Int32
      return -1 if rel == ""
      i = 0
      while i < @tex_count
        return i if @tex_names[i] == rel
        i += 1
      end
      return -1 if @tex_count >= MAX_SHARED_TX
      tex = Texture.load(asset_path(rel))
      return -1 if tex.handle == 0_u32
      slot = @tex_count
      @tex_handles[slot] = tex.handle
      @tex_widths[slot] = tex.width
      @tex_heights[slot] = tex.height
      @tex_names << rel
      @tex_count = slot + 1
      slot
    end

    def cached_texture(slot : Int32) : Texture
      return Texture.new(0_u32, 0, 0) if slot < 0 || slot >= @tex_count
      Texture.new(@tex_handles[slot], @tex_widths[slot], @tex_heights[slot])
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
      return -1 if @spr_count >= MAX_SPRITES
      tslot = load_cached_tex_slot(tex_rel)
      return -1 if tslot < 0
      idx = @spr_count
      fb = idx * SPR_F_STRIDE
      ib = idx * SPR_I_STRIDE
      @spr_f32[fb + 0] = x
      @spr_f32[fb + 1] = y
      @spr_f32[fb + 2] = z
      @spr_f32[fb + 3] = w
      @spr_f32[fb + 4] = h
      @spr_f32[fb + 5] = yaw
      @spr_f32[fb + 6] = bob_amp
      @spr_f32[fb + 7] = bob_period
      @spr_f32[fb + 8] = (idx.to_f32 * 0.37_f32)
      @spr_i32[ib + 0] = tslot
      @spr_i32[ib + 1] = mode
      @spr_i32[ib + 2] = alpha.clamp(0, 255)
      @spr_i32[ib + 3] = visible ? 1 : 0
      @spr_count = idx + 1
      idx
    end

    def set_sprite_visible(idx : Int32, vis : Bool) : Nil
      return if idx < 0 || idx >= @spr_count
      @spr_i32[idx * SPR_I_STRIDE + 3] = vis ? 1 : 0
      nil
    end

    def set_sprite_alpha(idx : Int32, alpha : Int32) : Nil
      return if idx < 0 || idx >= @spr_count
      @spr_i32[idx * SPR_I_STRIDE + 2] = alpha.clamp(0, 255)
      nil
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
      return -1 if @zone_count >= MAX_ZONES
      idx = @zone_count
      ib = idx * ZONE_I_STRIDE
      @zone_i32[ib + 0] = uid
      @zone_i32[ib + 1] = load_cached_tex_slot(bg1_rel)
      @zone_i32[ib + 2] = load_cached_tex_slot(bg2_rel)
      @zone_i32[ib + 3] = x1
      @zone_i32[ib + 4] = y1
      @zone_i32[ib + 5] = w1
      @zone_i32[ib + 6] = h1
      @zone_i32[ib + 7] = x2
      @zone_i32[ib + 8] = y2
      @zone_i32[ib + 9] = w2
      @zone_i32[ib + 10] = h2
      @zone_i32[ib + 11] = tx
      @zone_i32[ib + 12] = ty
      @zone_i32[ib + 13] = tw
      @zone_i32[ib + 14] = th
      flags = (font_size.clamp(8, 64) & 0xFF) | ((text_align.clamp(0, 2) & 0xFF) << 8)
      flags |= 0x10000 if text_black
      flags |= 0x20000 # enabled by default
      @zone_i32[ib + 15] = flags

      @zone_sfx[idx] = sfx_rel != "" ? Citrine.load_sound(asset_path(sfx_rel)) : 0_u32
      @zone_rev_sfx[idx] = rev_sfx_rel != "" ? Citrine.load_sound(asset_path(rev_sfx_rel)) : 0_u32
      @zone_f32[idx * ZONE_F_STRIDE + 0] = 0.0_f32
      @zone_f32[idx * ZONE_F_STRIDE + 1] = fade_time > 0.05_f32 ? (1.0_f32 / fade_time) : 4.0_f32
      @zone_texts << text
      @zone_count = idx + 1
      idx
    end

    def set_zone_enabled(uid : Int32, enabled : Bool) : Nil
      zi = 0
      while zi < @zone_count
        ib = zi * ZONE_I_STRIDE
        if @zone_i32[ib] == uid
          fl = @zone_i32[ib + 15]
          if enabled
            @zone_i32[ib + 15] = fl | 0x20000
          else
            @zone_i32[ib + 15] = fl & ~0x20000
            @zone_f32[zi * ZONE_F_STRIDE + 0] = 0.0_f32
          end
        end
        zi += 1
      end
      nil
    end

    def add_footstep(vag_rel : String) : Nil
      return if @fs_count >= MAX_FOOTSTEPS || vag_rel == ""
      h = Citrine.load_sound(asset_path(vag_rel))
      if h > 0_u32
        @fs_handles[@fs_count] = h
        @fs_count += 1
      end
      nil
    end

    def request_transition(target_room : Int32) : Nil
      @ipc[SoloOasisIPC::IPC_NEXT_ROOM] = target_room.clamp(0, 31)
      nil
    end

    # Reads frame dt from Host IPC (falling back to `Citrine.get_delta_time`) and steps common systems.
    def step_common : Float32
      return 0.0_f32 if @ipc[SoloOasisIPC::IPC_PAUSED] != 0

      dt_us = @ipc[SoloOasisIPC::IPC_DT_MICRO]
      dt = dt_us > 0 ? (dt_us.to_f32 * 0.000001_f32) : Citrine.get_delta_time
      dt = 0.016667_f32 if dt <= 0.0_f32
      dt = 0.05_f32 if dt > 0.05_f32

      @room_time += dt
      @frame_count += 1
      @ipc[SoloOasisIPC::IPC_ROOM_FRAMES] = @frame_count

      # Live volume & look sensitivity sync from Host PauseMenu Options
      vol_pct = @ipc[SoloOasisIPC::IPC_VOL_PCT]
      if vol_pct >= 0 && vol_pct <= 100
        Audio.master_volume = vol_pct.to_f32 * 0.01_f32
      end
      sens_m = @ipc[SoloOasisIPC::IPC_SENS_MILLI]
      if sens_m >= 400 && sens_m <= 9000
        @fps.look_sensitivity = sens_m.to_f32 * 0.001_f32
      end

      if @music_armed && !@has_music
        @has_music = true
        Audio.play_music(asset_path(@music_file), loop: @music_loop)
      else
        Audio.update_stream_clock(dt)
      end
      @ipc[SoloOasisIPC::IPC_STREAM_MS] = (Audio.stream_elapsed_seconds * 1000.0_f32).to_i32

      if @flash_alpha > 0.0_f32
        @flash_alpha -= dt * 2.85_f32
        @flash_alpha = 0.0_f32 if @flash_alpha < 0.0_f32
      end

      # Step 3D character physics, world collision, triggers, and interact cast
      @fps.step(@world, dt)

      # Automated PCSX2 soak & 360-degree hardware profiling tour driver:
      # - `IPC_AUTO_TOUR == 1`: fast 12-frame CI soak dwell
      # - `IPC_AUTO_TOUR > 1`: dwells `IPC_AUTO_TOUR` frames while panning 360 degrees for full-frustum profiling!
      tour_val = @ipc[SoloOasisIPC::IPC_AUTO_TOUR]
      if tour_val != 0
        if tour_val > 1
          @fps.yaw = @fps.yaw + 4.2_f32 * dt
          @fps.sync_camera!
        end
        tour_dwell = tour_val > 1 ? tour_val : 12
        if @frame_count >= tour_dwell && @ipc[SoloOasisIPC::IPC_NEXT_ROOM] < 0
          nxt = (@room_id + 1) % 32
          if @room_id == 0
            @ipc[SoloOasisIPC::IPC_HAS_BEEF] = 1
            @ipc[SoloOasisIPC::IPC_HAS_CHICKEN] = 1
            @ipc[SoloOasisIPC::IPC_HAS_VEGGIE] = 1
          end
          request_transition(nxt)
        end
      end

      # Footstep SFX dispatch
      if @footsteps_enabled && @fps.footstep_triggered
        if @fs_count > 0
          h = @fs_handles[@fs_cursor]
          @fs_cursor = (@fs_cursor + 1) % @fs_count
          eff_v = Audio.compute_effective_volume(Audio::Bus::SFX, @footstep_volume)
          Citrine.set_sound_volume(h, eff_v)
          Citrine.play_sound(h)
        else
          @ipc[SoloOasisIPC::IPC_PLAY_FOOTSTEP] = 1
        end
      end

      # Center HandIcon focus alpha
      if @auto_hand_icon
        target_hand = @fps.focused_user_id >= 50 ? 235 : 0
        cur_hand = @ipc[SoloOasisIPC::IPC_HAND_ALPHA]
        if cur_hand < target_hand
          cur_hand = (cur_hand + (dt * 1200.0_f32).to_i32).clamp(0, target_hand)
        elsif cur_hand > target_hand
          cur_hand = (cur_hand - (dt * 1200.0_f32).to_i32).clamp(target_hand, 255)
        end
        @ipc[SoloOasisIPC::IPC_HAND_ALPHA] = cur_hand
      end

      # Step Proximity Zone Overlays & Enter/Exit SFX
      zi = 0
      while zi < @zone_count
        ib = zi * ZONE_I_STRIDE
        uid = @zone_i32[ib]
        z_enabled = (@zone_i32[ib + 15] & 0x20000) != 0
        active = z_enabled && @world.trigger_active?(uid)
        if z_enabled && @world.trigger_entered?(uid) && @zone_sfx[zi] > 0_u32
          Citrine.stop_sound(@zone_rev_sfx[zi]) if @zone_rev_sfx[zi] > 0_u32
          eff_v = Audio.compute_effective_volume(Audio::Bus::SFX, 1.0_f32)
          Citrine.set_sound_volume(@zone_sfx[zi], eff_v)
          Citrine.play_sound(@zone_sfx[zi])
        elsif z_enabled && @world.trigger_exited?(uid) && @zone_rev_sfx[zi] > 0_u32
          Citrine.stop_sound(@zone_sfx[zi]) if @zone_sfx[zi] > 0_u32
          eff_v = Audio.compute_effective_volume(Audio::Bus::SFX, 1.0_f32)
          Citrine.set_sound_volume(@zone_rev_sfx[zi], eff_v)
          Citrine.play_sound(@zone_rev_sfx[zi])
        end

        zb = zi * ZONE_F_STRIDE
        cur_a = @zone_f32[zb + 0]
        spd = @zone_f32[zb + 1]
        if active
          cur_a += spd * dt
          cur_a = 1.0_f32 if cur_a > 1.0_f32
        else
          cur_a -= spd * dt
          cur_a = 0.0_f32 if cur_a < 0.0_f32
        end
        @zone_f32[zb + 0] = cur_a
        zi += 1
      end

      # TitleCard secondary-interact peek alpha (`Circle` / `Square` / `L1` / `RMB`)
      if @has_tc && @ipc[SoloOasisIPC::IPC_HIDE_TITLECARD] == 0 && @fps.secondary_interact_down?
        @tc_peek_alpha += dt * 3.4_f32
        @tc_peek_alpha = 1.0_f32 if @tc_peek_alpha > 1.0_f32
      else
        @tc_peek_alpha -= dt * 3.4_f32
        @tc_peek_alpha = 0.0_f32 if @tc_peek_alpha < 0.0_f32
      end

      # Outer Exit Wall Trigger (`uid = 1`, armed after 0.35s so spawn near edge never misfires)
      if @exit_enabled && @room_time >= 0.35_f32 && @ipc[SoloOasisIPC::IPC_NEXT_ROOM] < 0
        if @world.trigger_active?(1)
          request_transition(@next_room_id)
        end
      end

      sync_telemetry_ipc!
      dt
    end

    # Renders static 3D room model + standard 3D sprite props inside an active `begin_mode_3d..end_mode_3d` pass.
    def draw_3d_world_and_sprites : Nil
      if @fog_enabled
        GL.fog(true, @fog_color, @fog_start, @fog_end)
      end

      if @has_model
        Citrine.draw_model(@room_model, Vector3.zero, 1.0_f32, Color::White)
      end

      cam = @fps.camera
      si = 0
      while si < @spr_count
        ib = si * SPR_I_STRIDE
        if @spr_i32[ib + 3] != 0
          alpha = @spr_i32[ib + 2]
          if alpha > 0
            fb = si * SPR_F_STRIDE
            tex = cached_texture(@spr_i32[ib + 0])
            px = @spr_f32[fb + 0]
            py = @spr_f32[fb + 1]
            pz = @spr_f32[fb + 2]
            ww = @spr_f32[fb + 3]
            wh = @spr_f32[fb + 4]
            yaw = @spr_f32[fb + 5]
            b_amp = @spr_f32[fb + 6]
            b_per = @spr_f32[fb + 7]
            if b_amp > 0.001_f32 && b_per > 0.05_f32
              # Smooth cubic-eased ping-pong Y bobbing matching Godot Tween.TRANS_CUBIC
              cyc = (@room_time / b_per) + @spr_f32[fb + 8]
              cyc_i = cyc.to_i32
              frac = cyc - cyc_i.to_f32
              u = (cyc_i & 1) == 0 ? frac : (1.0_f32 - frac)
              eased = u * u * (3.0_f32 - 2.0_f32 * u)
              py += b_amp * eased
            end

            m_int = @spr_i32[ib + 1]
            bmode = m_int == 0 ? Citrine::Billboard3D::BillboardMode::FixedWall : (m_int == 1 ? Citrine::Billboard3D::BillboardMode::FullView : Citrine::Billboard3D::BillboardMode::YLocked)
            tint = Color.new(255_u8, 255_u8, 255_u8, alpha.to_u8)

            skip_fog = (@fog_enabled && si == @unfogged_sprite_idx)
            GL.fog_enabled(false) if skip_fog

            if alpha < 250
              Citrine::Billboard3D.draw(
                cam, tex, Vector3.new(px, py, pz), ww, wh,
                mode: bmode, tint: tint, wall_yaw: yaw,
                alpha_cutout: false, blend_mode: GL::BLEND_ALPHA, depth_write: false
              )
            else
              Citrine::Billboard3D.draw(
                cam, tex, Vector3.new(px, py, pz), ww, wh,
                mode: bmode, tint: tint, wall_yaw: yaw,
                alpha_cutout: true
              )
            end

            GL.fog_enabled(true) if skip_fog
          end
        end
        si += 1
      end
      nil
    end

    # Renders 2D Proximity Zone Overlays, TitleCard HUD, and Room-Entry White Flash.
    def draw_2d_overlays_and_hud(rainbow_text : Bool = false) : Nil
      # 1. Proximity Zone Overlays
      zi = 0
      while zi < @zone_count
        a_f = @zone_f32[zi * ZONE_F_STRIDE + 0]
        if a_f > 0.01_f32
          ib = zi * ZONE_I_STRIDE
          a_u8 = (a_f * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
          tint = Color.new(255_u8, 255_u8, 255_u8, a_u8)
          if @zone_i32[ib + 1] >= 0
            t1 = cached_texture(@zone_i32[ib + 1])
            if t1.handle > 0_u32
              t1.draw(@zone_i32[ib + 3], @zone_i32[ib + 4], width: @zone_i32[ib + 5], height: @zone_i32[ib + 6], tint: tint)
            end
          end
          if @zone_i32[ib + 2] >= 0
            t2 = cached_texture(@zone_i32[ib + 2])
            if t2.handle > 0_u32
              t2.draw(@zone_i32[ib + 7], @zone_i32[ib + 8], width: @zone_i32[ib + 9], height: @zone_i32[ib + 10], tint: tint)
            end
          end

          txt = @zone_texts[zi]
          if txt != ""
            draw_zone_text_formatted(txt, ib, a_u8, rainbow_text)
          end
        end
        zi += 1
      end

      # 2. TitleCard HUD (`0.25s` delay -> `1.0s` fade-in -> `4.0s` hold -> `1.0s` fade-out, OR `secondary_interact` peek)
      if @has_tc && @ipc[SoloOasisIPC::IPC_HIDE_TITLECARD] == 0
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
          # Top-right aspect-preserved TitleCard matching Godot anchor_left=1.0, anchor_right=1.0
          tw = @tc_tex.width > 0 ? @tc_tex.width : 256
          th = @tc_tex.height > 0 ? @tc_tex.height : 64
          dw = 256
          dh = ((dw * th) // tw).clamp(48, 160)
          @tc_tex.draw(640 - dw - 16, 16, width: dw, height: dh, tint: Color.new(255_u8, 255_u8, 255_u8, ta))
        end
      end

      # 3. White Room-Entry `%Flash` Fade-In
      if @flash_alpha > 0.01_f32
        fa = (@flash_alpha * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
        Citrine.draw_rectangle(0, 0, 640, 448, Color.new(255_u8, 255_u8, 255_u8, fa))
      end
      nil
    end

    private def draw_zone_text_formatted(txt : String, ib : Int32, alpha : UInt8, rainbow : Bool) : Nil
      tx = @zone_i32[ib + 11]
      ty = @zone_i32[ib + 12]
      tw = @zone_i32[ib + 13]
      th = @zone_i32[ib + 14]
      flags = @zone_i32[ib + 15]
      fsize = flags & 0xFF
      talign = (flags >> 8) & 0xFF
      tblack = (flags & 0x10000) != 0

      nl_cnt = 1
      bi = 0
      while bi < txt.bytesize
        nl_cnt += 1 if txt.byte_at(bi) == 0x0A_u8
        bi += 1
      end
      est_h = nl_cnt * (fsize + 4)
      draw_y = th > est_h ? (ty + (th - est_h) // 2) : ty
      anchor_x = if talign == 1
                   tx + tw // 2
                 elsif talign == 2
                   tx + tw
                 else
                   tx
                 end

      if @has_font
        if rainbow
          @room_font.draw_rainbow(txt, anchor_x, draw_y, fsize, @room_time, alpha, align: talign)
        elsif tblack
          @room_font.draw_aligned(txt, anchor_x, draw_y, fsize, Color.new(12_u8, 10_u8, 10_u8, alpha), align: talign, extra_line_gap: 3)
        else
          @room_font.draw_aligned(txt, anchor_x + 1, draw_y + 1, fsize, Color.new(0_u8, 0_u8, 0_u8, alpha), align: talign, extra_line_gap: 3)
          @room_font.draw_aligned(txt, anchor_x, draw_y, fsize, Color.new(250_u8, 248_u8, 244_u8, alpha), align: talign, extra_line_gap: 3)
        end
      else
        fg = tblack ? Color.new(12_u8, 10_u8, 10_u8, alpha) : Color.new(248_u8, 244_u8, 236_u8, alpha)
        @room_font.draw_aligned(txt, anchor_x, draw_y, fsize, fg, align: talign, extra_line_gap: 3)
      end
      nil
    end

    def standard_draw : Nil
      Citrine.clear_background(@clear_color)
      Citrine.begin_mode_3d(@fps.camera)
      draw_3d_world_and_sprites
      Citrine.end_mode_3d
      draw_2d_overlays_and_hud
      nil
    end

    private def sync_telemetry_ipc! : Nil
      pos = @fps.position
      @ipc[SoloOasisIPC::IPC_PLAYER_X_MM] = (pos.x * 1000.0_f32).to_i32
      @ipc[SoloOasisIPC::IPC_PLAYER_Y_MM] = (pos.y * 1000.0_f32).to_i32
      @ipc[SoloOasisIPC::IPC_PLAYER_Z_MM] = (pos.z * 1000.0_f32).to_i32
      nil
    end

    def shutdown! : Nil
      return if @freed
      @freed = true

      Audio.stop_music if @has_music

      if @has_tc && @tc_tex.handle > 0_u32
        @tc_tex.unload
        @tc_tex = Texture.new(0_u32, 0, 0)
        @has_tc = false
      end

      if @has_font
        @room_font.unload
        @room_font = Font.default
        @has_font = false
      end

      i = 0
      while i < @tex_count
        Citrine.unload_texture(@tex_handles[i]) if @tex_handles[i] > 0_u32
        i += 1
      end
      @tex_count = 0

      zi = 0
      while zi < @zone_count
        Citrine.unload_sound(@zone_sfx[zi]) if @zone_sfx[zi] > 0_u32
        Citrine.unload_sound(@zone_rev_sfx[zi]) if @zone_rev_sfx[zi] > 0_u32
        zi += 1
      end
      @zone_count = 0

      fi = 0
      while fi < @fs_count
        Citrine.unload_sound(@fs_handles[fi]) if @fs_handles[fi] > 0_u32
        fi += 1
      end
      @fs_count = 0

      if @has_model
        Citrine.unload_model(@room_model)
        @has_model = false
      end

      @world.free!

      GC.free(@tex_handles.as(Void*))
      GC.free(@tex_widths.as(Void*))
      GC.free(@tex_heights.as(Void*))
      GC.free(@spr_f32.as(Void*))
      GC.free(@spr_i32.as(Void*))
      GC.free(@zone_i32.as(Void*))
      GC.free(@zone_sfx.as(Void*))
      GC.free(@zone_rev_sfx.as(Void*))
      GC.free(@zone_f32.as(Void*))
      GC.free(@fs_handles.as(Void*))
      nil
    end
  end
end
