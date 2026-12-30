# R05: `sad_cactus` — Curve3D Tumbleweed, Cactus Thorns Hazard Knockback & Reincarnation Screen

require "citrine"
require "citrine/audio"
require "citrine/billboard3d"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../shared/sequence_player"

module SoloOasis
  class SadCactusLogic
    RED_ATTACK_RATE     =   8.50_f32
    RED_ATTACK_PEAK     =   0.82_f32
    RED_DEATH_RATE      =   3.00_f32
    RED_DEATH_HOLD      =   0.78_f32
    RED_DECAY_RATE      =   1.65_f32
    RED_MAX_ALPHA_CLAMP = 220.00_f32

    DEATH_TILT_MAX_DEG   = 90.0_f32
    DEATH_TILT_SPEED_DEG = 90.0_f32

    HAZARD_ARM_DELAY_SEC =   0.25_f32
    HURT_COOLDOWN_SEC    =   0.45_f32
    CACTUS_CENTER_X      = -0.583_f32
    CACTUS_CENTER_Z      =  0.000_f32
    KNOCKBACK_HORIZ_MPS  =   4.60_f32
    KNOCKBACK_UP_MPS     =   3.20_f32

    WEED_LOOP_SEC       =  20.0000_f32
    WEED_BOUNCE_RAD     =  31.4159_f32
    WEED_BOUNCE_AMP     =   0.2200_f32
    WEED_SPIN_RAD       = -18.8495_f32
    WEED_BILLBOARD_SIZE =   1.1000_f32

    HANDS_DRAW_X = 128
    HANDS_DRAW_Y = 256
    HANDS_DRAW_W = 384
    HANDS_DRAW_H = 192

    DIED_TITLE_Y         = 102
    DIED_TITLE_FONT_SIZE =  32
    SCORE_Y              = 154
    PROMPT_FONT_SIZE     =  16
    REINC_BTN_X          = 220
    REINC_BTN_Y          = 212
    REINC_BTN_W          = 200
    REINC_BTN_H          =  70
    PROMPT_Y             = 308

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
      @base.register_zone_item(SadCactusItems::TRIGGER_CACTUS_THORNS, "cactus_thorns_hazard", hazard: true)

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
      @hp = SadCactusItems::INITIAL_PLAYER_HP
      @hurt_cooldown = 0.0_f32
      @red_alpha = 0.0_f32
      @red_attack = false
      @dead = false
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @hurt_cooldown -= dt if @hurt_cooldown > 0.0_f32

      if @red_attack
        @red_alpha += dt * RED_ATTACK_RATE
        if @red_alpha >= RED_ATTACK_PEAK
          @red_alpha = RED_ATTACK_PEAK
          @red_attack = false
        end
      elsif @dead
        @red_alpha = (@red_alpha + dt * RED_DEATH_RATE).clamp(0.0_f32, RED_DEATH_HOLD) if @red_alpha < RED_DEATH_HOLD
      elsif @red_alpha > 0.0_f32
        @red_alpha -= dt * RED_DECAY_RATE
        @red_alpha = 0.0_f32 if @red_alpha < 0.0_f32
      end

      if @dead
        fps = @base.fps
        if fps.roll_deg < DEATH_TILT_MAX_DEG
          fps.roll_deg = (fps.roll_deg + dt * DEATH_TILT_SPEED_DEG).clamp(0.0_f32, DEATH_TILT_MAX_DEG)
          fps.sync_camera!
        end
        if Controls.interact_pressed?
          @dead = false
          @hp = SadCactusItems::INITIAL_PLAYER_HP
          @red_alpha = 0.0_f32
          @red_attack = false
          fps.locked = false
          fps.roll_deg = 0.0_f32
          fps.spawn_at(@spawn_pos, @spawn_yaw, 0.0_f32)
          @base.state.hide_titlecard = false
        end
        return
      end

      if @base.room_time >= HAZARD_ARM_DELAY_SEC && @hurt_cooldown <= 0.0_f32 &&
         @base.fps.trigger_active?(SadCactusItems::TRIGGER_CACTUS_THORNS)
        @hp -= 1
        @hurt_cooldown = HURT_COOLDOWN_SEC
        @red_attack = true

        if @hp <= 0
          @dead = true
          @base.fps.velocity = Vector3.zero
          @base.fps.locked = true
          @base.state.hide_titlecard = true
          @death_sfx.play
        else
          @base.fps.apply_knockback(
            Vector3.new(CACTUS_CENTER_X, @base.fps.position.y, CACTUS_CENTER_Z),
            KNOCKBACK_HORIZ_MPS,
            KNOCKBACK_UP_MPS
          )
          @hurts.play_next
        end
      end
      nil
    end

    def draw_3d_extra : Nil
      if @seq.loaded && @weed_track >= 0 && @weed_tex.valid?
        t = @base.room_time
        wpos = @seq.sample_vec3(@weed_track, t)
        prog = t / WEED_LOOP_SEC
        prog -= prog.to_i32.to_f32
        bounce = Math.sin(prog * WEED_BOUNCE_RAD).abs.to_f32 * WEED_BOUNCE_AMP
        zrot = prog * WEED_SPIN_RAD
        Citrine::Billboard3D.draw(
          @base.fps.camera, @weed_tex,
          Vector3.new(wpos.x, wpos.y + bounce, wpos.z),
          WEED_BILLBOARD_SIZE, WEED_BILLBOARD_SIZE,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          z_rotation: zrot
        )
      end
      nil
    end

    def draw_2d_extra : Nil
      if !@dead && @hands_tex.valid?
        @hands_tex.draw(HANDS_DRAW_X, HANDS_DRAW_Y, width: HANDS_DRAW_W, height: HANDS_DRAW_H)
      end
      if @red_alpha > Config::VISIBLE_ALPHA_EPSILON
        ra = (@red_alpha * Config::MAX_ALPHA_F32).clamp(0.0_f32, RED_MAX_ALPHA_CLAMP).to_u8
        Citrine.draw_rectangle(0, 0, Config::SCREEN_WIDTH, Config::SCREEN_HEIGHT, Palette.with_alpha(Palette::SAD_CACTUS_HURT_RED, ra))
      end
      if @dead
        fnt = @base.room_font
        fnt.draw_centered("YOU HAVE DIED", Config::SCREEN_CENTER_X, DIED_TITLE_Y, DIED_TITLE_FONT_SIZE, Palette::WHITE, true)
        fnt.draw_centered(SadCactusItems::DEATH_SCORE_TEXT, Config::SCREEN_CENTER_X, SCORE_Y, PROMPT_FONT_SIZE, Palette::SAD_CACTUS_SCORE_GOLD, true)
        @reinc_tex.draw(REINC_BTN_X, REINC_BTN_Y, width: REINC_BTN_W, height: REINC_BTN_H) if @reinc_tex.valid?
        fnt.draw_centered("PRESS X TO REINCARNATE", Config::SCREEN_CENTER_X, PROMPT_Y, PROMPT_FONT_SIZE, Palette::WHITE, true)
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
