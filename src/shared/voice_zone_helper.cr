# Shared Proximity Voiceover + Sliding First-Person Hand Helper
# Used by `ArchitectLogic` (`src/logic/r16_architect_logic.cr`) and `BathroomLogic`
# (`src/logic/r18_bathroom_logic.cr`) so each room keeps its own dedicated logic file
# and geometry constants without duplicating voiceover timer state.

require "citrine"
require "citrine/audio"
require "./constants"
require "./room_base"

module SoloOasis
  class VoiceZoneController
    MAX_VO_CLIPS       =        16
    MIN_VALID_DUR_SEC  =   0.2_f32
    FALLBACK_DUR_SEC   =   3.5_f32
    HAND_SLIDE_DUR_SEC = 0.567_f32
    MIN_DRAW_SLIDE     =  0.01_f32

    @base : RoomBase
    @trigger_id : Int32
    @hand_tex : Texture
    @vos : Citrine::Audio::SoundGroup
    @repeat_delay : Float32
    @vo_playing_rem : Float32
    @wait_rem : Float32
    @slide_t : Float32
    @hand_x : Int32
    @hand_w : Int32
    @hand_h : Int32
    @slide_height_px : Float32

    def initialize(
      @base : RoomBase,
      @trigger_id : Int32,
      vo_count : Int32,
      @repeat_delay : Float32,
      @hand_x : Int32,
      @hand_w : Int32,
      @hand_h : Int32,
      @slide_height_px : Float32,
    )
      @hand_tex = Texture.load(@base.asset_path("hand.cbt"))
      @vos = Citrine::Audio::SoundGroup.new(Audio::Bus::Voice)
      cnt = vo_count.clamp(1, MAX_VO_CLIPS)
      i = 0
      while i < cnt
        @vos.add(@base.asset_path("vo#{i}.vag"))
        i += 1
      end
      @vo_playing_rem = 0.0_f32
      @wait_rem = 0.0_f32
      @slide_t = 0.0_f32

      @base.registry.register_zone(@trigger_id, "voice_hand_zone")

      # Wire FPSController3D trigger enter/exit callbacks directly!
      @base.fps.on_trigger_enter do |_ctrl, uid, _ci|
        if uid == @trigger_id && @vo_playing_rem <= 0.0_f32
          trigger_random_vo!
        end
      end

      @base.fps.on_trigger_exit do |_ctrl, uid, _ci|
        if uid == @trigger_id
          @wait_rem = @repeat_delay
        end
      end
    end

    private def trigger_random_vo! : Nil
      dur = @vos.play_random
      @vo_playing_rem = dur > MIN_VALID_DUR_SEC ? dur : FALLBACK_DUR_SEC
      @wait_rem = @repeat_delay
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @vo_playing_rem -= dt if @vo_playing_rem > 0.0_f32

      in_zone = @base.fps.trigger_active?(@trigger_id)
      if in_zone && @vo_playing_rem <= 0.0_f32
        @wait_rem -= dt
        trigger_random_vo! if @wait_rem <= 0.0_f32
      end

      if in_zone
        @slide_t = (@slide_t + dt / HAND_SLIDE_DUR_SEC).clamp(0.0_f32, 1.0_f32)
      else
        @slide_t = (@slide_t - dt / HAND_SLIDE_DUR_SEC).clamp(0.0_f32, 1.0_f32)
      end
      nil
    end

    def draw_2d_extra : Nil
      if @slide_t > MIN_DRAW_SLIDE && @hand_tex.valid?
        eased = @slide_t * @slide_t * (3.0_f32 - 2.0_f32 * @slide_t)
        hy = Config::SCREEN_HEIGHT - (eased * @slide_height_px).to_i32
        @hand_tex.draw(@hand_x, hy, width: @hand_w, height: @hand_h)
      end
      nil
    end

    def on_exit : Nil
      @vos.stop_all
    end
  end
end
