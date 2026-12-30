# AUTO-GENERATED COV1 ROOM OVERLAY: [R25] how_to_strip_your_baby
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
      SoloOasis::Rooms::HOW_TO_STRIP_BABY,
      "r25_how_to_strip_your_baby",
      Vector3.new(8.125_f32, -9.5_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
  end

  def enter
    add_sprite("sp00.cbt", 0.0_f32, -10.66716_f32, 0.0_f32, 3.27_f32, 5.6_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_zone(SoloOasis::WorldIds::ZONE_TRIGGER_BASE, "ov0.cbt", "ov1.cbt", "", "", "", 0.5_f32, 14, 8, 166, 169, 20, 186, 152, 244, 120, 180, 400, 100, 16, TextAlign::Center, false)
    start_music!
    debug_puts "[ROOM] MOUNTED R25 how_to_strip_your_baby"
  end

  def on_exit : Nil
    debug_puts "[ROOM] UNLOADED R25 how_to_strip_your_baby"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
