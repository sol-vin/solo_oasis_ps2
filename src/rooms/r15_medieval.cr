# AUTO-GENERATED COV1 ROOM OVERLAY: [R15] medieval
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"

class RoomScene < SoloOasis::RoomBase
  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::MEDIEVAL,
      "r15_medieval",
      Vector3.new(4.0625_f32, 0.0_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
  end

  def enter
    add_sprite("sp00.cbt", 0.0_f32, -1.87106_f32, 0.0_f32, 4.638_f32, 3.198_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_zone(SoloOasis::WorldIds::ZONE_TRIGGER_BASE, "ov0.cbt", "", "", "", "", 0.5_f32, 50, 396, 539, 24, 180, 110, 280, 220, 120, 180, 400, 100, 16, TextAlign::Center, false)
    start_music!
    debug_puts "[ROOM] MOUNTED R15 medieval"
  end

  def on_exit : Nil
    debug_puts "[ROOM] UNLOADED R15 medieval"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
