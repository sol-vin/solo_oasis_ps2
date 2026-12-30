# R16: `architect` — Sliding Lighter Hand HUD & Repeating Proximity Voiceover

require "citrine"
require "../shared/room_registry"
require "../shared/room_base"
require "../shared/voice_zone_helper"

module SoloOasis
  class ArchitectLogic
    @controller : VoiceZoneController

    def initialize(
      base : RoomBase,
      vo_count : Int32 = ArchitectItems::DEFAULT_VO_COUNT,
      repeat_delay : Float32 = ArchitectItems::DEFAULT_REPEAT_DELAY_SEC,
    )
      @controller = VoiceZoneController.new(
        base,
        ArchitectItems::TRIGGER_LIGHTER_VOICE_ZONE,
        vo_count,
        repeat_delay,
        ArchitectItems::HAND_DRAW_X,
        ArchitectItems::HAND_DRAW_W,
        ArchitectItems::HAND_DRAW_H,
        ArchitectItems::HAND_SLIDE_HEIGHT_PX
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
