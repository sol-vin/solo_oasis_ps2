# Custom PS2 Gameplay Controllers for Chicken Track (`R10..R20`)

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
    @horn0 : UInt32
    @horn1 : UInt32
    @horn_flip : Int32

    def initialize(@base : RoomBase)
      @base.fps.footstep_interval = 3.0_f32
      @base.footstep_volume = 0.55_f32
      @car_tex = Texture.load(@base.asset_path("car.cbt"))
      @horn0 = Citrine.load_sound(@base.asset_path("horn0.vag"))
      @horn1 = Citrine.load_sound(@base.asset_path("horn1.vag"))
      @horn_flip = 0
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      if @base.fps.primary_interact_pressed?
        h = (@horn_flip & 1) == 0 ? @horn0 : @horn1
        @horn_flip += 1
        if h > 0_u32
          Citrine.set_sound_volume(h, Audio.compute_effective_volume(Audio::Bus::SFX, 1.0_f32))
          Citrine.play_sound(h)
        end
      end
      nil
    end

    def draw_2d_extra : Nil
      if @car_tex.handle > 0_u32
        # Full-screen vertical-priority fit (640x448) with positive UV-offset engine vibration
        bob = (Math.sin(@base.room_time * 9.0_f32).to_f32 * 1.5_f32).to_i32
        sy = (2 - bob).clamp(0, 4)
        @car_tex.draw(
          0, 0, width: 640, height: 448,
          src: Rect.new(0.0_f32, sy.to_f32, @car_tex.width.to_f32, (@car_tex.height - 4).to_f32)
        )
      end
      nil
    end

    def free! : Nil
      @car_tex.unload if @car_tex.handle > 0_u32
      Citrine.unload_sound(@horn0) if @horn0 > 0_u32
      Citrine.unload_sound(@horn1) if @horn1 > 0_u32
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
      # Overhead falling crimson rune particles (`particle.png` 49x15 -> 3.0x aspect, gravity -0.5 m/s^2 from y = +7.88m)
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

    def free! : Nil
      @emitter.free!
      @part_tex.unload if @part_tex.handle > 0_u32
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
    @state : Int32 # 0=get_attention, 1=give_quest, 2=check_quest, 3=complete_quest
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

      # Sample RMS mouth envelope from active `.cseq` locked to SPU2 `.cas` stream clock!
      t_stream = Audio.stream_elapsed_seconds
      target_my = (@seq.loaded && @mouth_track >= 0) ? @seq.sample_float(@mouth_track, t_stream, 0.0_f32) : 0.0_f32
      lerp_k = (30.0_f32 * dt).clamp(0.0_f32, 1.0_f32)
      @mouth_y += (target_my - @mouth_y) * lerp_k

      # Clickable Vape behind Sofa (`uid = 50`)
      if !@has_vape && @base.fps.focused_user_id == 50 && @base.fps.primary_interact_pressed?
        @has_vape = true
        cidx = @base.fps.focused_collider_index
        @base.world.set_collider_enabled(cidx, false) if cidx >= 0
      end

      # 1.0s arm delay on `QuestTrigger` (`uid = 10`)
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

      # Draw collectible Vape (`960x934 * 0.001 = 0.96m x 0.934m`) behind Sofa if not yet picked up
      if !@has_vape && @vape_tex.handle > 0_u32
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

      # All 5 Skull layers are full-canvas `200x350` (`2.00m x 3.50m`, `billboard = 2` YLocked) centered at
      # `(0, -22.737467, 0)`, layered in exact Godot `render_priority` back-to-front order:
      # `0: BG -> 1: Eyes -> 1: Mouth -> 2: Brain -> 3: Face (FRONTMOST masking Brain & Jaw!)`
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

      # Priority 0: BG
      if @sk_bg.handle > 0_u32
        Citrine::Billboard3D.draw(
          cam, @sk_bg, Vector3.new(0.0_f32, cy, 0.0_f32), sw, sh,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      # Priority 1a: Eyes
      eyes_tex = if @state == 3
                   @sk_hap
                 elsif @state == 1 || @state == 2
                   @sk_trg
                 else
                   @sk_reg
                 end
      if eyes_tex.handle > 0_u32
        Citrine::Billboard3D.draw(
          cam, eyes_tex, Vector3.new(nx * step, cy, nz * step), sw, sh,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      # Priority 1b: Mouth (offset vertically by RMS envelope `@mouth_y` in meters `0 .. -0.145m`)
      if @sk_mth.handle > 0_u32
        Citrine::Billboard3D.draw(
          cam, @sk_mth, Vector3.new(nx * (step * 2.0_f32), cy + @mouth_y, nz * (step * 2.0_f32)), sw, sh,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      # Priority 2: Animated Brain (`5.0 fps`, full `2.00m x 3.50m` canvas!)
      if @brain_tex.handle > 0_u32
        bf = (@base.room_time * 5.0_f32).to_i32 % 7
        Citrine::Billboard3D.draw_frame(
          cam, @brain_tex, Vector3.new(nx * (step * 3.0_f32), cy, nz * (step * 3.0_f32)), sw, sh,
          4, 2, bf,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      # Priority 3 (FRONTMOST!): Skull Face masking the brain inside the cranium cutout!
      if @sk_face.handle > 0_u32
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

    def free! : Nil
      @seq.free!
      @sk_bg.unload if @sk_bg.handle > 0_u32
      @sk_face.unload if @sk_face.handle > 0_u32
      @sk_reg.unload if @sk_reg.handle > 0_u32
      @sk_trg.unload if @sk_trg.handle > 0_u32
      @sk_hap.unload if @sk_hap.handle > 0_u32
      @sk_mth.unload if @sk_mth.handle > 0_u32
      @brain_tex.unload if @brain_tex.handle > 0_u32
      @vape_tex.unload if @vape_tex.handle > 0_u32
    end
  end

  # ---------------------------------------------------------------------------
  # R13: crystal — 3D Crystal Logo Only + 2D Proximity Popup with 12 Invertible Windows
  # ---------------------------------------------------------------------------
  class CrystalLogic
    NUM_ITEMS = 12 # 0..10 = Window2..Window7, 11 = Shards Install (z_index = 9)

    @base : RoomBase
    @shards_n : Texture
    @shards_i : Texture
    @win_n : Pointer(Texture)
    @win_i : Pointer(Texture)
    @win_inv : Pointer(Int32)
    @keys : Pointer(UInt32)
    @popup_alpha : Float32
    @rng : UInt32

    def initialize(@base : RoomBase)
      @base.auto_hand_icon = false
      @shards_n = Texture.load(@base.asset_path("shards.cbt"))
      @shards_i = Texture.load(@base.asset_path("shards_i.cbt"))
      @win_n = Pointer(Texture).malloc(3)
      @win_i = Pointer(Texture).malloc(3)
      @win_n[0] = Texture.load(@base.asset_path("win1.cbt"))
      @win_n[1] = Texture.load(@base.asset_path("win2.cbt"))
      @win_n[2] = Texture.load(@base.asset_path("win3.cbt"))
      @win_i[0] = Texture.load(@base.asset_path("win1_i.cbt"))
      @win_i[1] = Texture.load(@base.asset_path("win2_i.cbt"))
      @win_i[2] = Texture.load(@base.asset_path("win3_i.cbt"))

      @win_inv = Pointer(Int32).malloc(NUM_ITEMS)
      i = 0
      while i < NUM_ITEMS
        @win_inv[i] = 0
        i += 1
      end
      @keys = Pointer(UInt32).malloc(4)
      k = 0
      while k < 4
        @keys[k] = Citrine.load_sound(@base.asset_path("key#{k}.vag"))
        k += 1
      end
      @popup_alpha = 0.0_f32
      @rng = 0xC2957A11_u32
    end

    private def next_rand : UInt32
      x = @rng
      x ^= x << 13
      x ^= x >> 17
      x ^= x << 5
      @rng = x
      x
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      in_zone = @base.world.trigger_active?(10)
      @base.ipc[SoloOasisIPC::IPC_HAND_ALPHA] = 0
      if in_zone
        @popup_alpha = (@popup_alpha + dt * 2.0_f32).clamp(0.0_f32, 1.0_f32)
        if @base.fps.primary_interact_pressed?
          r = next_rand
          slot = (r % NUM_ITEMS.to_u32).to_i32
          @win_inv[slot] = @win_inv[slot] == 0 ? 1 : 0
          snd = @keys[((r >> 5) & 3_u32).to_i32]
          if snd > 0_u32
            Citrine.set_sound_volume(snd, Audio.compute_effective_volume(Audio::Bus::SFX, 1.0_f32))
            Citrine.play_sound(snd)
          end
        end
      else
        @popup_alpha = (@popup_alpha - dt * 2.0_f32).clamp(0.0_f32, 1.0_f32)
      end
      nil
    end

    # Draws a single animated 2D desktop window from `win1` (`4x3`, 11f), `win2` (`3x3`, 9f), or `win3` (`3x3`, 9f)
    private def draw_anim_window(slot : Int32, kind : Int32, x : Int32, y : Int32, w : Int32, h : Int32, tint : Color) : Nil
      tex = @win_inv[slot] != 0 ? @win_i[kind] : @win_n[kind]
      return if tex.handle == 0_u32
      cols, rows, nframes = kind == 0 ? {4, 3, 11} : {3, 3, 9}
      fr = ((@base.room_time * 10.0_f32).to_i32 + slot * 2) % nframes
      cw = tex.width // cols
      ch = tex.height // rows
      sx = (fr % cols) * cw
      sy = (fr // cols) * ch
      tex.draw(x, y, width: w, height: h, src: Rect.new(sx.to_f32, sy.to_f32, cw.to_f32, ch.to_f32), tint: tint)
      nil
    end

    def draw_2d_extra : Nil
      return if @popup_alpha <= 0.01_f32
      a = (@popup_alpha * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
      tint = Color.new(255_u8, 255_u8, 255_u8, a)

      # Exact 11 placed windows from `Z:\soupjam-2026\rooms\crystal\room.tscn:536-783` in scene tree order:
      draw_anim_window(0, 1, 112, 149, 94, 118, tint) # Window2 (win2)
      draw_anim_window(1, 1, 215, 247, 94, 118, tint) # Window8 (win2)
      draw_anim_window(2, 2, 187, 71, 227, 98, tint)  # Window3 (win3)
      draw_anim_window(3, 2, 267, 272, 227, 98, tint) # Window6 (win3)
      draw_anim_window(4, 0, 170, 245, 53, 76, tint)  # Window1 (win1)
      draw_anim_window(5, 0, 354, 194, 53, 76, tint)  # Window10 (win1)
      draw_anim_window(6, 1, 446, 137, 94, 118, tint) # Window4 (win2)
      draw_anim_window(7, 1, 384, 166, 94, 118, tint) # Window11 (win2)
      draw_anim_window(8, 1, 261, 184, 94, 118, tint) # Window9 (win2)
      draw_anim_window(9, 0, 407, 83, 53, 76, tint)   # Window5 (win1)
      draw_anim_window(10, 0, 199, 180, 53, 76, tint) # Window7 (win1)

      # Top `z_index = 9` centered `Shards Install` banner (`shardsinstall.png` 108x14 aspect)
      stex = @win_inv[11] != 0 ? @shards_i : @shards_n
      if stex.handle > 0_u32
        stex.draw(142, 201, width: 356, height: 46, tint: tint)
      end
      nil
    end

    def free! : Nil
      @shards_n.unload if @shards_n.handle > 0_u32
      @shards_i.unload if @shards_i.handle > 0_u32
      i = 0
      while i < 3
        @win_n[i].unload if @win_n[i].handle > 0_u32
        @win_i[i].unload if @win_i[i].handle > 0_u32
        i += 1
      end
      k = 0
      while k < 4
        Citrine.unload_sound(@keys[k]) if @keys[k] > 0_u32
        k += 1
      end
      GC.free(@win_n.as(Void*))
      GC.free(@win_i.as(Void*))
      GC.free(@win_inv.as(Void*))
      GC.free(@keys.as(Void*))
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

    def free! : Nil
    end
  end

  # ---------------------------------------------------------------------------
  # R16 (`architect`) & R18 (`bathroom`) — Sliding Hand HUD & Preloaded Repeating Voiceover
  # ---------------------------------------------------------------------------
  class HandVoiceRoomLogic
    MAX_VOS = 16

    @base : RoomBase
    @hand_tex : Texture
    @vo_count : Int32
    @vos : Pointer(UInt32)
    @vo_durs : Pointer(Float32)
    @repeat_delay : Float32
    @vo_playing_rem : Float32
    @wait_rem : Float32
    @slide_t : Float32
    @rng : UInt32

    def initialize(@base : RoomBase, vo_count : Int32, @repeat_delay : Float32 = 3.5_f32)
      @hand_tex = Texture.load(@base.asset_path("hand.cbt"))
      @vo_count = vo_count.clamp(1, MAX_VOS)
      @vos = Pointer(UInt32).malloc(MAX_VOS)
      @vo_durs = Pointer(Float32).malloc(MAX_VOS)
      i = 0
      while i < MAX_VOS
        if i < @vo_count
          @vos[i] = Citrine.load_sound(@base.asset_path("vo#{i}.vag"))
        else
          @vos[i] = 0_u32
        end
        @vo_durs[i] = 3.5_f32
        i += 1
      end
      @vo_playing_rem = 0.0_f32
      @wait_rem = 0.0_f32
      @slide_t = 0.0_f32
      @rng = 0xA2C417E9_u32 ^ @base.room_id.to_u32
    end

    def set_vo_duration(idx : Int32, dur : Float32) : Nil
      if idx >= 0 && idx < MAX_VOS
        @vo_durs[idx] = dur > 0.2_f32 ? dur : 3.5_f32
      end
      nil
    end

    private def trigger_random_vo! : Nil
      x = @rng
      x ^= x << 13
      x ^= x >> 17
      x ^= x << 5
      @rng = x
      idx = (x % @vo_count.to_u32).to_i32
      h = @vos[idx]
      if h > 0_u32
        Citrine.set_sound_volume(h, Audio.compute_effective_volume(Audio::Bus::Voice, 1.0_f32))
        Citrine.play_sound(h)
        @vo_playing_rem = @vo_durs[idx]
        @wait_rem = @repeat_delay
      end
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @vo_playing_rem -= dt if @vo_playing_rem > 0.0_f32

      in_zone = @base.world.trigger_active?(10)
      if @base.world.trigger_entered?(10)
        if @vo_playing_rem <= 0.0_f32
          trigger_random_vo!
        end
      elsif in_zone && @vo_playing_rem <= 0.0_f32
        @wait_rem -= dt
        if @wait_rem <= 0.0_f32
          trigger_random_vo!
        end
      end

      if in_zone
        @slide_t = (@slide_t + dt / 0.567_f32).clamp(0.0_f32, 1.0_f32)
      else
        @slide_t = (@slide_t - dt / 0.567_f32).clamp(0.0_f32, 1.0_f32)
      end
      nil
    end

    def draw_2d_extra : Nil
      if @slide_t > 0.01_f32 && @hand_tex.handle > 0_u32
        eased = @slide_t * @slide_t * (3.0_f32 - 2.0_f32 * @slide_t)
        hy = 448 - (eased * 210.0_f32).to_i32
        @hand_tex.draw(388, hy, width: 224, height: 214)
      end
      nil
    end

    def free! : Nil
      i = 0
      while i < @vo_count
        if @vos[i] > 0_u32
          Citrine.stop_sound(@vos[i])
          Citrine.unload_sound(@vos[i])
        end
        i += 1
      end
      @hand_tex.unload if @hand_tex.handle > 0_u32
      GC.free(@vos.as(Void*))
      GC.free(@vo_durs.as(Void*))
    end
  end

  # ---------------------------------------------------------------------------
  # R19: helicopter — 50 Depth-Sorted Translucent Sea-of-Clouds Below Cockpit
  # ---------------------------------------------------------------------------
  class HelicopterLogic
    NUM_CLOUDS = 50
    CL_STRIDE  =  6 # x, y, z, scale, bob_amp, period

    @base : RoomBase
    @cockpit_tex : Texture
    @cloud_tex : Texture
    @cf : Pointer(Float32)

    def initialize(@base : RoomBase)
      @cockpit_tex = Texture.load(@base.asset_path("cockpit.cbt"))
      @cloud_tex = Texture.load(@base.asset_path("cloud.cbt"))
      @cf = Pointer(Float32).malloc(NUM_CLOUDS * CL_STRIDE)

      rng = 0x4E11C097_u32
      i = 0
      while i < NUM_CLOUDS
        rng ^= rng << 13; rng ^= rng >> 17; rng ^= rng << 5
        rx = ((rng & 0xFFFF_u32).to_f32 / 65535.0_f32 - 0.5_f32) * 48.0_f32
        rng ^= rng << 13; rng ^= rng >> 17; rng ^= rng << 5
        # Sea of clouds hovering just below cockpit level (`y = -10.57 .. -10.35`, spawn eye is ~`-8.0`)!
        ry = -10.57_f32 + ((rng & 0xFFFF_u32).to_f32 / 65535.0_f32) * 0.25_f32
        rng ^= rng << 13; rng ^= rng >> 17; rng ^= rng << 5
        rz = ((rng & 0xFFFF_u32).to_f32 / 65535.0_f32 - 0.5_f32) * 48.0_f32
        rng ^= rng << 13; rng ^= rng >> 17; rng ^= rng << 5
        sc = 1.65_f32 + ((rng & 0xFFFF_u32).to_f32 / 65535.0_f32) * 3.1_f32
        rng ^= rng << 13; rng ^= rng >> 17; rng ^= rng << 5
        b_amp = 0.12_f32 + ((rng & 0xFFFF_u32).to_f32 / 65535.0_f32) * 0.55_f32
        rng ^= rng << 13; rng ^= rng >> 17; rng ^= rng << 5
        b_per = 6.0_f32 + ((rng & 0xFFFF_u32).to_f32 / 65535.0_f32) * 6.0_f32

        b = i * CL_STRIDE
        @cf[b + 0] = rx
        @cf[b + 1] = ry
        @cf[b + 2] = rz
        @cf[b + 3] = sc
        @cf[b + 4] = b_amp
        @cf[b + 5] = b_per
        i += 1
      end
    end

    def step(dt : Float32) : Nil
    end

    def draw_3d_extra : Nil
      return if @cloud_tex.handle == 0_u32
      cam = @base.fps.camera
      t = @base.room_time
      Citrine::Billboard3D.clear_queue
      i = 0
      while i < NUM_CLOUDS
        b = i * CL_STRIDE
        sc = @cf[b + 3]
        per = @cf[b + 5]
        cyc = (t / per) + i.to_f32 * 0.29_f32
        ci = cyc.to_i32
        fr = cyc - ci.to_f32
        u = (ci & 1) == 0 ? fr : (1.0_f32 - fr)
        bob = @cf[b + 4] * (u * u * (3.0_f32 - 2.0_f32 * u))
        Citrine::Billboard3D.enqueue_translucent(
          cam, @cloud_tex,
          Vector3.new(@cf[b], @cf[b + 1] + bob, @cf[b + 2]),
          sc * 1.333_f32, sc,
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
      if @cockpit_tex.handle > 0_u32
        # Full-screen vertical-priority fit (640x448) with positive UV-offset rotor vibration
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

    def free! : Nil
      @cockpit_tex.unload if @cockpit_tex.handle > 0_u32
      @cloud_tex.unload if @cloud_tex.handle > 0_u32
      GC.free(@cf.as(Void*))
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
      # `BindedSkin` rolls `rotation:x` `0 -> TAU` every 2.0s (`PI` rad/sec)!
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
        Citrine.draw_model_ex(
          @ball_mdl, orb_p,
          Vector3.new(1.0_f32, 0.0_f32, 0.0_f32),
          @roll_rad,
          Vector3.new(1.0_f32, 1.0_f32, 1.0_f32),
          Color::White
        )
      end
      nil
    end

    def draw_2d_extra : Nil
      return if @ov_alpha <= 0.01_f32
      a = (@ov_alpha * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
      t = @base.room_time

      # Centered `Marble Quest Install` capsule (`462x174` aspect preserved -> `336x126`)
      if @capsule_tex.handle > 0_u32
        @capsule_tex.draw(152, 56, width: 336, height: 126, tint: Color.new(255_u8, 255_u8, 255_u8, a))
      end

      # Verbatim 3 `[rainbow]` RichTextLabels from `Z:\soupjam-2026\rooms\marblewolf\room.tscn:483-539`!
      fnt = @base.room_font
      fnt.draw_rainbow("Made in Godot, released with love on Steam~!", 320, 198, 15, t, a, align: 1)
      fnt.draw_rainbow("-Wolf", 498, 228, 15, t + 0.35_f32, a, align: 2)
      fnt.draw_rainbow("Team Marble Quest~!", 618, 412, 15, t + 0.70_f32, a, align: 2)
      nil
    end

    def free! : Nil
      @seq.free!
      @capsule_tex.unload if @capsule_tex.handle > 0_u32
      Citrine.unload_model(@ball_mdl) if @ball_mdl.handle > 0_u32
    end
  end
end
