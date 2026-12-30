# AUTO-GENERATED COV1 ROOM OVERLAY: [R12] skull
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r12_skull_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::SkullLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::SKULL,
      "r12_skull",
      Vector3.new(16.25_f32, -22.0_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "",
      true
    )
    @logic = nil
  end

  def enter
    @logic = SoloOasis::SkullLogic.new(self, Vector3.new(19.19766_f32, -24.54036_f32, -17.27808_f32))
    start_music!
    debug_puts "[ROOM] MOUNTED R12 skull"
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
    debug_puts "[ROOM] UNLOADED R12 skull"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
