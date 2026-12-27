# AUTO-GENERATED COV1 ROOM OVERLAY: [R14] ghost_room
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/chicken_track"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::GhostRoomLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      14,
      "r14_ghost_room",
      Vector3.new(8.125_f32, -2.0_f32, 0.0_f32),
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    @clear_color = Color::Black
    enable_fog!(Color::Black, 1.5_f32, 14.0_f32)
    @unfogged_sprite_idx = 1
    add_sprite("sp00.cbt", 0.0_f32, -3.2898_f32, 0.0_f32, 2.2_f32, 3.6_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    add_sprite("sp01.cbt", 0.0_f32, 15.0911_f32, 0.0_f32, 5.0_f32, 5.0_f32, 1, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    add_zone(10, "", "", "", "zs0.vag", "zs1.vag", 0.5_f32, 180, 110, 280, 220, 180, 110, 280, 220, 120, 180, 400, 100, 16, 1, false)
    @logic = SoloOasis::GhostRoomLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R14 ghost_room"
  end

  def update_room(dt : Float32) : Nil
    if lg = @logic
      lg.step(dt)
    end
    nil
  end

  def on_exit : Nil
    if lg = @logic
      lg.on_exit
    end
    @logic = nil
    debug_puts "[ROOM] UNLOADED R14 ghost_room"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
