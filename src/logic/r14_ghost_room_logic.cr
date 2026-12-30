# R14: `ghost_room` — Proximity Ghost Alpha Fade-Out / Fade-In

require "citrine"
require "../shared/constants"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  class GhostRoomLogic
    GHOST_FADE_SPEED = 2.0_f32

    @base : RoomBase
    @ghost_alpha : Float32

    def initialize(@base : RoomBase)
      @base.register_zone_item(GhostRoomItems::TRIGGER_GHOST_PROXIMITY, "ghost_proximity_fade_zone")
      @ghost_alpha = 1.0_f32
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      if @base.fps.trigger_active?(GhostRoomItems::TRIGGER_GHOST_PROXIMITY)
        @ghost_alpha = (@ghost_alpha - dt * GHOST_FADE_SPEED).clamp(0.0_f32, 1.0_f32)
      else
        @ghost_alpha = (@ghost_alpha + dt * GHOST_FADE_SPEED).clamp(0.0_f32, 1.0_f32)
      end
      @base.set_sprite_alpha(GhostRoomItems::SPRITE_GHOST, (@ghost_alpha * Config::MAX_ALPHA_F32).to_i32)
      nil
    end

    def on_exit : Nil
    end
  end
end
