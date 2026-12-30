# AUTO-GENERATED COV1 ROOM OVERLAY: [R27] this_scene_took_12_hours_to_make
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
      27,
      "r27_this_scene_took_12_hours_to_make",
      Vector3.new(24.375_f32, -9.5_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
  end

  def enter
    add_sprite("sp00.cbt", -0.01908_f32, -2.65954_f32, -0.01642_f32, 25.6_f32, 25.6_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_zone(SoloOasis::WorldIds::ZONE_TRIGGER_BASE, "ov0.cbt", "", "", "zs0.vag", "", 0.5_f32, 210, 154, 220, 139, 180, 110, 280, 220, 120, 180, 400, 100, 16, TextAlign::Center, false)
    start_music!
    debug_puts "[ROOM] MOUNTED R27 this_scene_took_12_hours_to_make"
  end

  def on_exit : Nil
    debug_puts "[ROOM] UNLOADED R27 this_scene_took_12_hours_to_make"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
