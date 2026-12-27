# AUTO-GENERATED COV1 ROOM OVERLAY: [R24] error
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/ipc"
require "../shared/room_base"

class RoomScene < SoloOasis::RoomBase
  def initialize(state : SoloOasis::GameState)
    super(
      state,
      24,
      "r24_error",
      Vector3.new(8.125_f32, -9.5_f32, 0.0_f32),
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
  end

  def enter
    add_sprite("sp00.cbt", 0.0_f32, -10.11998_f32, 0.0_f32, 4.95_f32, 5.05_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    start_music!
    debug_puts "[ROOM] MOUNTED R24 error"
  end

  def on_exit : Nil
    debug_puts "[ROOM] UNLOADED R24 error"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
