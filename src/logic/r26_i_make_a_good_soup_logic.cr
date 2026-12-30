# R26: `i_make_a_good_soup` — Proximity Interact Triggering `StfuPotatoPete` (+10 dB)

require "citrine"
require "citrine/audio"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  class GoodSoupLogic
    MIN_VALID_DUR_SEC = 0.30_f32
    FALLBACK_DUR_SEC  = 1.86_f32

    @base : RoomBase
    @pete_sfx : Sound
    @cooldown : Float32

    def initialize(@base : RoomBase)
      @base.auto_hand_icon = false
      @base.register_zone_item(GoodSoupItems::TRIGGER_POTATO_PETE_ZONE, "potato_pete_voice_zone")
      @pete_sfx = Audio.load_voice(@base.asset_path("pete.vag"))
      @cooldown = 0.0_f32
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @cooldown -= dt if @cooldown > 0.0_f32
      if @base.fps.trigger_active?(GoodSoupItems::TRIGGER_POTATO_PETE_ZONE)
        @base.state.hand_alpha = GoodSoupItems::ZONE_HAND_ALPHA
        if @cooldown <= 0.0_f32 && @base.interact_pressed? && @pete_sfx.valid?
          @pete_sfx.play
          dur = @pete_sfx.duration
          @cooldown = dur > MIN_VALID_DUR_SEC ? dur : FALLBACK_DUR_SEC
        end
      else
        @base.state.hand_alpha = 0
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
