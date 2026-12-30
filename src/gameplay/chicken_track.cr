# Custom PS2 Gameplay Controllers for Chicken Track (`R10..R20`)
# 100% GC-managed idiomatic Crystal using classes, structs, Array(T), SpriteSheet, and SoundGroup.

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
  # R10: a_sunday_drive — Car Dashboard HUD & Interactive Dual Horn
  # ---------------------------------------------------------------------------
  class SundayDriveLogic
    @base : RoomBase
    @car_tex : Texture
    @horns : Citrine::Audio::SoundGroup

    def initialize(@base : RoomBase)
      @base.fps.footstep_interval = 3.0_f32
      @base.footstep_volume = 0.55_f32
      @car_tex = Texture.load(@base.asset_path("car.cbt"))
      @horns = Citrine::Audio::SoundGroup.load([
        @base.asset_path("horn0.vag"),
        @base.asset_path("horn1.vag"),
      ], Audio::Bus::SFX)
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      if @base.interact_pressed?
        @horns.play_next
      end
      nil
    end

    def draw_2d_extra : Nil
      if @car_tex.valid?
        bob = (Math.sin(@base.room_time * 9.0_f32).to_f32 * 1.5_f32).to_i32
        sy = (2 - bob).clamp(0, 4)
        @car_tex.draw(
          0, 0, width: 640, height: 448,
          src: Rect.new(0.0_f32, sy.to_f32, @car_tex.width.to_f32, (@car_tex.height - 4).to_f32)
        )
      end
      nil
    end

    def on_exit : Nil
    end
  end

  # ---------------------------------------------------------------------------
  # R11: always_listening — Atmospheric 3D Particle Field
  # ---------------------------------------------------------------------------
  class AlwaysListeningLogic
    @base : RoomBase
    @part_tex : Texture
    @emitter : Citrine::Particles3D::ParticleEmitter3D

    def initialize(@base : RoomBase)
      @part_tex = Texture.load(@base.asset_path("part.cbt"))
      @emitter = Citrine::Particles3D::ParticleEmitter3D.new(
        capacity: 112,
        origin: Vector3.new(0.0_f32, 7.88_f32, 0.0_f32),
        shape: Citrine::Particles3D::EmissionShape::Box,
        box_extents: Vector3.new(11.5_f32, 1.0_f32, 11.5_f32),
        velocity_base: Vector3.new(0.0_f32, -0.22_f32, 0.0_f32),
        velocity_spread: Vector3.new(0.08_f32, 0.06_f32, 0.08_f32),
        gravity: Vector3.new(0.0_f32, -0.5_f32, 0.0_f32),
        spawn_rate: 14.0_f32,
        lifetime_min: 7.5_f32,
        lifetime_max: 10.0_f32,
        size_start: 0.22_f32,
        size_end: 0.20_f32,
        aspect_ratio: 3.0_f32,
        color_start: Color::White,
        color_end: Color.new(255_u8, 255_u8, 255_u8, 40_u8),
        texture: @part_tex,
        additive: false,
        nearest_filter: true
      )
      @emitter.prewarm(8.5_f32, 0.25_f32)
    end

    def step(dt : Float32) : Nil
      @emitter.step(dt) if dt > 0.0_f32
      nil
    end

    def draw_3d_extra : Nil
      @emitter.draw(@base.fps.camera)
      nil
    end

    def on_exit : Nil
      @emitter.free!
    end
  end

  # ---------------------------------------------------------------------------
  # R12: skull — 4-State Lip-Synced Quest Machine (`att/give/chk/done`) & Hidden Vape
  # ---------------------------------------------------------------------------
  class SkullLogic
    @base : RoomBase
    @sk_bg : Texture
    @sk_face : Texture
    @sk_reg : Texture
    @sk_trg : Texture
    @sk_hap : Texture
    @sk_mth : Texture
    @brain_tex : Texture
    @vape_tex : Texture

    @seq : SequencePlayer
    @mouth_track : Int32
    @state : Int32
    @has_vape : Bool
    @vape_pos : Vector3
    @mouth_y : Float32

    def initialize(@base : RoomBase, @vape_pos : Vector3)
      @sk_bg = Texture.load(@base.asset_path("sk_bg.cbt"))
      @sk_face = Texture.load(@base.asset_path("sk_face.cbt"))
      @sk_reg = Texture.load(@base.asset_path("sk_reg.cbt"))
      @sk_trg = Texture.load(@base.asset_path("sk_trg.cbt"))
      @sk_hap = Texture.load(@base.asset_path("sk_hap.cbt"))
      @sk_mth = Texture.load(@base.asset_path("sk_mth.cbt"))
      @brain_tex = Texture.load(@base.asset_path("brain.cbt"))
      @vape_tex = Texture.load(@base.asset_path("vape.cbt"))

      @seq = SequencePlayer.new
      @mouth_track = -1
      @state = -1
      @has_vape = false
      @mouth_y = 0.0_f32
      enter_state!(0)
    end

    private def enter_state!(new_state : Int32) : Nil
      return if @state == new_state
      @state = new_state
      cas_fn = case new_state
               when 0 then "att.cas"
               when 1 then "give.cas"
               when 2 then "chk.cas"
               else        "done.cas"
               end
      cseq_fn = case new_state
                when 0 then "att.cseq"
                when 1 then "give.cseq"
                when 2 then "chk.cseq"
                else        "done.cseq"
                end
      loop_flag = (new_state != 1)
      Audio.stop_music
      @seq.load_from_file(@base.asset_path(cseq_fn))
      @mouth_track = @seq.find_track("mouth:y")
      Audio.play_music(@base.asset_path(cas_fn), loop: loop_flag)
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32

      t_stream = Audio.stream_elapsed_seconds
      target_my = (@seq.loaded && @mouth_track >= 0) ? @seq.sample_float(@mouth_track, t_stream, 0.0_f32) : 0.0_f32
      lerp_k = (30.0_f32 * dt).clamp(0.0_f32, 1.0_f32)
      @mouth_y += (target_my - @mouth_y) * lerp_k

      if !@has_vape && @base.fps.focused_user_id == 50 && @base.interact_pressed?
        @has_vape = true
        cidx = @base.fps.focused_collider_index
        @base.world.set_collider_enabled(cidx, false) if cidx >= 0
      end

      if @base.room_time >= 1.0_f32
        in_quest_zone = @base.world.trigger_active?(10)
        if @state == 0 && in_quest_zone
          enter_state!(1)
        elsif @state == 1
          if @has_vape && in_quest_zone
            enter_state!(3)
          elsif @seq.duration > 1.0_f32 && t_stream >= (@seq.duration - 0.15_f32)
            enter_state!(2)
          end
        elsif @state == 2 && @has_vape && in_quest_zone
          enter_state!(3)
        end
      end
      nil
    end

    def draw_3d_extra : Nil
      cam = @base.fps.camera

      if !@has_vape && @vape_tex.valid?
        bob = Math.sin(@base.room_time * 3.2_f32).to_f32 * 0.06_f32
        Citrine::Billboard3D.draw(
          cam, @vape_tex,
          Vector3.new(@vape_pos.x, @vape_pos.y + bob, @vape_pos.z),
          0.96_f32, 0.934_f32,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          alpha_cutout: true,
          nearest_filter: true
        )
      end

      cy = -22.737467_f32
      sw = 2.00_f32
      sh = 3.50_f32
      ppos = @base.fps.position
      dx = ppos.x
      dz = ppos.z
      d_xz = Math.sqrt(dx * dx + dz * dz).to_f32
      nx = d_xz > 0.05_f32 ? (dx / d_xz) : 1.0_f32
      nz = d_xz > 0.05_f32 ? (dz / d_xz) : 0.0_f32
      step = 0.018_f32

      if @sk_bg.valid?
        Citrine::Billboard3D.draw(
          cam, @sk_bg, Vector3.new(0.0_f32, cy, 0.0_f32), sw, sh,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      eyes_tex = if @state == 3
                   @sk_hap
                 elsif @state == 1 || @state == 2
                   @sk_trg
                 else
                   @sk_reg
                 end
      if eyes_tex.valid?
        Citrine::Billboard3D.draw(
          cam, eyes_tex, Vector3.new(nx * step, cy, nz * step), sw, sh,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      if @sk_mth.valid?
        Citrine::Billboard3D.draw(
          cam, @sk_mth, Vector3.new(nx * (step * 2.0_f32), cy + @mouth_y, nz * (step * 2.0_f32)), sw, sh,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      if @brain_tex.valid?
        bf = (@base.room_time * 5.0_f32).to_i32 % 7
        Citrine::Billboard3D.draw_frame(
          cam, @brain_tex, Vector3.new(nx * (step * 3.0_f32), cy, nz * (step * 3.0_f32)), sw, sh,
          4, 2, bf,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      if @sk_face.valid?
        Citrine::Billboard3D.draw(
          cam, @sk_face, Vector3.new(nx * (step * 4.0_f32), cy, nz * (step * 4.0_f32)), sw, sh,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end
      nil
    end

    def draw_2d_extra : Nil
      if @has_vape && @state != 3
        Citrine.draw_text("VAPE ACQUIRED - RETURN TO SKULL", 198, 412, 14, Color.new(135_u8, 245_u8, 175_u8, 235_u8))
      end
      nil
    end

    def on_exit : Nil
    end
  end

  # ---------------------------------------------------------------------------
  # R13: crystal — 3D Crystal Logo Only + 2D Proximity Popup with 12 Invertible Windows
  # ---------------------------------------------------------------------------
  class CrystalLogic
    NUM_ITEMS = 12

    @base : RoomBase
    @shards_n : Texture
    @shards_i : Texture
    @win_n : Array(SpriteSheet)
    @win_i : Array(SpriteSheet)
    @win_inv : Array(Bool)
    @keys : Citrine::Audio::SoundGroup
    @popup_alpha : Float32
    @rng : Random

    def initialize(@base : RoomBase)
      @base.auto_hand_icon = false
      @shards_n = Texture.load(@base.asset_path("shards.cbt"))
      @shards_i = Texture.load(@base.asset_path("shards_i.cbt"))
      @win_n = [
        SpriteSheet.load(@base.asset_path("win1.cbt"), 4, 3),
        SpriteSheet.load(@base.asset_path("win2.cbt"), 3, 3),
        SpriteSheet.load(@base.asset_path("win3.cbt"), 3, 3),
      ]
      @win_i = [
        SpriteSheet.load(@base.asset_path("win1_i.cbt"), 4, 3),
        SpriteSheet.load(@base.asset_path("win2_i.cbt"), 3, 3),
        SpriteSheet.load(@base.asset_path("win3_i.cbt"), 3, 3),
      ]
      @win_inv = Array(Bool).new(NUM_ITEMS, false)
      @keys = Citrine::Audio::SoundGroup.load([
        @base.asset_path("key0.vag"),
        @base.asset_path("key1.vag"),
        @base.asset_path("key2.vag"),
        @base.asset_path("key3.vag"),
      ], Audio::Bus::SFX)
      @popup_alpha = 0.0_f32
      @rng = Random.new(0x42957A11)
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      in_zone = @base.world.trigger_active?(10)
      @base.state.hand_alpha = 0
      if in_zone
        @popup_alpha = (@popup_alpha + dt * 2.0_f32).clamp(0.0_f32, 1.0_f32)
        if @base.interact_pressed?
          slot = @rng.rand(NUM_ITEMS)
          @win_inv[slot] = !@win_inv[slot]
          @keys.play_random
        end
      else
        @popup_alpha = (@popup_alpha - dt * 2.0_f32).clamp(0.0_f32, 1.0_f32)
      end
      nil
    end

    private def draw_anim_window(slot : Int32, kind : Int32, x : Int32, y : Int32, w : Int32, h : Int32, tint : Color) : Nil
      sheet = @win_inv[slot] ? @win_i[kind] : @win_n[kind]
      return unless sheet.valid?
      nframes = kind == 0 ? 11 : 9
      fr = ((@base.room_time * 10.0_f32).to_i32 + slot * 2) % nframes
      sheet.draw(fr, x, y, width: w, height: h, tint: tint)
      nil
    end

    def draw_2d_extra : Nil
      return if @popup_alpha <= 0.01_f32
      a = (@popup_alpha * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
      tint = Color.new(255_u8, 255_u8, 255_u8, a)

      draw_anim_window(0, 1, 112, 149, 94, 118, tint)
      draw_anim_window(1, 1, 215, 247, 94, 118, tint)
      draw_anim_window(2, 2, 187, 71, 227, 98, tint)
      draw_anim_window(3, 2, 267, 272, 227, 98, tint)
      draw_anim_window(4, 0, 170, 245, 53, 76, tint)
      draw_anim_window(5, 0, 354, 194, 53, 76, tint)
      draw_anim_window(6, 1, 446, 137, 94, 118, tint)
      draw_anim_window(7, 1, 384, 166, 94, 118, tint)
      draw_anim_window(8, 1, 261, 184, 94, 118, tint)
      draw_anim_window(9, 0, 407, 83, 53, 76, tint)
      draw_anim_window(10, 0, 199, 180, 53, 76, tint)

      stex = @win_inv[11] ? @shards_i : @shards_n
      stex.draw(142, 201, width: 356, height: 46, tint: tint) if stex.valid?
      nil
    end

    def on_exit : Nil
    end
  end

  # ---------------------------------------------------------------------------
  # R14: ghost_room — Proximity Ghost Alpha Fade-Out / Fade-In
  # ---------------------------------------------------------------------------
  class GhostRoomLogic
    @base : RoomBase
    @ghost_alpha : Float32

    def initialize(@base : RoomBase)
      @ghost_alpha = 1.0_f32
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      if @base.world.trigger_active?(10)
        @ghost_alpha = (@ghost_alpha - dt * 2.0_f32).clamp(0.0_f32, 1.0_f32)
      else
        @ghost_alpha = (@ghost_alpha + dt * 2.0_f32).clamp(0.0_f32, 1.0_f32)
      end
      @base.set_sprite_alpha(0, (@ghost_alpha * 255.0_f32).to_i32)
      nil
    end

    def on_exit : Nil
    end
  end

  # ---------------------------------------------------------------------------
  # R16 (`architect`) & R18 (`bathroom`) — Sliding Hand HUD & Preloaded Repeating Voiceover
  # ---------------------------------------------------------------------------
  class HandVoiceRoomLogic
    @base : RoomBase
    @hand_tex : Texture
    @vos : Citrine::Audio::SoundGroup
    @repeat_delay : Float32
    @vo_playing_rem : Float32
    @wait_rem : Float32
    @slide_t : Float32

    def initialize(@base : RoomBase, vo_count : Int32, @repeat_delay : Float32 = 3.5_f32)
      @hand_tex = Texture.load(@base.asset_path("hand.cbt"))
      @vos = Citrine::Audio::SoundGroup.new(Audio::Bus::Voice)
      cnt = vo_count.clamp(1, 16)
      i = 0
      while i < cnt
        @vos.add(@base.asset_path("vo#{i}.vag"))
        i += 1
      end
      @vo_playing_rem = 0.0_f32
      @wait_rem = 0.0_f32
      @slide_t = 0.0_f32
    end

    private def trigger_random_vo! : Nil
      dur = @vos.play_random
      @vo_playing_rem = dur > 0.2_f32 ? dur : 3.5_f32
      @wait_rem = @repeat_delay
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @vo_playing_rem -= dt if @vo_playing_rem > 0.0_f32

      in_zone = @base.world.trigger_active?(10)
      if @base.world.trigger_exited?(10)
        @wait_rem = @repeat_delay
      end
      if @base.world.trigger_entered?(10)
        trigger_random_vo! if @vo_playing_rem <= 0.0_f32
      elsif in_zone && @vo_playing_rem <= 0.0_f32
        @wait_rem -= dt
        trigger_random_vo! if @wait_rem <= 0.0_f32
      end

      if in_zone
        @slide_t = (@slide_t + dt / 0.567_f32).clamp(0.0_f32, 1.0_f32)
      else
        @slide_t = (@slide_t - dt / 0.567_f32).clamp(0.0_f32, 1.0_f32)
      end
      nil
    end

    def draw_2d_extra : Nil
      if @slide_t > 0.01_f32 && @hand_tex.valid?
        eased = @slide_t * @slide_t * (3.0_f32 - 2.0_f32 * @slide_t)
        if @base.room_id == 16
          # `architect` (`lighterhand.png`, 128x225): flat cropped right/bottom forearm edge sits flush in the bottom-right corner (x + w == 640)
          hy = 448 - (eased * 244.0_f32).to_i32
          @hand_tex.draw(492, hy, width: 148, height: 248)
        else
          hy = 448 - (eased * 210.0_f32).to_i32
          @hand_tex.draw(388, hy, width: 224, height: 214)
        end
      end
      nil
    end

    def on_exit : Nil
      @vos.stop_all
    end
  end

  # ---------------------------------------------------------------------------
  # R19: helicopter — 50 Depth-Sorted Translucent Sea-of-Clouds Below Cockpit
  # ---------------------------------------------------------------------------
  struct CloudProp
    property pos : Vector3
    property scale : Float32
    property bob_amp : Float32
    property period : Float32

    def initialize(@pos : Vector3, @scale : Float32, @bob_amp : Float32, @period : Float32)
    end
  end

  class HelicopterLogic
    NUM_CLOUDS = 50

    @base : RoomBase
    @cockpit_tex : Texture
    @cloud_tex : Texture
    @clouds : Array(CloudProp)

    def initialize(@base : RoomBase)
      @cockpit_tex = Texture.load(@base.asset_path("cockpit.cbt"))
      @cloud_tex = Texture.load(@base.asset_path("cloud.cbt"))
      @clouds = Array(CloudProp).new(NUM_CLOUDS)

      rng = Random.new(0x4E11C097)
      i = 0
      while i < NUM_CLOUDS
        rx = (rng.next_float - 0.5_f32) * 48.0_f32
        ry = -10.57_f32 + rng.next_float * 0.25_f32
        rz = (rng.next_float - 0.5_f32) * 48.0_f32
        sc = 1.65_f32 + rng.next_float * 3.1_f32
        b_amp = 0.12_f32 + rng.next_float * 0.55_f32
        b_per = 6.0_f32 + rng.next_float * 6.0_f32
        @clouds << CloudProp.new(Vector3.new(rx, ry, rz), sc, b_amp, b_per)
        i += 1
      end
    end

    def step(dt : Float32) : Nil
    end

    def draw_3d_extra : Nil
      return unless @cloud_tex.valid?
      cam = @base.fps.camera
      t = @base.room_time
      Citrine::Billboard3D.clear_queue
      i = 0
      while i < @clouds.size
        c = @clouds[i]
        cyc = (t / c.period) + i.to_f32 * 0.29_f32
        ci = cyc.to_i32
        fr = cyc - ci.to_f32
        u = (ci & 1) == 0 ? fr : (1.0_f32 - fr)
        bob = c.bob_amp * (u * u * (3.0_f32 - 2.0_f32 * u))
        Citrine::Billboard3D.enqueue_translucent(
          cam, @cloud_tex,
          Vector3.new(c.pos.x, c.pos.y + bob, c.pos.z),
          c.scale * 1.333_f32, c.scale,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          tint: Color.new(255_u8, 255_u8, 255_u8, 62_u8),
          nearest_filter: true
        )
        i += 1
      end
      Citrine::Billboard3D.flush_translucent(cam)
      nil
    end

    def draw_2d_extra : Nil
      if @cockpit_tex.valid?
        vib_x = (Math.sin(@base.room_time * 34.0_f32).to_f32 * 1.5_f32).to_i32
        vib_y = (Math.cos(@base.room_time * 29.0_f32).to_f32 * 1.5_f32).to_i32
        sx = (2 + vib_x).clamp(0, 4)
        sy = (2 + vib_y).clamp(0, 4)
        @cockpit_tex.draw(
          0, 0, width: 640, height: 448,
          src: Rect.new(sx.to_f32, sy.to_f32, (@cockpit_tex.width - 4).to_f32, (@cockpit_tex.height - 4).to_f32)
        )
      end
      nil
    end

    def on_exit : Nil
    end
  end

  # ---------------------------------------------------------------------------
  # R20: marblewolf — Triangle-Mesh Bridge, Jumping, Rolling Hamster Marble & Rainbow HUD
  # ---------------------------------------------------------------------------
  class MarbleWolfLogic
    @base : RoomBase
    @ball_mdl : Model
    @capsule_tex : Texture
    @seq : SequencePlayer
    @skin_track : Int32
    @roll_rad : Float32
    @ov_alpha : Float32

    def initialize(@base : RoomBase)
      @base.fps.jump_enabled = true
      @ball_mdl = Citrine.load_model(@base.asset_path("ball.cbm"))
      @capsule_tex = Texture.load(@base.asset_path("capsule.cbt"))
      @seq = SequencePlayer.load(@base.asset_path("curve.cseq"))
      @skin_track = @seq.find_track("skin:pos")
      @roll_rad = 0.0_f32
      @ov_alpha = 0.0_f32
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @roll_rad += dt * 3.1415927_f32
      if @base.world.trigger_active?(10)
        @ov_alpha = (@ov_alpha + dt * 2.0_f32).clamp(0.0_f32, 1.0_f32)
      else
        @ov_alpha = (@ov_alpha - dt * 2.0_f32).clamp(0.0_f32, 1.0_f32)
      end
      nil
    end

    def draw_3d_extra : Nil
      if @ball_mdl.handle > 0_u32 && @seq.loaded && @skin_track >= 0
        orb_p = @seq.sample_vec3(@skin_track, @base.room_time)
        r_len = Math.sqrt(orb_p.x * orb_p.x + orb_p.z * orb_p.z).to_f32
        roll_axis = r_len > 0.05_f32 ? Vector3.new(-orb_p.x / r_len, 0.0_f32, -orb_p.z / r_len) : Vector3.right
        Citrine.draw_model_ex(
          @ball_mdl, orb_p,
          roll_axis,
          @roll_rad,
          Vector3.one,
          Color::White
        )
      end
      nil
    end

    def draw_2d_extra : Nil
      return if @ov_alpha <= 0.01_f32
      a = (@ov_alpha * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
      t = @base.room_time

      if @capsule_tex.valid?
        @capsule_tex.draw(152, 56, width: 336, height: 126, tint: Color.new(255_u8, 255_u8, 255_u8, a))
      end

      fnt = @base.room_font
      fnt.draw_rainbow("Made in Godot, released with love on Steam~!", 320, 198, 16, t, a, align: TextAlign::Center)
      fnt.draw_rainbow("-Wolf", 498, 228, 16, t + 0.35_f32, a, align: TextAlign::Right)
      fnt.draw_rainbow("Team Marble Quest~!", 618, 412, 16, t + 0.70_f32, a, align: TextAlign::Right)
      nil
    end

    def on_exit : Nil
      Citrine.unload_model(@ball_mdl) if @ball_mdl.handle > 0_u32
    end
  end
end
