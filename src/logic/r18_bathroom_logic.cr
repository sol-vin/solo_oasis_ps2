# R18: `bathroom` — Sliding Yummers Hand HUD & Repeating Proximity Voiceover

require "citrine"
require "../shared/room_registry"
require "../shared/room_base"
require "../shared/voice_zone_helper"

module SoloOasis
  class BathroomLogic
    @controller : VoiceZoneController

    def initialize(
      base : RoomBase,
      vo_count : Int32 = BathroomItems::DEFAULT_VO_COUNT,
      repeat_delay : Float32 = BathroomItems::DEFAULT_REPEAT_DELAY_SEC,
    )
      @controller = VoiceZoneController.new(
        base,
        BathroomItems::TRIGGER_YUMMERS_VOICE_ZONE,
        vo_count,
        repeat_delay,
        BathroomItems::HAND_DRAW_X,
        BathroomItems::HAND_DRAW_W,
        BathroomItems::HAND_DRAW_H,
        BathroomItems::HAND_SLIDE_HEIGHT_PX
      )
    end

    def step(dt : Float32) : Nil
      @controller.step(dt)
    end

    def draw_2d_extra : Nil
      @controller.draw_2d_extra
    end

    def on_exit : Nil
      @controller.on_exit
    end
  end
end
