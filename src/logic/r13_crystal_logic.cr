# R13: `crystal` — 3D Crystal Logo + 2D Proximity Popup with 12 Invertible Animated Windows

require "citrine"
require "citrine/audio"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  class CrystalLogic
    RNG_SEED         = 0x42957A11
    POPUP_FADE_SPEED =   2.00_f32
    WIN_ANIM_FPS     =  10.00_f32
    WIN_PHASE_MULT   =          2

    WIN1_COLS    =  4
    WIN1_ROWS    =  3
    WIN1_FRAMES  = 11
    WIN23_COLS   =  3
    WIN23_ROWS   =  3
    WIN23_FRAMES =  9

    SMALL_WIN_W =  53
    SMALL_WIN_H =  76
    TALL_WIN_W  =  94
    TALL_WIN_H  = 118
    WIDE_WIN_W  = 227
    WIDE_WIN_H  =  98

    WIN0_X = 112; WIN0_Y = 149
    WIN1_X = 215; WIN1_Y = 247
    WIN2_X = 187; WIN2_Y =  71
    WIN3_X = 267; WIN3_Y = 272
    WIN4_X = 170; WIN4_Y = 245
    WIN5_X = 354; WIN5_Y = 194
    WIN6_X = 446; WIN6_Y = 137
    WIN7_X = 384; WIN7_Y = 166
    WIN8_X = 261; WIN8_Y = 184
    WIN9_X = 407; WIN9_Y  =  83
    WIN10_X = 199; WIN10_Y = 180

    SHARDS_BANNER_X = 142
    SHARDS_BANNER_Y = 201
    SHARDS_BANNER_W = 356
    SHARDS_BANNER_H =  46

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
      @base.register_zone_item(CrystalItems::TRIGGER_TERMINAL_POPUP, "crystal_terminal_popup_zone")

      @shards_n = Texture.load(@base.asset_path("shards.cbt"))
      @shards_i = Texture.load(@base.asset_path("shards_i.cbt"))
      @win_n = [
        SpriteSheet.load(@base.asset_path("win1.cbt"), WIN1_COLS, WIN1_ROWS),
        SpriteSheet.load(@base.asset_path("win2.cbt"), WIN23_COLS, WIN23_ROWS),
        SpriteSheet.load(@base.asset_path("win3.cbt"), WIN23_COLS, WIN23_ROWS),
      ]
      @win_i = [
        SpriteSheet.load(@base.asset_path("win1_i.cbt"), WIN1_COLS, WIN1_ROWS),
        SpriteSheet.load(@base.asset_path("win2_i.cbt"), WIN23_COLS, WIN23_ROWS),
        SpriteSheet.load(@base.asset_path("win3_i.cbt"), WIN23_COLS, WIN23_ROWS),
      ]
      @win_inv = Array(Bool).new(CrystalItems::WINDOW_SLOT_COUNT, false)
      @keys = Citrine::Audio::SoundGroup.load([
        @base.asset_path("key0.vag"),
        @base.asset_path("key1.vag"),
        @base.asset_path("key2.vag"),
        @base.asset_path("key3.vag"),
      ], Audio::Bus::SFX)
      @popup_alpha = 0.0_f32
      @rng = Random.new(RNG_SEED)
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      in_zone = @base.fps.trigger_active?(CrystalItems::TRIGGER_TERMINAL_POPUP)
      @base.state.hand_alpha = 0
      if in_zone
        @popup_alpha = (@popup_alpha + dt * POPUP_FADE_SPEED).clamp(0.0_f32, 1.0_f32)
        if @base.interact_pressed?
          slot = @rng.rand(CrystalItems::WINDOW_SLOT_COUNT)
          @win_inv[slot] = !@win_inv[slot]
          @keys.play_random
        end
      else
        @popup_alpha = (@popup_alpha - dt * POPUP_FADE_SPEED).clamp(0.0_f32, 1.0_f32)
      end
      nil
    end

    private def draw_anim_window(slot : Int32, kind : Int32, x : Int32, y : Int32, w : Int32, h : Int32, tint : Color) : Nil
      sheet = @win_inv[slot] ? @win_i[kind] : @win_n[kind]
      return unless sheet.valid?
      nframes = kind == CrystalItems::SHEET_KIND_SMALL ? WIN1_FRAMES : WIN23_FRAMES
      fr = ((@base.room_time * WIN_ANIM_FPS).to_i32 + slot * WIN_PHASE_MULT) % nframes
      sheet.draw(fr, x, y, width: w, height: h, tint: tint)
      nil
    end

    def draw_2d_extra : Nil
      return if @popup_alpha <= Config::VISIBLE_ALPHA_EPSILON
      a = (@popup_alpha * Config::MAX_ALPHA_F32).clamp(0.0_f32, Config::MAX_ALPHA_F32).to_u8
      tint = Palette.with_alpha(Palette::WHITE, a)

      draw_anim_window(0, CrystalItems::SHEET_KIND_TALL, WIN0_X, WIN0_Y, TALL_WIN_W, TALL_WIN_H, tint)
      draw_anim_window(1, CrystalItems::SHEET_KIND_TALL, WIN1_X, WIN1_Y, TALL_WIN_W, TALL_WIN_H, tint)
      draw_anim_window(2, CrystalItems::SHEET_KIND_WIDE, WIN2_X, WIN2_Y, WIDE_WIN_W, WIDE_WIN_H, tint)
      draw_anim_window(3, CrystalItems::SHEET_KIND_WIDE, WIN3_X, WIN3_Y, WIDE_WIN_W, WIDE_WIN_H, tint)
      draw_anim_window(4, CrystalItems::SHEET_KIND_SMALL, WIN4_X, WIN4_Y, SMALL_WIN_W, SMALL_WIN_H, tint)
      draw_anim_window(5, CrystalItems::SHEET_KIND_SMALL, WIN5_X, WIN5_Y, SMALL_WIN_W, SMALL_WIN_H, tint)
      draw_anim_window(6, CrystalItems::SHEET_KIND_TALL, WIN6_X, WIN6_Y, TALL_WIN_W, TALL_WIN_H, tint)
      draw_anim_window(7, CrystalItems::SHEET_KIND_TALL, WIN7_X, WIN7_Y, TALL_WIN_W, TALL_WIN_H, tint)
      draw_anim_window(8, CrystalItems::SHEET_KIND_TALL, WIN8_X, WIN8_Y, TALL_WIN_W, TALL_WIN_H, tint)
      draw_anim_window(9, CrystalItems::SHEET_KIND_SMALL, WIN9_X, WIN9_Y, SMALL_WIN_W, SMALL_WIN_H, tint)
      draw_anim_window(10, CrystalItems::SHEET_KIND_SMALL, WIN10_X, WIN10_Y, SMALL_WIN_W, SMALL_WIN_H, tint)

      stex = @win_inv[CrystalItems::SLOT_SHARDS_BANNER] ? @shards_i : @shards_n
      stex.draw(SHARDS_BANNER_X, SHARDS_BANNER_Y, width: SHARDS_BANNER_W, height: SHARDS_BANNER_H, tint: tint) if stex.valid?
      nil
    end

    def on_exit : Nil
    end
  end
end
