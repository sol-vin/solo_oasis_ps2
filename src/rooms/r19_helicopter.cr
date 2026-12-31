# AUTO-GENERATED COV1 ROOM OVERLAY: [R19] helicopter
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r19_helicopter_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::HelicopterLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::HELICOPTER,
      "r19_helicopter",
      Vector3.new(16.25_f32, -9.5_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    @footsteps_enabled = false
    @logic = SoloOasis::HelicopterLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R19 helicopter"
  end

  def update_room(dt : Float32) : Nil
    if lg = @logic
      lg.step(dt)
    end
    nil
  end

  def draw_3d_extra : Nil
    if lg = @logic
      lg.draw_3d_extra
    end
    nil
  end

  def draw_2d_before_hud : Nil
    if lg = @logic
      lg.draw_2d_extra
    end
    nil
  end

  def on_exit : Nil
    if lg = @logic
      lg.on_exit
    end
    @logic = nil
    debug_puts "[ROOM] UNLOADED R19 helicopter"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
