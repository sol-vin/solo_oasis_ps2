# AUTO-GENERATED COV1 ROOM OVERLAY: [R07] space_room
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r07_space_room_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::SpaceRoomLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::SPACE_ROOM,
      "r07_space_room",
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
    add_footstep("fs0.vag")
    add_footstep("fs1.vag")
    add_footstep("fs2.vag")
    add_footstep("fs3.vag")
    @logic = SoloOasis::SpaceRoomLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R07 space_room"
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

  def on_exit : Nil
    if lg = @logic
      lg.on_exit
    end
    @logic = nil
    debug_puts "[ROOM] UNLOADED R07 space_room"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
