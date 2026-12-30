# R30: `the_press_conference` — 22m 47.37s (`1367.37s`) Studio-DSP Audio + `.cseq` Stage Show

require "citrine"
require "citrine/gl"
require "citrine/audio"
require "citrine/billboard3d"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"
require "../shared/sequence_player"

module SoloOasis
  class PressConferenceLogic
    DEFAULT_TRUMP_W       =   2.49_f32
    DEFAULT_TRUMP_H       =   3.87_f32
    MIN_SHOW_DURATION_SEC = 100.00_f32
    SHOW_END_MARGIN_SEC   =   0.25_f32

    DRAW_DEFAULT_X     = -6.348_f32
    DRAW_DEFAULT_Y     = -7.417_f32
    DRAW_DEFAULT_Z     =  2.979_f32
    DRAW_VISIBLE_MIN_Y = -7.200_f32
    DRAW_BILLBOARD_W   =  3.940_f32
    DRAW_BILLBOARD_H   =  3.880_f32

    BAD_DEFAULT_X      = -6.317_f32
    LIST_DEFAULT_Y     = -3.114_f32
    BAD_DEFAULT_Z      = 12.496_f32
    GOOD_DEFAULT_X     = -6.348_f32
    GOOD_DEFAULT_Z     = 12.487_f32
    LIST_VISIBLE_MAX_Z = 10.500_f32
    LIST_BILLBOARD_W   =  2.560_f32
    BAD_BILLBOARD_H    =  3.380_f32
    GOOD_BILLBOARD_H   =  3.680_f32

    BILL_POS_X         = -7.253258_f32
    BILL_POS_Y         = -0.929763_f32
    BILL_POS_Z         = -1.345976_f32
    BILL2_OFFSET_X     =  0.030000_f32
    BILL_BILLBOARD_W   =     3.600_f32
    BILL_BILLBOARD_H   =     3.040_f32
    OPAQUE_DEPTH_ALPHA =        250_u8

    TRUMP_DEFAULT_X = -8.017_f32
    TRUMP_DEFAULT_Y = -3.518_f32
    TRUMP_DEFAULT_Z = 15.714_f32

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

    def initialize(@base : RoomBase, @trump_w : Float32 = DEFAULT_TRUMP_W, @trump_h : Float32 = DEFAULT_TRUMP_H)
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
      t_stream = Audio.stream_elapsed_seconds
      if @seq.duration > MIN_SHOW_DURATION_SEC && t_stream >= (@seq.duration - SHOW_END_MARGIN_SEC) && @base.state.next_room < 0
        @base.request_transition(Rooms::CREDITS)
      end
      nil
    end

    def draw_3d_extra : Nil
      return unless @seq.loaded
      cam = @base.fps.camera
      t = Audio.stream_elapsed_seconds

      if @draw_tex.valid?
        dp = @seq.sample_vec3(@tr_draw_pos, t, Vector3.new(DRAW_DEFAULT_X, DRAW_DEFAULT_Y, DRAW_DEFAULT_Z))
        if dp.y > DRAW_VISIBLE_MIN_Y
          Citrine::Billboard3D.draw(cam, @draw_tex, dp, DRAW_BILLBOARD_W, DRAW_BILLBOARD_H, mode: Citrine::Billboard3D::BillboardMode::YLocked)
        end
      end

      if @bad_tex.valid?
        bp = @seq.sample_vec3(@tr_bad_pos, t, Vector3.new(BAD_DEFAULT_X, LIST_DEFAULT_Y, BAD_DEFAULT_Z))
        if bp.z.abs < LIST_VISIBLE_MAX_Z
          Citrine::Billboard3D.draw(cam, @bad_tex, bp, LIST_BILLBOARD_W, BAD_BILLBOARD_H, mode: Citrine::Billboard3D::BillboardMode::YLocked)
        end
      end
      if @good_tex.valid?
        gp = @seq.sample_vec3(@tr_good_pos, t, Vector3.new(GOOD_DEFAULT_X, LIST_DEFAULT_Y, GOOD_DEFAULT_Z))
        if gp.z.abs < LIST_VISIBLE_MAX_Z
          Citrine::Billboard3D.draw(cam, @good_tex, gp, LIST_BILLBOARD_W, GOOD_BILLBOARD_H, mode: Citrine::Billboard3D::BillboardMode::YLocked)
        end
      end

      bill_pos = Vector3.new(BILL_POS_X, BILL_POS_Y, BILL_POS_Z)
      b1_a = @seq.sample_float(@tr_bill1_a, t, 0.0_f32)
      if b1_a > Config::VISIBLE_ALPHA_EPSILON && @bill1_tex.valid?
        a8 = (b1_a * Config::MAX_ALPHA_F32).clamp(0.0_f32, Config::MAX_ALPHA_F32).to_u8
        Citrine::Billboard3D.draw(
          cam, @bill1_tex, bill_pos, BILL_BILLBOARD_W, BILL_BILLBOARD_H,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          tint: Palette.with_alpha(Palette::WHITE, a8),
          alpha_cutout: true,
          blend_mode: GL::BLEND_ALPHA,
          depth_write: a8 >= OPAQUE_DEPTH_ALPHA
        )
      end

      b2_a = @seq.sample_float(@tr_bill2_a, t, 0.0_f32)
      if b2_a > Config::VISIBLE_ALPHA_EPSILON && @bill2_tex.valid?
        a8 = (b2_a * Config::MAX_ALPHA_F32).clamp(0.0_f32, Config::MAX_ALPHA_F32).to_u8
        Citrine::Billboard3D.draw(
          cam, @bill2_tex, Vector3.new(bill_pos.x + BILL2_OFFSET_X, bill_pos.y, bill_pos.z), BILL_BILLBOARD_W, BILL_BILLBOARD_H,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          tint: Palette.with_alpha(Palette::WHITE, a8),
          alpha_cutout: true,
          blend_mode: GL::BLEND_ALPHA,
          depth_write: a8 >= OPAQUE_DEPTH_ALPHA
        )
      end

      if @trump_tex.valid?
        tp = @seq.sample_vec3(@tr_trump_pos, t, Vector3.new(TRUMP_DEFAULT_X, TRUMP_DEFAULT_Y, TRUMP_DEFAULT_Z))
        tframe = @seq.sample_int(@tr_trump_frame, t, 0).clamp(0, PressConferenceItems::TRUMP_MAX_FRAME)
        tflip = @seq.sample_bool(@tr_trump_flip, t, false)
        acut = @seq.sample_int(@tr_trump_acut, t, 0) != 0
        Citrine::Billboard3D.draw_frame(
          cam, @trump_tex, tp, @trump_w, @trump_h,
          PressConferenceItems::TRUMP_SHEET_COLS, PressConferenceItems::TRUMP_SHEET_ROWS, tframe,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          flip_h: tflip,
          alpha_cutout: acut,
          nearest_filter: true
        )
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
