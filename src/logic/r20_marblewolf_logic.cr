# R20: `marblewolf` — Triangle-Mesh Bridge, Jumping, Rolling Hamster Marble & Rainbow HUD

require "citrine"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"
require "../shared/sequence_player"

module SoloOasis
  class MarbleWolfLogic
    OVERLAY_FADE_SPEED = 2.00_f32
    MIN_ORBIT_RADIUS   = 0.05_f32

    CAPSULE_DRAW_X = 152
    CAPSULE_DRAW_Y =  56
    CAPSULE_DRAW_W = 336
    CAPSULE_DRAW_H = 126

    CREDITS_FONT_SIZE =       16
    TAGLINE_Y         =      198
    AUTHOR_X          =      498
    AUTHOR_Y          =      228
    AUTHOR_PHASE_SEC  = 0.35_f32
    TEAM_X            =      618
    TEAM_Y            =      412
    TEAM_PHASE_SEC    = 0.70_f32

    @base : RoomBase
    @ball_mdl : Model
    @capsule_tex : Texture
    @seq : SequencePlayer
    @skin_track : Int32
    @roll_rad : Float32
    @ov_alpha : Float32

    def initialize(@base : RoomBase)
      @base.fps.jump_enabled = true
      @base.register_zone_item(MarbleWolfItems::TRIGGER_CAPSULE_CREDITS_ZONE, "marblewolf_capsule_credits_zone")

      @ball_mdl = Citrine.load_model(@base.asset_path("ball.cbm"))
      @capsule_tex = Texture.load(@base.asset_path("capsule.cbt"))
      @seq = SequencePlayer.load(@base.asset_path("curve.cseq"))
      @skin_track = @seq.find_track("skin:pos")
      @roll_rad = 0.0_f32
      @ov_alpha = 0.0_f32
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @roll_rad += dt * Config::PI_F32
      if @base.fps.trigger_active?(MarbleWolfItems::TRIGGER_CAPSULE_CREDITS_ZONE)
        @ov_alpha = (@ov_alpha + dt * OVERLAY_FADE_SPEED).clamp(0.0_f32, 1.0_f32)
      else
        @ov_alpha = (@ov_alpha - dt * OVERLAY_FADE_SPEED).clamp(0.0_f32, 1.0_f32)
      end
      nil
    end

    def draw_3d_extra : Nil
      if @ball_mdl.handle > 0_u32 && @seq.loaded && @skin_track >= 0
        orb_p = @seq.sample_vec3(@skin_track, @base.room_time)
        r_len = Math.sqrt(orb_p.x * orb_p.x + orb_p.z * orb_p.z).to_f32
        roll_axis = r_len > MIN_ORBIT_RADIUS ? Vector3.new(-orb_p.x / r_len, 0.0_f32, -orb_p.z / r_len) : Vector3.right
        Citrine.draw_model_ex(
          @ball_mdl, orb_p,
          roll_axis,
          @roll_rad,
          Vector3.one,
          Palette::WHITE
        )
      end
      nil
    end

    def draw_2d_extra : Nil
      return if @ov_alpha <= Config::VISIBLE_ALPHA_EPSILON
      a = (@ov_alpha * Config::MAX_ALPHA_F32).clamp(0.0_f32, Config::MAX_ALPHA_F32).to_u8
      t = @base.room_time

      if @capsule_tex.valid?
        @capsule_tex.draw(CAPSULE_DRAW_X, CAPSULE_DRAW_Y, width: CAPSULE_DRAW_W, height: CAPSULE_DRAW_H, tint: Palette.with_alpha(Palette::WHITE, a))
      end

      fnt = @base.room_font
      fnt.draw_rainbow("Made in Godot, released with love on Steam~!", Config::SCREEN_CENTER_X, TAGLINE_Y, CREDITS_FONT_SIZE, t, a, align: TextAlign::Center)
      fnt.draw_rainbow("-Wolf", AUTHOR_X, AUTHOR_Y, CREDITS_FONT_SIZE, t + AUTHOR_PHASE_SEC, a, align: TextAlign::Right)
      fnt.draw_rainbow("Team Marble Quest~!", TEAM_X, TEAM_Y, CREDITS_FONT_SIZE, t + TEAM_PHASE_SEC, a, align: TextAlign::Right)
      nil
    end

    def on_exit : Nil
      Citrine.unload_model(@ball_mdl) if @ball_mdl.handle > 0_u32
    end
  end
end
