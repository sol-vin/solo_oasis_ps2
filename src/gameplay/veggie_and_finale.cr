# Custom PS2 Gameplay Controllers for Veggie Track (`R23..R29`) & Mushroom Finale (`R30..R31`)

require "citrine"
require "citrine/math"
require "citrine/draw3d"
require "citrine/gl"
require "citrine/audio"
require "citrine/billboard3d"
require "citrine/collision3d"
require "citrine/fps"
require "../shared/ipc"
require "../shared/room_base"
require "../shared/sequence_player"

module SoloOasis
  # ---------------------------------------------------------------------------
  # R23: workplace-2025-gh — 5-Frame CRT Static Grain Overlay (`0.06s` / frame)
  # ---------------------------------------------------------------------------
  class WorkplaceLogic
    @base : RoomBase
    @static_tex : Texture

    def initialize(@base : RoomBase)
      @static_tex = Texture.load(@base.asset_path("static.cbt"))
    end

    def step(dt : Float32) : Nil
    end

    def draw_2d_extra : Nil
      if @static_tex.handle > 0_u32
        f = (@base.room_time / 0.06_f32).to_i32 % 5
        cw = @static_tex.width // 4
        ch = @static_tex.height // 2
        sx = (f % 4) * cw
        sy = (f // 4) * ch
        @static_tex.draw(
          0, 0, width: 640, height: 448,
          src: Rect.new(sx.to_f32, sy.to_f32, cw.to_f32, ch.to_f32),
          tint: Color.new(255_u8, 255_u8, 255_u8, 24_u8)
        )
      end
      nil
    end

    def free! : Nil
      @static_tex.unload if @static_tex.handle > 0_u32
    end
  end

  # ---------------------------------------------------------------------------
  # R26: i_make_a_good_soup — Proximity Interact Triggering `StfuPotatoPete` (+10 dB)
  # ---------------------------------------------------------------------------
  class GoodSoupLogic
    @base : RoomBase
    @pete_sfx : UInt32
    @pete_dur : Float32
    @cooldown : Float32

    def initialize(@base : RoomBase, @pete_dur : Float32 = 1.86_f32)
      @base.auto_hand_icon = false
      @pete_sfx = Citrine.load_sound(@base.asset_path("pete.vag"))
      @cooldown = 0.0_f32
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @cooldown -= dt if @cooldown > 0.0_f32
      if @base.world.trigger_active?(10)
        @base.ipc[SoloOasisIPC::IPC_HAND_ALPHA] = 225
        if @cooldown <= 0.0_f32 && @base.fps.primary_interact_pressed? && @pete_sfx > 0_u32
          Citrine.set_sound_volume(@pete_sfx, Audio.compute_effective_volume(Audio::Bus::Voice, 1.0_f32))
          Citrine.play_sound(@pete_sfx)
          @cooldown = @pete_dur > 0.3_f32 ? @pete_dur : 1.86_f32
        end
      else
        @base.ipc[SoloOasisIPC::IPC_HAND_ALPHA] = 0
      end
      nil
    end

    def free! : Nil
      Citrine.unload_sound(@pete_sfx) if @pete_sfx > 0_u32
    end
  end

  # ---------------------------------------------------------------------------
  # R29: thebuns — 4.0s Looping Curve3D Path Driving `Mookie` Bunny
  # ---------------------------------------------------------------------------
  class TheBunsLogic
    @base : RoomBase
    @mookie_tex : Texture
    @seq : SequencePlayer
    @mookie_track : Int32
    @mw : Float32
    @mh : Float32

    def initialize(@base : RoomBase, @mw : Float32 = 2.04_f32, @mh : Float32 = 2.21_f32)
      @mookie_tex = Texture.load(@base.asset_path("mookie.cbt"))
      @seq = SequencePlayer.load(@base.asset_path("curve.cseq"))
      @mookie_track = @seq.find_track("mookie:pos")
    end

    def step(dt : Float32) : Nil
    end

    def draw_3d_extra : Nil
      if @mookie_tex.handle > 0_u32 && @seq.loaded && @mookie_track >= 0
        mp = @seq.sample_vec3(@mookie_track, @base.room_time)
        hop = Math.sin(@base.room_time * 12.0_f32).abs.to_f32 * 0.14_f32
        Citrine::Billboard3D.draw(
          @base.fps.camera, @mookie_tex,
          Vector3.new(mp.x, mp.y + hop, mp.z),
          @mw, @mh,
          mode: Citrine::Billboard3D::BillboardMode::YLocked
        )
      end
      nil
    end

    def free! : Nil
      @seq.free!
      @mookie_tex.unload if @mookie_tex.handle > 0_u32
    end
  end

  # ---------------------------------------------------------------------------
  # R30: the_press_conference — 22m 47.37s (`1367.37s`) Studio-DSP Audio + `.cseq` Stage Show!
  # ---------------------------------------------------------------------------
  class PressConferenceLogic
    @base : RoomBase
    @seq : SequencePlayer

    @tr_trump_pos : Int32
    @tr_trump_frame : Int32
    @tr_trump_flip : Int32
    @tr_trump_acut : Int32
    @tr_bill1_a : Int32
    @tr_bill2_a : Int32
    @tr_bad_pos : Int32
    @tr_good_pos : Int32
    @tr_draw_pos : Int32

    @trump_tex : Texture
    @bill1_tex : Texture
    @bill2_tex : Texture
    @bad_tex : Texture
    @good_tex : Texture
    @draw_tex : Texture
    @trump_w : Float32
    @trump_h : Float32

    def initialize(@base : RoomBase, @trump_w : Float32 = 2.49_f32, @trump_h : Float32 = 3.87_f32)
      @seq = SequencePlayer.load(@base.asset_path("timeline.cseq"))
      @tr_trump_pos = @seq.find_track("trump:pos")
      @tr_trump_frame = @seq.find_track("trump:frame")
      @tr_trump_flip = @seq.find_track("trump:flip_h")
      @tr_trump_acut = @seq.find_track("trump:alpha_cut")
      @tr_bill1_a = @seq.find_track("bill1:alpha")
      @tr_bill2_a = @seq.find_track("bill2:alpha")
      @tr_bad_pos = @seq.find_track("badlist:pos")
      @tr_good_pos = @seq.find_track("goodlist:pos")
      @tr_draw_pos = @seq.find_track("drawing:pos")

      @trump_tex = Texture.load(@base.asset_path("trump.cbt"))
      @bill1_tex = Texture.load(@base.asset_path("bill1.cbt"))
      @bill2_tex = Texture.load(@base.asset_path("bill2.cbt"))
      @bad_tex = Texture.load(@base.asset_path("bad.cbt"))
      @good_tex = Texture.load(@base.asset_path("good.cbt"))
      @draw_tex = Texture.load(@base.asset_path("draw.cbt"))
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      # Auto-advance to Credits when the 22m 47.37s press conference concludes!
      t_stream = Audio.stream_elapsed_seconds
      if @seq.duration > 100.0_f32 && t_stream >= (@seq.duration - 0.25_f32) && @base.ipc[SoloOasisIPC::IPC_NEXT_ROOM] < 0
        @base.request_transition(31)
      end
      nil
    end

    def draw_3d_extra : Nil
      return unless @seq.loaded
      cam = @base.fps.camera
      t = Audio.stream_elapsed_seconds

      # 1. Floor-rising Drawing (`draw.cbt`, 3.94m x 3.88m)
      if @draw_tex.handle > 0_u32
        dp = @seq.sample_vec3(@tr_draw_pos, t, Vector3.new(-6.348_f32, -7.417_f32, 2.979_f32))
        if dp.y > -7.2_f32
          Citrine::Billboard3D.draw(
            cam, @draw_tex, dp, 3.94_f32, 3.88_f32,
            mode: Citrine::Billboard3D::BillboardMode::YLocked
          )
        end
      end

      # 2. BadList (`bad.cbt`, 2.56m x 3.38m) & GoodList (`good.cbt`, 2.56m x 3.68m)
      if @bad_tex.handle > 0_u32
        bp = @seq.sample_vec3(@tr_bad_pos, t, Vector3.new(-6.317_f32, -3.114_f32, 12.496_f32))
        if bp.z.abs < 10.5_f32
          Citrine::Billboard3D.draw(
            cam, @bad_tex, bp, 2.56_f32, 3.38_f32,
            mode: Citrine::Billboard3D::BillboardMode::YLocked
          )
        end
      end
      if @good_tex.handle > 0_u32
        gp = @seq.sample_vec3(@tr_good_pos, t, Vector3.new(-6.348_f32, -3.114_f32, 12.487_f32))
        if gp.z.abs < 10.5_f32
          Citrine::Billboard3D.draw(
            cam, @good_tex, gp, 2.56_f32, 3.68_f32,
            mode: Citrine::Billboard3D::BillboardMode::YLocked
          )
        end
      end

      # 3. Projected Screen Bill1 & Bill2 (`(-7.2533, -0.9298, -1.3460)`, 3.60m x 3.04m)
      bill_pos = Vector3.new(-7.253258_f32, -0.929763_f32, -1.345976_f32)
      b1_a = @seq.sample_float(@tr_bill1_a, t, 0.0_f32)
      if b1_a > 0.01_f32 && @bill1_tex.handle > 0_u32
        a8 = (b1_a * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
        Citrine::Billboard3D.draw(
          cam, @bill1_tex, bill_pos, 3.60_f32, 3.04_f32,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          tint: Color.new(255_u8, 255_u8, 255_u8, a8),
          alpha_cutout: true,
          blend_mode: GL::BLEND_ALPHA,
          depth_write: a8 >= 250_u8
        )
      end

      b2_a = @seq.sample_float(@tr_bill2_a, t, 0.0_f32)
      if b2_a > 0.01_f32 && @bill2_tex.handle > 0_u32
        a8 = (b2_a * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
        Citrine::Billboard3D.draw(
          cam, @bill2_tex, Vector3.new(bill_pos.x + 0.03_f32, bill_pos.y, bill_pos.z), 3.60_f32, 3.04_f32,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          tint: Color.new(255_u8, 255_u8, 255_u8, a8),
          alpha_cutout: true,
          blend_mode: GL::BLEND_ALPHA,
          depth_write: a8 >= 250_u8
        )
      end

      # 4. 10-Frame Animated Speaker (`trump.cbt` 4x4 512x512 aspect-padded sheet, 2.49m x 3.87m)
      if @trump_tex.handle > 0_u32
        tp = @seq.sample_vec3(@tr_trump_pos, t, Vector3.new(-8.017_f32, -3.518_f32, 15.714_f32))
        tframe = @seq.sample_int(@tr_trump_frame, t, 0).clamp(0, 9)
        tflip = @seq.sample_bool(@tr_trump_flip, t, false)
        acut = @seq.sample_int(@tr_trump_acut, t, 0) != 0
        Citrine::Billboard3D.draw_frame(
          cam, @trump_tex, tp, @trump_w, @trump_h,
          4, 4, tframe,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          flip_h: tflip,
          alpha_cutout: acut,
          nearest_filter: true
        )
      end
      nil
    end

    def free! : Nil
      @seq.free!
      @trump_tex.unload if @trump_tex.handle > 0_u32
      @bill1_tex.unload if @bill1_tex.handle > 0_u32
      @bill2_tex.unload if @bill2_tex.handle > 0_u32
      @bad_tex.unload if @bad_tex.handle > 0_u32
      @good_tex.unload if @good_tex.handle > 0_u32
      @draw_tex.unload if @draw_tex.handle > 0_u32
    end
  end

  # ---------------------------------------------------------------------------
  # R31: credits — 3m x 3m White-Bordered Stage & 4 Surrounding 3D Verbatim Centered Credit Walls
  # ---------------------------------------------------------------------------
  class CreditsLogic
    @base : RoomBase
    @cred0 : Texture
    @cred1 : Texture
    @cred2 : Texture
    @cred3 : Texture
    @scroll_y : Float32
    @stopped : Bool

    def initialize(@base : RoomBase)
      @base.exit_enabled = false
      @cred0 = Texture.load(@base.asset_path("cred0.cbt"))
      @cred1 = Texture.load(@base.asset_path("cred1.cbt"))
      @cred2 = Texture.load(@base.asset_path("cred2.cbt"))
      @cred3 = Texture.load(@base.asset_path("cred3.cbt"))
      # Top of `cred0` ("CREDITS") begins right at eye level (`y = -10.5m`) at `t = 0.0s`,
      # matching Godot `Credits` (`y = -28.20` with 34.0m centered Label3D -> top at `-11.2m`)!
      @scroll_y = -14.25_f32
      @stopped = false
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      t_stream = Audio.stream_elapsed_seconds
      if t_stream >= 171.5_f32
        @stopped = true
      end
      if !@stopped
        @scroll_y += dt * 0.19_f32
      end

      if @base.room_time >= 6.0_f32 && @base.fps.primary_interact_pressed? &&
         @base.ipc[SoloOasisIPC::IPC_NEXT_ROOM] < 0
        @base.request_transition(0)
      end
      nil
    end

    private def draw_panel_4walls(cam : Camera3D, tex : Texture, y : Float32, pw : Float32, ph : Float32) : Nil
      return if tex.handle == 0_u32
      # Skip panels far above/below the viewing band to save fillrate
      return if y > 2.5_f32 || y < -24.5_f32
      Citrine::Billboard3D.draw(cam, tex, Vector3.new(3.28_f32, y, 0.0_f32), pw, ph, mode: Citrine::Billboard3D::BillboardMode::FixedWall, wall_yaw: -1.5707964_f32)
      Citrine::Billboard3D.draw(cam, tex, Vector3.new(-3.16_f32, y, 0.0_f32), pw, ph, mode: Citrine::Billboard3D::BillboardMode::FixedWall, wall_yaw: 1.5707964_f32)
      Citrine::Billboard3D.draw(cam, tex, Vector3.new(0.06_f32, y, -3.22_f32), pw, ph, mode: Citrine::Billboard3D::BillboardMode::FixedWall, wall_yaw: 0.0_f32)
      Citrine::Billboard3D.draw(cam, tex, Vector3.new(0.06_f32, y, 3.22_f32), pw, ph, mode: Citrine::Billboard3D::BillboardMode::FixedWall, wall_yaw: 3.1415927_f32)
      nil
    end

    def draw_3d_extra : Nil
      cam = @base.fps.camera
      pw = 8.4_f32
      ph = 8.4_f32
      draw_panel_4walls(cam, @cred0, @scroll_y, pw, ph)
      draw_panel_4walls(cam, @cred1, @scroll_y - 8.4_f32, pw, ph)
      draw_panel_4walls(cam, @cred2, @scroll_y - 16.8_f32, pw, ph)
      draw_panel_4walls(cam, @cred3, @scroll_y - 25.2_f32, pw, ph)
      nil
    end

    def draw_2d_extra : Nil
      nil
    end

    def free! : Nil
      @cred0.unload if @cred0.handle > 0_u32
      @cred1.unload if @cred1.handle > 0_u32
      @cred2.unload if @cred2.handle > 0_u32
      @cred3.unload if @cred3.handle > 0_u32
    end
  end
end
